#!/usr/bin/env python3
"""Check the source links in data/pyq_papers_2002_2025.csv.

Run from the repository root:
    python scripts/validate_pyq_links.py

Creates reports/pyq_link_validation.csv. A successful HTTP response only
confirms that the URL responds; it does not verify the paper's contents.
"""
from __future__ import annotations

import csv
import concurrent.futures
import urllib.error
import urllib.request
from pathlib import Path

INPUT = Path("data/pyq_papers_2002_2025.csv")
OUTPUT = Path("reports/pyq_link_validation.csv")
TIMEOUT = 15


def check(row: dict[str, str]) -> dict[str, str]:
    url = row["source_url"].strip()
    status = "ERROR"
    detail = ""
    for method in ("HEAD", "GET"):
        request = urllib.request.Request(
            url,
            method=method,
            headers={"User-Agent": "Study-Arena-PYQ-Link-Validator/1.0"},
        )
        try:
            with urllib.request.urlopen(request, timeout=TIMEOUT) as response:
                status = str(response.status)
                detail = response.geturl()
                break
        except urllib.error.HTTPError as exc:
            status = str(exc.code)
            detail = str(exc.reason)
            if method == "HEAD" and exc.code in (403, 405, 501):
                continue
            break
        except Exception as exc:
            detail = str(exc)
            if method == "HEAD":
                continue
            break

    return {
        "exam_name": row.get("exam_name", ""),
        "exam_year": row.get("exam_year", ""),
        "paper_title": row.get("paper_title", ""),
        "source_url": url,
        "http_status": status,
        "check_detail": detail[:300],
        "content_verified": "no",
    }


def main() -> None:
    if not INPUT.exists():
        raise SystemExit(f"Missing input file: {INPUT}")

    with INPUT.open(newline="", encoding="utf-8-sig") as file:
        rows = list(csv.DictReader(file))

    if not rows:
        raise SystemExit("No catalogue rows found.")

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:
        results = list(pool.map(check, rows))

    with OUTPUT.open("w", newline="", encoding="utf-8") as file:
        writer = csv.DictWriter(file, fieldnames=list(results[0]))
        writer.writeheader()
        writer.writerows(results)

    ok = sum(item["http_status"].startswith("2") for item in results)
    print(f"Checked {len(results)} links: {ok} returned 2xx, {len(results)-ok} need review.")
    print(f"Report: {OUTPUT}")
    print("Note: manually open PDFs to verify paper metadata and answer keys.")


if __name__ == "__main__":
    main()
