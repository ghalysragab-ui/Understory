#!/usr/bin/env python3
"""Offline checks for the deferred wildlife catalogue. Does not load Godot."""
import argparse
import json
import re
import sys
from collections import Counter
from pathlib import Path

DEFAULT = Path(__file__).resolve().parents[1] / "future/wildlife/Understory-Wildlife.json"
# Review changes to the roster deliberately. New optional JSON fields are welcome.
GROUPS = {"Mammals", "Small mammals", "Large birds", "Amphibians", "Reptiles", "River fish"}
REQUIRED_TEXT = ("id", "common", "scientific", "group", "habitat", "appearance",
                 "behaviour", "occurrence", "mode")
LATER_FIELDS = ("dimensions", "speed", "hearing", "sight", "scent", "difficulty")


def positive_int(value):
    return type(value) is int and value > 0  # bool is an int subclass


def validate(data, expected):
    if not isinstance(data, dict) or not isinstance(data.get("species"), list):
        return ["Expected an object containing a species array."]
    rows = data["species"]
    errors = []
    if data.get("schema") != 2:
        errors.append("Expected catalogue schema 2.")
    if len(rows) != expected:
        errors.append(f"Expected {expected} records, got {len(rows)}.")

    ids, names = set(), set()
    for index, row in enumerate(rows):
        label = f"species[{index}]"
        if not isinstance(row, dict):
            errors.append(f"{label} must be an object.")
            continue
        missing = [k for k in REQUIRED_TEXT if not isinstance(row.get(k), str)
                   or not row[k].strip()]
        if missing:
            errors.append(f"{label} needs nonempty text for {', '.join(missing)}.")
            continue
        key = row["id"]
        name = " ".join(row["scientific"].casefold().split())
        if not re.fullmatch(r"[a-z][a-z0-9]*(?:_[a-z0-9]+)*", key):
            errors.append(f"{label} invalid stable ID {key!r}.")
        if key in ids or name in names:
            errors.append(f"{label} duplicate ID or scientific name at {key}.")
        ids.add(key)
        names.add(name)
        if row["group"] not in GROUPS:
            errors.append(f"{key} has an excluded or unknown group {row['group']!r}.")

        mass = row.get("gameMassMg")
        if not positive_int(mass):
            errors.append(f"{key} requires positive integer gameMassMg in milligrams.")
        # A free-text mass reference might describe one specimen or one sex.
        # Only check numerical bounds against an explicit game range in grams.
        bounds = row.get("adultRangeG")
        if bounds is not None or row["mode"] == "contract":
            if not (isinstance(bounds, list) and len(bounds) == 2
                    and all(map(positive_int, bounds)) and bounds[0] <= bounds[1]):
                errors.append(f"{key} needs an ordered pair of positive grams in adultRangeG.")
            elif positive_int(mass) and not bounds[0] * 1000 <= mass <= bounds[1] * 1000:
                errors.append(f"{key} gameMassMg outside adultRangeG after unit conversion.")

        ref, url = row.get("massReference"), row.get("massURL")
        if ref is not None or url is not None:
            if not (isinstance(ref, str) and ref.strip() and isinstance(url, str)
                    and re.match(r"https?://[^/\s]+", url)):
                errors.append(f"{key} needs both a mass reference and its URL or neither.")

        restricted = (row.get("health"), row.get("creditsPerKg"))
        if row["mode"] == "observe":
            if any(v is not None for v in restricted):
                errors.append(f"{key} observation-only records cannot have health or a payout.")
        elif row["mode"] == "contract":
            if not all(map(positive_int, restricted)):
                errors.append(f"{key} contract requires positive integer health and creditsPerKg.")
        else:
            errors.append(f"{key} invalid permission mode {row['mode']!r}.")
    return errors


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("file", type=Path, nargs="?", default=DEFAULT)
    parser.add_argument("--expected-count", type=int, default=122,
                        help="Use only for a deliberately revised catalogue size.")
    args = parser.parse_args()
    try:
        data = json.loads(args.file.read_text(encoding="utf-8"))
    except (OSError, ValueError) as exc:
        print(f"Cannot read {args.file}: {exc}", file=sys.stderr)
        return 1
    errors = validate(data, args.expected_count)
    if errors:
        print("\n".join(errors), file=sys.stderr)
        return 1
    rows = data["species"]
    counts = Counter(r["mode"] for r in rows)
    linked = sum(bool(r.get("massURL")) for r in rows)
    print(f"PASS {len(rows)} unique IDs, {counts['observe']} observe, "
          f"{counts['contract']} contract, {linked} linked weights, "
          f"{len(rows) - linked} provisional.")
    missing = [f"{key}={sum(r.get(key) is None for r in rows)}" for key in LATER_FIELDS]
    print("INFO Missing optional top-level fields for later stages: " + ", ".join(missing))
    return 0


if __name__ == "__main__":
    sys.exit(main())
