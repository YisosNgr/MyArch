"""Keep previously closed copies of a synced window out of Zen's startup."""

import configparser
import ctypes
import fcntl
import json
import os
from pathlib import Path
import sys
import tempfile


def tab_history(window):
    return [
        (tab.get("userContextId", 0), [entry.get("url") for entry in tab.get("entries", [])])
        for tab in window.get("tabs", [])
    ]


def repair_session(profile):
    session = profile / "sessionstore.jsonlz4"
    # Use the same profile lock as Zen. The browser owns it while running.
    with (profile / ".parentlock").open("a") as lock:
        fcntl.lockf(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        if not session.is_file():
            return
        original = session.read_bytes()
        magic = b"mozLz40\0"
        if len(original) < 12 or not original.startswith(magic):
            raise ValueError("invalid session header")
        size = int.from_bytes(original[8:12], "little")
        lz4 = ctypes.CDLL("liblz4.so.1")
        decoded = ctypes.create_string_buffer(size)
        if lz4.LZ4_decompress_safe(original[12:], decoded, len(original) - 12, size) != size:
            raise ValueError("invalid compressed session")

        state = json.loads(decoded.raw)
        windows = state.get("windows", [])
        active_histories = [tab_history(w) for w in windows if not w.get("_shouldRestore")]
        kept = []
        duplicates = []
        selected = state.get("selectedWindow", 0)
        for index, window in enumerate(windows, 1):
            if window.get("_shouldRestore") and tab_history(window) in active_histories:
                duplicates.append(window)
                if index < state.get("selectedWindow", 0):
                    selected -= 1
            else:
                kept.append(window)
        if not duplicates:
            return

        state["windows"] = kept
        state["selectedWindow"] = min(selected, len(kept))
        for window in duplicates:
            window.pop("_shouldRestore")
        state["_closedWindows"] = duplicates + state.get("_closedWindows", [])
        data = json.dumps(state, ensure_ascii=True, separators=(",", ":")).encode()
        compressed = ctypes.create_string_buffer(lz4.LZ4_compressBound(len(data)))
        length = lz4.LZ4_compress_default(data, compressed, len(data), len(compressed))
        if length <= 0:
            raise ValueError("could not compress session")

        try:
            backup_path = profile / "sessionstore.before-single-window.jsonlz4"
            with open(backup_path, "xb", opener=_private_file) as backup:
                backup.write(original)
        except FileExistsError:
            pass

        with tempfile.NamedTemporaryFile(dir=profile, delete=False) as output:
            temporary = Path(output.name)
            try:
                output.write(magic + len(data).to_bytes(4, "little") + compressed.raw[:length])
                output.close()
                temporary.replace(session)
            finally:
                temporary.unlink(missing_ok=True)


def _private_file(path, flags):
    return os.open(path, flags, 0o600)


def main():
    args = sys.argv[1:]
    new_window = args == ["--keybind-new-window"]
    if new_window:
        args = []
    root = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "zen"
    profiles = configparser.ConfigParser(interpolation=None)
    try:
        profiles.read(root / "profiles.ini")
        installs = {
            profiles[section]["Default"]
            for section in profiles.sections()
            if section.startswith("Install") and "Default" in profiles[section]
        }
        if len(installs) == 1:
            repair_session(root / installs.pop())
    except BlockingIOError:
        if new_window:
            args = ["--new-window", "about:newtab"]
    except (OSError, ValueError, configparser.Error) as error:
        print(f"Zen session: {error}", file=sys.stderr)
    os.execvp("zen-browser", ["zen-browser", *args])


if __name__ == "__main__":
    main()
