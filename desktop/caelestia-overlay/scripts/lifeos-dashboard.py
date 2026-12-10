#!/usr/bin/env python3
"""Read only the LifeOS records used by the Caelestia dashboard."""

from collections import Counter
import ctypes
from datetime import datetime
import json
import math
import os
from pathlib import Path
import sqlite3
import subprocess
import time
from zoneinfo import ZoneInfo

ORIGIN = os.environ.get("MYARCH_LIFEOS_STORAGE_ORIGIN", "")
HABITS_KEY = "lifeos-v1"
GYM_KEY = "lifeos-fitness-dashboard-v1"
BUSINESS_KEY = "fhub-clean-v7"
MONTHS = "ene feb mar abr may jun jul ago sep oct nov dic".split()


def read_zen():
    config = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
    profiles = config / "zen"
    if not ORIGIN or "/" in ORIGIN or ".." in ORIGIN:
        return {}
    databases = list(profiles.glob(f"*/storage/default/{ORIGIN}/ls/data.sqlite"))
    if not databases:
        return {}
    database = max(databases, key=lambda path: path.stat().st_mtime_ns)

    # Zen keeps its LocalStorage SQLite file exclusively locked. Take a stable
    # snapshot in memory so the desktop never writes to the browser profile.
    for _ in range(3):
        before = database.stat()
        journal = Path(f"{database}-journal")
        if not (journal.exists() and journal.stat().st_size):
            data = database.read_bytes()
            after = database.stat()
            if (before.st_ino, before.st_size, before.st_mtime_ns) == (
                after.st_ino, after.st_size, after.st_mtime_ns
            ) and not (journal.exists() and journal.stat().st_size):
                break
        time.sleep(0.1)
    else:
        raise OSError("Zen LocalStorage is being updated")
    with sqlite3.connect(":memory:") as connection:
        connection.deserialize(data)
        rows = connection.execute(
            "SELECT key, value, conversion_type, compression_type FROM data WHERE key IN (?, ?, ?)",
            (HABITS_KEY, GYM_KEY, BUSINESS_KEY),
        ).fetchall()
    return {key: decode(value, encoding, compression) for key, value, encoding, compression in rows}


def decode(value, encoding, compression):
    if isinstance(value, str):
        return json.loads(value)
    if compression == 1:  # Mozilla LocalStorage's Snappy codec
        snappy = ctypes.CDLL("libsnappy.so.1")
        length = ctypes.c_size_t()
        if snappy.snappy_uncompressed_length(value, ctypes.c_size_t(len(value)), ctypes.byref(length)):
            raise ValueError("Invalid LocalStorage length")
        output = ctypes.create_string_buffer(length.value)
        if snappy.snappy_uncompress(value, ctypes.c_size_t(len(value)), output, ctypes.byref(length)):
            raise ValueError("Invalid LocalStorage data")
        value = output.raw
    return json.loads(value.decode("utf-8" if encoding == 1 else "utf-16-le"))


def read_planner():
    target = os.environ.get("MYARCH_LIFEOS_PLANNER_SSH")
    if not target:
        return {}
    key = Path.home() / ".ssh/caelestia-lifeos"
    response = subprocess.run(
        ["/usr/bin/ssh", "-F", "/dev/null", "-T", "-i", str(key),
         "-oBatchMode=yes", "-oStrictHostKeyChecking=yes", "-oIdentitiesOnly=yes",
         "-oConnectTimeout=4", "--", target],
        stdin=subprocess.DEVNULL, capture_output=True, check=True, timeout=9,
    )
    return json.loads(response.stdout)


def number(value):
    return value if type(value) in (int, float) and math.isfinite(value) else 0


def chart(labels, *values):
    return {"labels": labels, "values": [[round(v, 2) for v in group] for group in values]}


def gym_charts(records):
    volume = Counter()
    for workout in records.get("workouts", []):
        exercises = workout.get("exercises", [])
        volume[workout["date"]] += sum(
            max(0, number(row.get("weight"))) * number(row.get("reps"))
            for exercise in exercises for row in exercise.get("sets", [])
        )
    dates = sorted(volume)[-6:]
    weights = {row["date"]: number(row.get("weight")) for row in records.get("body", [])
               if number(row.get("weight")) > 0}
    weigh_ins = sorted(weights)[-6:]
    return {
        "volume": chart(dates, [volume[day] for day in dates]),
        "weight": chart(weigh_ins, [weights[day] for day in weigh_ins]),
    }


def month_label(value):
    year, month = value.split("-")
    return f"{MONTHS[int(month) - 1]} {year[-2:]}"


def business_charts(records):
    expenses = records.get("expenses", [])
    incomes = records.get("incomes", [])
    groups = []
    for collection in (incomes, expenses):
        totals = Counter()
        for row in collection:
            totals[row["date"][:7]] += number(row.get("amount"))
        groups.append(totals)
    year_data = records.get("yearlyData", {})
    # The annual overview also permits standalone monthly totals. Its entries
    # take precedence only in months without a corresponding transaction list.
    for year, entry in year_data.items():
        for label, totals in zip(("income", "expenses"), groups):
            for index, value in enumerate(entry.get(label, [])[:12], 1):
                if number(value):
                    totals.setdefault(f"{year}-{index:02}", value)
    latest = max((set(groups[0]) | set(groups[1])), default="")
    months = []
    if latest:
        year, month = map(int, latest.split("-"))
        offset = year * 12 + month - 1
        months = [f"{i // 12:04}-{i % 12 + 1:02}" for i in range(offset - 5, offset + 1)]
    categories = Counter()
    for row in expenses:
        if row["date"][:7] in months:
            categories[row.get("category") or "Sin categoría"] += number(row.get("amount"))
    top = categories.most_common(5)
    return {
        "flow": chart([month_label(month) for month in months],
                      *([group[month] for month in months] for group in groups)),
        "categories": chart([name for name, _ in top], [total for _, total in top]),
        "currency": records.get("currency") or "EUR",
    }


def main():
    report = {}
    try:
        records = read_zen()
        state = records.get(HABITS_KEY, {})
        today = datetime.now(ZoneInfo("Europe/Madrid")).date().isoformat()
        done = set(state.get("logs", {}).get(today, []))
        report["localHabits"] = [
            {"name": h["name"], "category": h.get("category"), "emoji": h.get("emoji"),
             "frequency": h.get("frequency"), "target": h.get("target"),
             "done": h["id"] in done, "paused": h.get("status") == "paused"}
            for h in state.get("habits", []) if h.get("status") in ("active", "paused")
        ]
        report["gym"] = gym_charts(records.get(GYM_KEY, {}))
        report["business"] = business_charts(records.get(BUSINESS_KEY, {}))
    except (OSError, sqlite3.Error, ValueError, TypeError, KeyError):
        report["zenError"] = True
    try:
        remote = read_planner()
        report["agenda"] = remote["agenda"]
        report["accountHabits"] = remote["habits"]
    except (OSError, subprocess.SubprocessError, ValueError, KeyError):
        report["plannerError"] = True
    print(json.dumps(report, ensure_ascii=False))


if __name__ == "__main__":
    main()
