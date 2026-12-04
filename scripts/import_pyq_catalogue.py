#!/usr/bin/env python3
"""Download and parse the user-supplied JEE/AIEEE paper catalogue Gist.

Usage:
    python scripts/import_pyq_catalogue.py

The output contains paper metadata and original PDF links only. It does not
download PDFs or extract copyrighted question text/answer keys.
"""
from __future__ import annotations

import json
import re
import urllib.request
from pathlib import Path

GIST_ID = "d4279f7660aa6eca1fc873d81a4fdeaf"
GIST_OWNER = "Alimammiya"
RAW_URL = f"https://gist.githubusercontent.com/{GIST_OWNER}/{GIST_ID}/raw/"
OUTPUT = Path("data/pyq_papers_2002_2025.json")


def main() -> None:
    request = urllib.request.Request(
        RAW_URL, headers={"User-Agent": "Study-Arena-PYQ-Catalogue-Importer"}
    )
    with urllib.request.urlopen(request, timeout=30) as response:
        markdown = response.read().decode("utf-8", errors="replace")

    # Keep only unique Google Drive PDF links found in the source markdown.
    links = list(dict.fromkeys(re.findall(
        r"https://drive\.google\.com/file/d/[A-Za-z0-9_-]+/view", markdown
    )))
    if not links:
        raise SystemExit("No Google Drive paper links found; source format may have changed.")

    records = []
    for url in links:
        file_id = url.rsplit("/d/", 1)[-1].split("/", 1)[0]
        records.append({
            "paper_title": "",
            "exam_name": "",
            "exam_year": None,
            "session_name": None,
            "exam_date": None,
            "shift_name": None,
            "source_url": url,
            "source_file_id": file_id,
            "source_name": f"User-provided Gist: {GIST_OWNER}/{GIST_ID}",
            "verification_status": "unverified",
        })

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text(json.dumps(records, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Wrote {len(records)} unique paper links to {OUTPUT}")
    print("Note: links only; metadata and PDF contents still require verification.")


if __name__ == "__main__":
    main()
