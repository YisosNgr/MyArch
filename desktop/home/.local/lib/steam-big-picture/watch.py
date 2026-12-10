#!/usr/bin/python3
"""Listen for Xbox controller connections using systemd's libudev."""

import ctypes
import logging
import math
import os
from pathlib import Path
import re
import select
import subprocess
import time
import tomllib


HOME = Path.home()
SYS = Path("/sys")
COMMAND = HOME / ".local/bin/steam-big-picture"
CONFIG = HOME / ".config/steam-big-picture/config.toml"
INPUT_EVENT = re.compile(r"event[0-9]+")


class Udev:
    def __init__(self):
        self.api = ctypes.CDLL("libudev.so.1")
        pointer, string = ctypes.c_void_p, ctypes.c_char_p
        self.bind("udev_new", pointer)
        self.bind("udev_unref", pointer, pointer)
        self.bind("udev_monitor_new_from_netlink", pointer, pointer, string)
        self.bind("udev_monitor_unref", pointer, pointer)
        self.bind("udev_monitor_filter_add_match_subsystem_devtype", ctypes.c_int, pointer, string, string)
        self.bind("udev_monitor_enable_receiving", ctypes.c_int, pointer)
        self.bind("udev_monitor_get_fd", ctypes.c_int, pointer)
        self.bind("udev_monitor_receive_device", pointer, pointer)
        self.bind("udev_device_new_from_syspath", pointer, pointer, string)
        self.bind("udev_device_unref", pointer, pointer)
        self.bind("udev_device_get_syspath", string, pointer)
        self.bind("udev_device_get_action", string, pointer)
        self.bind("udev_device_get_property_value", string, pointer, string)

    def bind(self, name, result, *arguments):
        function = getattr(self.api, name)
        function.argtypes = arguments
        function.restype = result

    def __enter__(self):
        self.context = self.api.udev_new()
        if not self.context:
            raise RuntimeError("No se pudo inicializar udev")
        self.monitor = self.api.udev_monitor_new_from_netlink(self.context, b"udev")
        if not self.monitor:
            self.api.udev_unref(self.context)
            raise RuntimeError("No se pudo abrir el monitor de udev")
        try:
            if self.api.udev_monitor_filter_add_match_subsystem_devtype(self.monitor, b"input", None) < 0:
                raise RuntimeError("No se pudo filtrar el subsistema input")
            if self.api.udev_monitor_enable_receiving(self.monitor) < 0:
                raise RuntimeError("No se pudo activar el monitor de udev")
            self.fd = self.api.udev_monitor_get_fd(self.monitor)
            if self.fd < 0:
                raise RuntimeError("El monitor de udev no devolvió un descriptor")
        except RuntimeError:
            self.__exit__()
            raise
        return self

    def __exit__(self, *_):
        self.api.udev_monitor_unref(self.monitor)
        self.api.udev_unref(self.context)

    def joystick(self, device):
        return self.api.udev_device_get_property_value(device, b"ID_INPUT_JOYSTICK") == b"1"

    def existing(self):
        for path in sorted((SYS / "class/input").glob("event*")):
            try:
                resolved = path.resolve(strict=True)
            except FileNotFoundError:
                continue
            device = self.api.udev_device_new_from_syspath(self.context, os.fsencode(resolved))
            if device:
                try:
                    yield resolved, self.joystick(device)
                finally:
                    self.api.udev_device_unref(device)

    def receive(self):
        device = self.api.udev_monitor_receive_device(self.monitor)
        if not device:
            return None
        try:
            action = self.api.udev_device_get_action(device)
            path = self.api.udev_device_get_syspath(device)
            if action and path:
                return action.decode(), Path(os.fsdecode(path)), self.joystick(device)
            return None
        finally:
            self.api.udev_device_unref(device)


def is_compatible(path, joystick, allowed, sys_root=SYS):
    if not joystick or not INPUT_EVENT.fullmatch(path.name):
        return False
    if path.is_relative_to(sys_root / "devices/virtual/input"):
        return False
    identifiers = path.parent / "id"
    try:
        vendor, product, bus = [
            (identifiers / name).read_text().strip().lower() for name in ("vendor", "product", "bustype")
        ]
    except OSError:
        return False
    # xone reports the controller through BUS_VIRTUAL, even though its
    # sysfs device is a child of the physical wired or wireless transport.
    return bus in {"0003", "0005", "0006"} and f"{vendor}:{product}" in allowed


class Connections:
    def __init__(self, debounce):
        self.present = set()
        self.pending = set()
        self.debounce = debounce
        self.deadline = 0.0

    def add(self, path, now):
        if path not in self.present:
            self.present.add(path)
            self.pending.add(path)
            self.deadline = now + self.debounce
            logging.info("Mando Xbox conectado (%s)", Path(path).name)

    def remove(self, path):
        if path in self.present:
            self.present.remove(path)
            self.pending.discard(path)
            logging.info("Mando Xbox desconectado (%s)", Path(path).name)

    def ready(self, now):
        return bool(self.pending) and now >= self.deadline

    def consume(self):
        paths = self.pending.copy()
        self.pending.clear()
        return paths


def clock():
    return time.clock_gettime(time.CLOCK_BOOTTIME)


def watch():
    with CONFIG.open("rb") as file:
        settings = tomllib.load(file)
    allowed = {entry.lower() for entry in settings["xbox_usb_ids"]}
    connections = Connections(settings["debounce_seconds"])
    with Udev() as udev:
        poll = select.poll()
        poll.register(udev.fd, select.POLLIN)
        for path, joystick in udev.existing():
            if is_compatible(path, joystick, allowed):
                connections.add(path, clock())
        logging.info("Escuchando eventos de mandos Xbox mediante udev")

        while True:
            timeout = None
            if connections.pending:
                timeout = max(0, math.ceil((connections.deadline - clock()) * 1000))
            for _, flags in poll.poll(timeout):
                if flags & (select.POLLERR | select.POLLHUP | select.POLLNVAL):
                    raise RuntimeError("Se interrumpió el monitor de udev")
                while event := udev.receive():
                    action, path, joystick = event
                    if action == "remove":
                        connections.remove(path)
                    elif action in {"add", "change"} and is_compatible(path, joystick, allowed):
                        connections.add(path, clock())
            if connections.ready(clock()):
                if any(path.exists() for path in connections.consume()):
                    try:
                        result = subprocess.run([str(COMMAND), "open"], timeout=20, check=False)
                        if result.returncode:
                            logging.warning("No pudo abrirse Big Picture (código %s)", result.returncode)
                    except (OSError, subprocess.TimeoutExpired) as error:
                        logging.warning("No pudo abrirse Big Picture: %s", error)


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO, format="%(message)s")
    watch()
