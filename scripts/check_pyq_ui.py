#!/usr/bin/env python3
"""Static checks for the Study Arena PYQ catalogue integration.

Run from the repository root:
    python scripts/check_pyq_ui.py

Checks catalogue data, required page controls, navigation targets, and inline
JavaScript syntax (Node.js must be installed for the final check).
"""
from __future__ import annotations

import csv
import shutil
import subprocess
import tempfile
from html.parser import HTMLParser
from pathlib import Path

HTML_FILE = Path("index.html")
CSV_FILE = Path("data/pyq_papers_2002_2025.csv")
EXPECTED_ROWS = 173
EXPECTED_PAGES = {
    "home", "play", "practice", "papers", "battle", "history",
    "leaderboard", "profile",
}
# Battle is opened from the Play flow, not from a separate navigation tab.
EXPECTED_NAV_PAGES = EXPECTED_PAGES - {"battle"}
REQUIRED_PYQ_IDS = {
    "pyqSearch", "pyqExam", "pyqYear", "pyqCount", "pyqList",
    "pyqPrev", "pyqNext", "pyqPageLabel",
}


class ArenaHTMLParser(HTMLParser):
    def __init__(self) -> None:
        super().__init__(convert_charrefs=False)
        self.ids: set[str] = set()
        self.page_sections: set[str] = set()
        self.nav_pages: dict[str, set[str]] = {"nav": set(), "mobile-nav": set()}
        self.current_nav: str | None = None
        self.inline_scripts: list[str] = []
        self._script_buffer: list[str] | None = None

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        attrs_dict = dict(attrs)
        element_id = attrs_dict.get("id")
        if element_id:
            self.ids.add(element_id)
            if element_id.startswith("page-"):
                self.page_sections.add(element_id.removeprefix("page-"))

        if tag == "nav":
            classes = (attrs_dict.get("class") or "").split()
            if "mobile-nav" in classes:
                self.current_nav = "mobile-nav"
            elif "nav" in classes:
                self.current_nav = "nav"

        page = attrs_dict.get("data-page")
        if page and self.current_nav:
            self.nav_pages[self.current_nav].add(page)

        if tag == "script" and "src" not in attrs_dict:
            self._script_buffer = []

    def handle_data(self, data: str) -> None:
        if self._script_buffer is not None:
            self._script_buffer.append(data)

    def handle_endtag(self, tag: str) -> None:
        if tag == "script" and self._script_buffer is not None:
            self.inline_scripts.append("".join(self._script_buffer))
            self._script_buffer = None
        elif tag == "nav":
            self.current_nav = None


def fail(message: str) -> None:
    raise SystemExit("PYQ UI check FAILED: " + message)


def check_catalogue() -> None:
    if not CSV_FILE.exists():
        fail(f"missing {CSV_FILE}")
    with CSV_FILE.open(newline="", encoding="utf-8-sig") as file:
        reader = csv.DictReader(file)
        required = {"exam_name", "exam_year", "paper_title", "source_url", "verification_status"}
        missing = required - set(reader.fieldnames or [])
        if missing:
            fail("CSV missing columns: " + ", ".join(sorted(missing)))
        rows = list(reader)

    if len(rows) != EXPECTED_ROWS:
        fail(f"expected {EXPECTED_ROWS} catalogue records, found {len(rows)}")
    counts: dict[str, int] = {}
    for row in rows:
        exam = row["exam_name"].strip()
        counts[exam] = counts.get(exam, 0) + 1
        url = row["source_url"].strip()
        if not url.startswith("https://drive.google.com/file/d/"):
            fail(f"invalid source URL: {url}")
        if row["verification_status"].strip() != "unverified":
            fail("catalogue contains a record not marked unverified")
    if counts != {"JEE Main": 158, "AIEEE": 15}:
        fail(f"unexpected exam split: {counts}")
    if len({row["source_url"].strip() for row in rows}) != EXPECTED_ROWS:
        fail("duplicate source URLs found")
    print(f"PASS catalogue: {len(rows)} records, 15 AIEEE + 158 JEE Main")


def check_html() -> None:
    if not HTML_FILE.exists():
        fail(f"missing {HTML_FILE}")
    parser = ArenaHTMLParser()
    parser.feed(HTML_FILE.read_text(encoding="utf-8"))
    missing_ids = REQUIRED_PYQ_IDS - parser.ids
    if missing_ids:
        fail("missing PYQ controls: " + ", ".join(sorted(missing_ids)))
    if not EXPECTED_PAGES.issubset(parser.page_sections):
        fail("missing page sections: " + ", ".join(sorted(EXPECTED_PAGES - parser.page_sections)))
    for nav_name in ("nav", "mobile-nav"):
        missing = EXPECTED_NAV_PAGES - parser.nav_pages[nav_name]
        if missing:
            fail(f"{nav_name} is missing pages: " + ", ".join(sorted(missing)))
    if "./data/pyq_papers_2002_2025.csv" not in HTML_FILE.read_text(encoding="utf-8"):
        fail("page does not load the committed CSV catalogue")
    if not parser.inline_scripts:
        fail("no inline JavaScript was found")
    print("PASS page: PYQ controls, all page sections, desktop/mobile navigation")


def check_javascript() -> None:
    node = shutil.which("node")
    if not node:
        fail("Node.js is required to syntax-check inline JavaScript")
    parser = ArenaHTMLParser()
    parser.feed(HTML_FILE.read_text(encoding="utf-8"))
    for index, script in enumerate(parser.inline_scripts, start=1):
        if not script.strip():
            continue
        with tempfile.NamedTemporaryFile("w", suffix=".js", encoding="utf-8", delete=False) as temp:
            temp.write(script)
            temp_path = Path(temp.name)
        try:
            result = subprocess.run(
                [node, "--check", str(temp_path)],
                capture_output=True, text=True, check=False,
            )
        finally:
            temp_path.unlink(missing_ok=True)
        if result.returncode:
            fail(f"inline script {index} has a syntax error:\n{result.stderr.strip()}")
    print(f"PASS JavaScript: syntax checked {len(parser.inline_scripts)} inline script block(s)")


def main() -> None:
    check_catalogue()
    check_html()
    check_javascript()
    print("All PYQ UI checks passed.")


if __name__ == "__main__":
    main()
