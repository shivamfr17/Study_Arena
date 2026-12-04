#!/usr/bin/env python3
"""Validate the structure and basic integrity of the JEE PYQ link catalogue.

Run from the repository root:
    python scripts/check_pyq_catalogue.py
"""
from __future__ import annotations

import csv
from collections import Counter
from pathlib import Path

CATALOGUE = Path("data/pyq_papers_2002_2025.csv")
EXPECTED_TOTAL = 173
REQUIRED_COLUMNS = {
    "exam_name", "exam_year", "paper_title", "source_url",
    "verification_status",
}


def main() -> None:
    if not CATALOGUE.exists():
        raise SystemExit(f"Missing catalogue: {CATALOGUE}")

    with CATALOGUE.open(newline="", encoding="utf-8-sig") as file:
        reader = csv.DictReader(file)
        columns = set(reader.fieldnames or [])
        missing = REQUIRED_COLUMNS - columns
        if missing:
            raise SystemExit(f"Missing CSV columns: {', '.join(sorted(missing))}")
        rows = list(reader)

    if len(rows) != EXPECTED_TOTAL:
        raise SystemExit(f"Expected {EXPECTED_TOTAL} rows, found {len(rows)}")

    urls = [row["source_url"].strip() for row in rows]
    if any(not url for url in urls):
        raise SystemExit("One or more rows have an empty source_url")
    if len(urls) != len(set(urls)):
        raise SystemExit("Duplicate source URLs found")

    counts = Counter(row["exam_name"].strip() for row in rows)
    expected = Counter({"AIEEE": 15, "JEE Main": 158})
    if counts != expected:
        raise SystemExit(f"Unexpected exam counts: {dict(counts)}")

    invalid_urls = [
        url for url in urls
        if not url.startswith("https://drive.google.com/file/d/")
    ]
    if invalid_urls:
        raise SystemExit(f"{len(invalid_urls)} URLs are not Google Drive file links")

    unverified = sum(row["verification_status"].strip() == "unverified" for row in rows)
    print("Catalogue structure: PASS")
    print(f"Rows: {len(rows)} | AIEEE: {counts['AIEEE']} | JEE Main: {counts['JEE Main']}")
    print(f"Unique Google Drive links: {len(set(urls))}")
    print(f"Still marked unverified: {unverified}")
    print("Note: this checks metadata structure, not PDF availability or answer accuracy.")


if __name__ == "__main__":
    main()
