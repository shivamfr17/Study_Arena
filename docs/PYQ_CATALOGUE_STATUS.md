# JEE PYQ Catalogue — Import Status

## Source and scope

The initial catalogue was extracted from the user-provided Gist Markdown source:

https://gist.github.com/Alimammiya/d4279f7660aa6eca1fc873d81a4fdeaf

The source lists AIEEE papers for 2002–2012 and JEE Main papers for 2013–2025. It contains 173 unique Google Drive PDF links:

- AIEEE: 15 records
- JEE Main: 158 records
- Total: 173 records

## Records by year

| Year | Records |
|---|---:|
| 2002–2011 | 1 per year |
| 2012 | 5 |
| 2013 | 5 |
| 2014 | 5 |
| 2015 | 3 |
| 2016 | 3 |
| 2017 | 3 |
| 2018 | 5 |
| 2019 | 16 |
| 2020 | 16 |
| 2021 | 26 |
| 2022 | 22 |
| 2023 | 24 |
| 2024 | 20 |
| 2025 | 10 |

## Data integrity and limitations

- The 173 source URLs were deduplicated.
- Each catalogue row should retain exam, year, session/date/shift where available, paper title, and source PDF URL.
- All records are **unverified**: the linked PDFs and their answer keys have not yet been individually opened and checked.
- The source article says the PDFs include answer keys, but that claim has not been independently verified.
- The source does not include 2026 papers.
- This is a paper-link catalogue, **not** an extracted question bank. No question text, diagrams, or answer keys have been imported.
- A publicly accessible PDF is not automatically licensed for republication. Until reuse permissions are checked, the app should link to the original source rather than copy question text or diagrams.
- Do not use these papers in scored 1v1 battles until the question content and correct answers have been independently verified and answer keys are kept server-side.

## Import progress

- [x] Added the 173-row metadata catalogue at `data/pyq_papers_2002_2025.csv` on the feature branch.
- [x] Checked that the committed CSV contains 173 Google Drive PDF links with 173 unique file IDs.
- [ ] Run `python scripts/validate_pyq_links.py` from the repository root to check source URL responses; review `reports/pyq_link_validation.csv`.
- [ ] Manually open each PDF and confirm that its contents match the listed year/session/date/shift.
- [ ] Check reuse permissions for each source.
- [ ] Extract question text and diagrams only where permitted.
- [ ] Independently verify answer keys.
- [ ] Load approved questions and answer keys into separate database tables, with no public read policy for answer keys.

## Local checks

Run these from the repository root:

```bash
python scripts/check_pyq_catalogue.py
python scripts/validate_pyq_links.py
```

The first command checks the CSV header, expected 173-row count, exam split,
unique source URLs, and Google Drive link format without using the network.
The second checks whether source URLs respond over HTTP. Neither command
confirms that a PDF contains the correct paper or that its answer key is accurate.


## Study Arena interface

- [x] Added a PYQ Papers page to the existing app navigation (desktop and mobile).
- [x] Added search by title/year/session/date/shift, exam and year filters, and pagination.
- [x] Loaded the catalogue from `data/pyq_papers_2002_2025.csv` at runtime.
- [x] Added safe links to the original Google Drive PDFs.
- [x] Clearly labelled every catalogue record as unverified and kept it out of the live battle question engine.
- [ ] Deploy this feature branch to a preview and test it in a browser.
- [ ] Review and apply the Supabase migration only after approval; no live migration has been applied.
- [ ] Verify PDF contents, answer keys, and reuse permissions before importing question content.


## Release checks and database seed

- [x] Added `scripts/check_pyq_ui.py` to check catalogue structure, page sections, desktop/mobile navigation, PYQ controls, and inline JavaScript syntax (Node.js required).
- [x] Added `.github/workflows/pyq-checks.yml` to run the catalogue and UI checks on relevant pushes and pull requests.
- [x] Added `supabase/seed/pyq_papers_2002_2025.sql` with the 173 paper metadata records only. Every row is inserted as `unverified`; no question text or answer keys are included.
- [x] Fixed the page-state list to include Match History.
- [ ] Confirm the GitHub Actions run succeeds before merge.
- [ ] Browser-test the feature branch, including mobile layout, search, filters, pagination, and PDF links.
- [ ] Apply the schema migration and metadata seed to Supabase only after reviewing and approving both SQL files.


## Release status — 5 December 2026

- [x] Feature PR #1 merged into `main` (release commit: `60b5314bebe3d614004c6d5c2907af620f1b812b`).
- [x] GitHub Actions catalogue and UI checks passed on the release commit.
- [x] GitHub Pages build and deployment completed successfully for the release commit.
- [x] The published site includes the PYQ Papers catalogue interface and the 173-record CSV.
- [ ] Supabase schema migration and metadata seed are prepared but have **not** been applied to the live project.
- [ ] The original PDF URLs and answer keys remain individually unverified; no question text is loaded into battles.

The published PYQ page currently acts as a searchable paper directory that opens original PDFs. It is not yet a verified in-app question bank or a source of battle questions.
