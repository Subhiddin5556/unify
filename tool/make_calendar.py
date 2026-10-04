#!/usr/bin/env python3
"""Builds the academic calendar from the university's published year table.

    .tooling/venv/bin/python tool/make_calendar.py

Writes timetables/unify-calendar.csv and prints the JSON the
`set_semester_calendar` RPC takes.

Two things to know before trusting the dates.

The published table is for the 2025-2026 year, and the live data is 2026-2027:
timetables labelled 2026, a semester running September to December 2026,
students using it now. A calendar for a year that has ended would never show.
So the *week structure* is shifted forward 364 days — 52 whole weeks, which
keeps every Monday a Monday — while fixed national holidays stay on their own
calendar dates, because the ninth of September is the ninth of September in any
year. Set SHIFT_DAYS to 0 to emit the table exactly as printed.

Moveable religious holidays are deliberately absent. Eid runs on the lunar
calendar and shifts about eleven days a year, so the printed table's red days
for it say nothing about next year. Those are for the admin to add once the
dates are announced.

The week kinds below are read off the colours in the published table, and the
boundaries between blocks are the part worth checking against it.
"""

import csv
import json
import pathlib
from datetime import date, timedelta

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "timetables"

# 52 weeks. Keeps weekday alignment; set to 0 for the printed year.
SHIFT_DAYS = 364

# Colour → what the legend calls it.
#   green  Ҳафтаи шиносоӣ ва дастурдиҳӣ      orientation
#   white  Ҳафтаи таълимии назариявӣ          teaching
#   blue   Санҷиши фосилавӣ (Р/1, Р/2)        midterm
#   yellow Давраи сессияи имтиҳонӣ            exams
#   cream  Ҷамъбасти сессия ва дарсҳои иловагӣ review
#   orange Таътил ва сессияи иловагӣ          break
#
# One entry per run of weeks, by the Monday each run starts on.
SEMESTER_ONE = {
    "name": "Semester 1",
    "first_monday": date(2025, 8, 25),
    "weeks": 22,
    "blocks": [
        (date(2025, 8, 25), 1, "orientation", "Orientation week"),
        (date(2025, 9, 1), 7, "teaching", "Teaching"),
        (date(2025, 10, 20), 1, "midterm", "Midterm R/1"),
        (date(2025, 10, 27), 7, "teaching", "Teaching"),
        (date(2025, 12, 15), 2, "midterm", "Midterm R/2"),
        (date(2025, 12, 29), 2, "exams", "Exam session"),
        (date(2026, 1, 12), 1, "review", "Session wrap-up"),
        (date(2026, 1, 19), 1, "break", "Break"),
    ],
}

SEMESTER_TWO = {
    "name": "Semester 2",
    "first_monday": date(2026, 1, 26),
    "weeks": 20,
    "blocks": [
        (date(2026, 1, 26), 1, "orientation", "Orientation week"),
        (date(2026, 2, 2), 6, "teaching", "Teaching"),
        (date(2026, 3, 16), 2, "midterm", "Midterm R/1"),
        (date(2026, 3, 30), 7, "teaching", "Teaching"),
        (date(2026, 5, 18), 1, "midterm", "Midterm R/2"),
        (date(2026, 5, 25), 2, "exams", "Exam session"),
        (date(2026, 6, 8), 1, "review", "Session wrap-up"),
    ],
}

# Fixed national holidays, on their own dates in whatever year the calendar
# lands in. Not shifted: these are calendar dates, not week positions.
FIXED_HOLIDAYS = [
    ((9, 9), (9, 9), "Independence Day"),
    ((11, 6), (11, 6), "Constitution Day"),
    ((1, 1), (1, 1), "New Year"),
    ((3, 8), (3, 8), "International Women's Day"),
    ((3, 21), (3, 24), "Navruz"),
    ((5, 1), (5, 1), "Labour Day"),
    ((5, 9), (5, 9), "Victory Day"),
]


def shifted(day: date) -> date:
    return day + timedelta(days=SHIFT_DAYS)


def periods(semester: dict) -> list[dict]:
    """One row per run of weeks, as inclusive date ranges."""
    out = []
    for monday, weeks, kind, name in semester["blocks"]:
        start = shifted(monday)
        end = start + timedelta(days=weeks * 7 - 1)
        out.append(
            {
                "kind": kind,
                "name": name,
                "start_date": start.isoformat(),
                "end_date": end.isoformat(),
            }
        )
    return out


def bounds(semester: dict) -> tuple[date, date]:
    start = shifted(semester["first_monday"])
    return start, start + timedelta(days=semester["weeks"] * 7 - 1)


def holidays(start: date, end: date) -> list[dict]:
    """The fixed holidays that fall inside this semester."""
    out = []
    for (m1, d1), (m2, d2), name in FIXED_HOLIDAYS:
        for year in {start.year, end.year}:
            try:
                first, last = date(year, m1, d1), date(year, m2, d2)
            except ValueError:
                continue
            if start <= first <= end:
                out.append(
                    {
                        "name": name,
                        "start_date": first.isoformat(),
                        "end_date": last.isoformat(),
                    }
                )
    out.sort(key=lambda h: h["start_date"])
    return out


def check(semester: dict, rows: list[dict]) -> None:
    """The constraint the database enforces, checked before it has to."""
    ordered = sorted(rows, key=lambda r: r["start_date"])
    for earlier, later in zip(ordered, ordered[1:]):
        if later["start_date"] <= earlier["end_date"]:
            raise SystemExit(
                f'{semester["name"]}: {earlier["name"]} ends '
                f'{earlier["end_date"]} but {later["name"]} starts '
                f'{later["start_date"]} — they overlap'
            )
    start, end = bounds(semester)
    covered = sum(
        (date.fromisoformat(r["end_date"]) - date.fromisoformat(r["start_date"])).days
        + 1
        for r in ordered
    )
    total = (end - start).days + 1
    if covered != total:
        print(
            f'  ! {semester["name"]}: {covered} of {total} days are in a '
            f"period — {total - covered} are not accounted for"
        )


def main() -> None:
    OUT.mkdir(exist_ok=True)
    rows: list[list[str]] = []
    payload: dict[str, dict] = {}

    for semester in (SEMESTER_ONE, SEMESTER_TWO):
        start, end = bounds(semester)
        block = periods(semester)
        check(semester, block)
        days_off = holidays(start, end)

        payload[semester["name"]] = {
            "start_date": start.isoformat(),
            "end_date": end.isoformat(),
            "periods": block,
            "holidays": days_off,
        }
        for row in block:
            rows.append(
                [
                    semester["name"],
                    "period",
                    row["kind"],
                    row["name"],
                    row["start_date"],
                    row["end_date"],
                ]
            )
        for row in days_off:
            rows.append(
                [
                    semester["name"],
                    "holiday",
                    "",
                    row["name"],
                    row["start_date"],
                    row["end_date"],
                ]
            )

    path = OUT / "unify-calendar.csv"
    with path.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.writer(handle)
        writer.writerow(["semester", "row", "kind", "name", "start", "end"])
        writer.writerows(rows)

    for name, data in payload.items():
        print(f'{name}: {data["start_date"]} to {data["end_date"]}  '
              f'{len(data["periods"])} periods, {len(data["holidays"])} holidays')
    print(f"\n  {path}")
    print("\nJSON for set_semester_calendar:")
    print(json.dumps(payload, indent=2))


if __name__ == "__main__":
    main()
