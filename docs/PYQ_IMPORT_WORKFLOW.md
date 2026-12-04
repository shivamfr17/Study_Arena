# PYQ library import workflow

This branch adds a structured database foundation for a PYQ library without changing the existing battle engine.

## Primary source index

https://gist.github.com/Alimammiya/d4279f7660aa6eca1fc873d81a4fdeaf

Treat this as a paper-link directory. Verify each PDF, its year/session/shift metadata, answer key, and reuse permissions before importing question text or diagrams. Do not assume every linked paper has been checked.

## Import stages

1. Register each paper in `pyq_papers` with the original PDF URL and verified exam metadata.
2. Check that the PDF opens and identify the corresponding answer key.
3. Confirm reuse rights before copying question text or diagrams. Linking to the original PDF is safer when redistribution permission is unclear.
4. Extract question text, options and diagram references into `pyq_questions`.
5. Verify every answer and explanation against a reliable key; only then mark the paper and questions approved.
6. Keep correct answers in `pyq_answer_keys`. Do not ship keys in browser JavaScript or expose this table through public RLS.
7. Implement trusted server-side question selection and answer validation before using questions in competitive matches.

## Historical exam naming

Do not label all early papers as JEE Main. Where the source identifies 2002–2012 papers as AIEEE, preserve that exam name. Distinguish IIT-JEE/JEE Advanced records by their source metadata.

## Important limits

- No question text or diagrams have been imported by this initial foundation.
- The SQL migration is committed to GitHub only; it has not been applied to the live Supabase project.
- The Gist and its linked PDFs still need individual verification.
- Copyright and reuse permissions must be checked before republishing paper contents.
