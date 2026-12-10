"""Close a focused media window on Xbox View + Menu, without grabbing input."""

import ctypes
import os
from pathlib import Path
import selectors
import struct
import time


INPUT = struct.Struct("@llHHi")
VIEW_MENU = {314, 315}
HOLD_SECONDS = 1.4
XBOX_PRODUCTS = {
    "028e", "02d1", "02dd", "02e0", "02e3", "02ea", "02fd", "0b00", "0b05",
    "0b0a", "0b0c", "0b12", "0b13", "0b20", "0b22",
}


class Chord:
    def __init__(self):
        self.pressed = set()
        self.deadline = None

    def read(self, packets, now):
        for _, _, kind, code, value in INPUT.iter_unpack(packets):
            if kind == 0 and code == 3:  # SYN_DROPPED
                self.pressed.clear()
            elif kind == 1 and code in VIEW_MENU and value in (0, 1):
                if value:
                    self.pressed.add(code)
                else:
                    self.pressed.discard(code)
            else:
                continue
            if self.pressed != VIEW_MENU:
                self.deadline = None
            elif self.deadline is None:
                self.deadline = now + HOLD_SECONDS

    def consume(self, now):
        if self.deadline is None or now < self.deadline:
            return False
        self.deadline = None
        self.pressed.clear()
        return True


def xbox_nodes():
    for candidate in Path("/sys/class/input").glob("event*"):
        try:
            physical = candidate.resolve(strict=True)
            if physical.is_relative_to("/sys/devices/virtual/input"):
                continue
            identity = physical.parent / "id"
            vendor, product, bus = [
                (identity / field).read_text().strip().lower()
                for field in ("vendor", "product", "bustype")
            ]
            if vendor != "045e" or product not in XBOX_PRODUCTS or bus not in {"0003", "0005", "0006"}:
                continue
            number = (physical / "dev").read_text().strip()
            if "E:ID_INPUT_JOYSTICK=1" in (Path("/run/udev/data") / f"c{number}").read_text().splitlines():
                yield Path("/dev/input") / candidate.name
        except OSError:
            continue


def watch_input_directory():
    # Wayland does not provide a global Gamepad API. Watch real input devices
    # only while one of the media shortcuts owns a window.
    libc = ctypes.CDLL(None, use_errno=True)
    fd = libc.inotify_init1(os.O_NONBLOCK | os.O_CLOEXEC)
    if fd < 0:
        return None
    mask = 0x00000004 | 0x00000080 | 0x00000100 | 0x00000200
    if libc.inotify_add_watch(fd, ctypes.c_char_p(b"/dev/input"), mask) < 0:
        os.close(fd)
        return None
    return fd


def wait_for_close(events, address, exists, close_if_focused):
    buffer = b""
    devices = {}
    with selectors.DefaultSelector() as selector:
        selector.register(events, selectors.EVENT_READ, "hypr")
        watcher = watch_input_directory()
        if watcher is not None:
            selector.register(watcher, selectors.EVENT_READ, "input-dir")

        def detach(path):
            fd, _ = devices.pop(path)
            selector.unregister(fd)
            os.close(fd)

        def refresh():
            available = set(xbox_nodes())
            for path in devices.keys() - available:
                detach(path)
            for path in available - devices.keys():
                try:
                    fd = os.open(path, os.O_RDONLY | os.O_NONBLOCK | os.O_CLOEXEC)
                except OSError:
                    continue
                selector.register(fd, selectors.EVENT_READ, path)
                devices[path] = fd, Chord()

        try:
            refresh()
            while True:
                now = time.monotonic()
                deadlines = [chord.deadline for _, chord in devices.values() if chord.deadline is not None]
                timeout = max(0, min(deadlines) - now) if deadlines else None
                for key, _ in selector.select(timeout):
                    if key.data == "hypr":
                        data = events.recv(32768)
                        if not data:
                            return
                        *lines, buffer = (buffer + data).split(b"\n")
                        if any(line.startswith(b"closewindow>>") for line in lines) and not exists(address):
                            return
                    elif key.data == "input-dir":
                        os.read(watcher, 32768)
                        refresh()
                    elif key.data in devices:
                        fd, chord = devices[key.data]
                        try:
                            data = os.read(fd, INPUT.size * 32)
                        except BlockingIOError:
                            continue
                        except OSError:
                            data = b""
                        if data:
                            chord.read(data, time.monotonic())
                        else:
                            detach(key.data)
                for _, chord in devices.values():
                    if chord.consume(time.monotonic()):
                        close_if_focused(address)
        finally:
            for path in list(devices):
                detach(path)
            if watcher is not None:
                os.close(watcher)
