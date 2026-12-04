# JEE PYQ API for Study Arena

This small FastAPI service reads the `v007` database cache released by `HostServer001/jee_mains_pyqs_data_base`. It downloads the 24 MB question cache on first startup and keeps it under `/tmp` for the lifetime of the Cloud Run instance. The separate 138 MB embeddings cache is not needed for practice.

## Run locally

```bash
cd pyq-api
pip install -r requirements.txt
uvicorn main:app --reload --port 8080
```

Endpoints: `GET /health`, `GET /filters`, `GET /questions`, and `POST /questions/{id}/check`. Answer keys are not returned by the question-list endpoint; they are checked server-side.

## Deploy to Cloud Run

```bash
gcloud run deploy study-arena-pyq-api --source . --region asia-south1 --allow-unauthenticated --memory 1Gi --cpu 1 --timeout 300
```

Copy the deployed service URL into `PYQ_API_BASE` in `pyq-practice.html`. The service loads the dataset on startup, so allow the initial instance several minutes to initialize. The upstream project says its database is reverse-engineered from a subscription site; confirm that the underlying question data may be reused publicly before enabling public access.
