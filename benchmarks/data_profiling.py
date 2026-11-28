"""Profile the complete BGL source without modifying or exporting raw logs."""
import argparse
import hashlib
import json
import re
from collections import Counter
from datetime import date, datetime
from pathlib import Path
from time import perf_counter

ROOT = Path(__file__).resolve().parent.parent
EVENT_TYPES = {"RAS", "NULL"}
KNOWN_LEVELS = {"INFO", "WARNING", "ERROR", "FATAL", "SEVERE", "FAILURE"}
TIME_PATTERN = re.compile(r"\d{4}-\d{2}-\d{2}-\d{2}\.\d{2}\.\d{2}\.\d{6}")
DATE_PATTERN = re.compile(r"\d{4}\.\d{2}\.\d{2}")


def parse_header(text):
    # BGL reference layout: Label Timestamp Date Node Time NodeRepeat
    # Type Component Level Content. Some lines may omit NodeRepeat.
    parts = text.split(maxsplit=9)
    candidates = []
    if len(parts) >= 9 and parts[6] in EVENT_TYPES:
        candidates.append(("standard", 6))
    if len(parts) >= 8 and parts[5] in EVENT_TYPES:
        candidates.append(("without_node_repeat", 5))
    if not candidates:
        raise ValueError("unrecognized_header")
    if len(candidates) > 1:
        plausible = [c for c in candidates if parts[c[1] + 2] in KNOWN_LEVELS]
        if len(plausible) != 1:
            raise ValueError("ambiguous_header")
        candidates = plausible
    fmt, pos = candidates[0]
    try:
        unix = int(parts[1])
        if not DATE_PATTERN.fullmatch(parts[2]):
            raise ValueError()
        day = date.fromisoformat(parts[2].replace(".", "-"))
        t = parts[4]
        if not TIME_PATTERN.fullmatch(t):
            raise ValueError()
        detailed = datetime.fromisoformat(
            t[:10] + "T" + t[11:19].replace(".", ":") + t[19:]
        )
    except (ValueError, OverflowError):
        raise ValueError("invalid_temporal_fields") from None
    # A separate split preserves the rest of the message as a single field.
    fields = parts if pos == 6 else text.split(maxsplit=8)
    message = fields[pos + 3] if len(fields) > pos + 3 else ""
    return {
        "format": fmt, "date": day.isoformat(), "unix": unix,
        "date_consistent": day == detailed.date(), "node": parts[3],
        "event_type": parts[pos], "component": parts[pos + 1],
        "severity": parts[pos + 2], "message_empty": not message.strip(),
    }


def profile(path):
    start = perf_counter()
    hasher = hashlib.sha256()
    quality, formats, errors = Counter(), Counter(), Counter()
    labels, levels, types, components, days = (Counter() for _ in range(5))
    nodes = set()
    examples = []
    total = offset = 0
    min_unix = max_unix = None
    with path.open("rb") as stream:
        for total, raw in enumerate(stream, 1):
            line_offset = offset
            offset += len(raw)
            hasher.update(raw)
            try:
                text = raw.decode("utf-8")
                if not text.strip():
                    raise ValueError("empty_line")
                label = text.split(maxsplit=1)[0]
                labels[label] += 1
                event = parse_header(text)
            except UnicodeDecodeError:
                reason = "invalid_utf8"
            except ValueError as exc:
                reason = str(exc)
            else:
                reason = None
                quality["parsed"] += 1
                formats[event["format"]] += 1
                levels[event["severity"]] += 1
                types[event["event_type"]] += 1
                components[event["component"]] += 1
                days[event["date"]] += 1
                nodes.add(event["node"])
                quality["empty_messages"] += int(event["message_empty"])
                quality["date_inconsistencies"] += int(not event["date_consistent"])
                quality["unknown_severity"] += int(event["severity"] not in KNOWN_LEVELS)
                unix = event["unix"]
                min_unix = unix if min_unix is None else min(min_unix, unix)
                max_unix = unix if max_unix is None else max(max_unix, unix)
            if reason is not None:
                errors[reason] += 1
                if len(examples) < 20:
                    examples.append({"line_number": total, "source_offset": line_offset, "reason": reason})
            if total % 500_000 == 0:
                print(f"[PROGRESS] {total:,} lines scanned", flush=True)
    elapsed = perf_counter() - start
    parsed = quality["parsed"]
    return {
        "dataset": path.name,
        "sha256": hasher.hexdigest(),
        "total_lines": total,
        "size_bytes": offset,
        "parsed_lines": parsed,
        "rejected_lines": total - parsed,
        "parse_success_pct": round(100 * parsed / total, 6) if total else None,
        "format_counts": dict(formats),
        "quality": {
            "empty_messages": quality["empty_messages"],
            "date_inconsistencies": quality["date_inconsistencies"],
            "unknown_severity": quality["unknown_severity"],
            "unknown_severity_values": {k: v for k, v in levels.items() if k not in KNOWN_LEVELS},
            "rejection_reasons": dict(errors),
            "rejection_examples": examples,
        },
        "alerts": {
            "labeled_lines": sum(labels.values()),
            "non_alert": labels["-"],
            "alert": sum(labels.values()) - labels["-"],
            "unclassified_lines": total - sum(labels.values()),
            "label_counts": dict(labels.most_common()),
        },
        "severity_counts": dict(levels.most_common()),
        "event_type_counts": dict(types.most_common()),
        "component_counts": dict(components.most_common()),
        "cardinality": {"nodes": len(nodes), "components": len(components),
                        "event_types": len(types), "severity_levels": len(levels), "dates": len(days)},
        "temporal": {"first_date": min(days, default=None), "last_date": max(days, default=None),
                     "min_timestamp_unix": min_unix, "max_timestamp_unix": max_unix,
                     "daily_counts": dict(sorted(days.items()))},
        "performance": {"elapsed_seconds": round(elapsed, 3),
                        "lines_per_second": round(total / elapsed, 2) if elapsed else None},
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", type=Path, default=ROOT / "data/raw/bgl/BGL.log")
    parser.add_argument("--output", type=Path, default=ROOT / "benchmarks/results/bgl_profile.json")
    args = parser.parse_args()
    if args.input.resolve() == args.output.resolve():
        parser.error("Input and output must be different files")
    report = profile(args.input)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(report, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    for key in ("total_lines", "size_bytes", "sha256", "parsed_lines", "rejected_lines", "parse_success_pct", "format_counts", "severity_counts", "cardinality", "performance"):
        print(f"{key}: {report[key]}")
    print(f"Report: {args.output}")


if __name__ == "__main__":
    main()
