# JEE PYQ API for Study Arena

FastAPI service for the interactive question-practice page. It loads the v007 question cache from the upstream release; the separate embeddings cache is not required.

## Data integrity

The default v007 question cache is pinned to SHA-256:

`7f6ac2edccbaf9d7c23bfc8c214e0cc658ebbb8f25a78280e250bf7ceb5b4a9a`

The API verifies this digest before unpickling the downloaded file and refuses to start if it does not match. If you intentionally use a different database URL, set both `PYQ_DATABASE_URL` and its matching `PYQ_DATABASE_SHA256`. Only use a database file from a source you trust.

## Run locally

```bash
cd pyq-api
python -m venv .venv
# Windows PowerShell:
.venv\\Scripts\\Activate.ps1
# macOS/Linux:
# source .venv/bin/activate
pip install -r requirements.txt
uvicorn main:app --reload --port 8080
```

Check `http://localhost:8080/health`. Expected response includes `"status":"ok"` and a non-zero question count. Then open the Study Arena practice page and connect it to `http://localhost:8080`.

Endpoints:
- `GET /health`
- `GET /filters`
- `GET /questions`
- `POST /questions/{id}/check`

Correct answers are not included in the public question-list response; answer checking happens on the API.

## Deploy to Google Cloud Run

1. Install Google Cloud CLI and sign in:

```bash
gcloud auth login
gcloud config set project YOUR_GOOGLE_CLOUD_PROJECT_ID
gcloud services enable run.googleapis.com cloudbuild.googleapis.com artifactregistry.googleapis.com
```

2. From the repository root, deploy the API directory:

```bash
gcloud run deploy study-arena-pyq-api --source ./pyq-api --region asia-south1 --project YOUR_GOOGLE_CLOUD_PROJECT_ID --allow-unauthenticated --memory 1Gi --cpu 1 --timeout 300 --max-instances 3
```

3. Copy the HTTPS service URL printed by the command. Verify it:

```bash
curl https://YOUR-CLOUD-RUN-URL/health
curl https://YOUR-CLOUD-RUN-URL/filters
```

4. Open `pyq-practice.html` on the deployed GitHub Pages site, paste the Cloud Run URL into the API URL field, and select **Connect**.

The first instance downloads and verifies the 24 MB question cache, then loads it into memory. Allow for a longer cold start. Monitor Cloud Run logs if startup fails.

## Before public launch

- Test that `/health` reports a non-zero question count.
- Test at least one single-correct, multiple-correct, and numerical question against the source answer key.
- Check that diagrams/images and mathematical notation render correctly in the browser.
- Review Cloud Run logs, memory usage, startup time and costs after the first test.
- The upstream project describes the dataset as reverse-engineered from a subscription site. Public display should remain within the rights/permission you have confirmed for this data.
