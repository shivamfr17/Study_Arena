# JEE Arena — Online Multiplayer

This project upgrades the supplied JEE Arena HTML prototype while keeping its existing interface, question bank, match screen, and match-history/question-review experience.

## Features

- Email/password accounts using Supabase Auth
- Public random 1v1 matchmaking (atomic database pairing; no simulated opponent)
- Private rooms with shareable room codes
- Supabase Realtime broadcasts for live opponent progress, score updates, and match events
- Realtime match chat
- WebRTC peer-to-peer camera/microphone with Supabase Broadcast signalling
- Cloud match history with full question, selected answer, correct answer, and explanation data
- Existing question-review and “Practise this question” flow retained
- Published PYQ Papers catalogue with search, exam/year filters, pagination, and original PDF links (AIEEE 2002–2012; JEE Main 2013–2025)
- Row Level Security (RLS) policies for profiles, matches, answers, chat, history, and private realtime topics

## Project files

```text
Study_Arena/
├── index.html                 # JEE Arena UI + online client + PYQ catalogue
├── data/
│   └── pyq_papers_2002_2025.csv  # 173 original paper links and metadata
├── scripts/
│   ├── check_pyq_catalogue.py # Catalogue integrity checks
│   ├── check_pyq_ui.py        # PYQ page/navigation/JS checks
│   └── validate_pyq_links.py  # Optional HTTP link checks
├── supabase-config.js         # Supabase URL + public publishable key
├── supabase/
│   ├── schema.sql             # Existing app tables/RLS/matchmaking
│   ├── migrations/
│   │   └── 20261205_create_pyq_library.sql
│   └── seed/
│       └── pyq_papers_2002_2025.sql
└── README.md
```

## 1. Create a Supabase project

1. Open https://supabase.com/dashboard and create a new project.
2. Wait until the database is ready.
3. Open **SQL Editor → New query**.
4. Open `supabase/schema.sql`, copy the entire file, paste it into SQL Editor, and click **Run**.
5. Open **Project Settings → API** (or **API Keys**, depending on the dashboard layout).
6. Copy the **Project URL** and the **anon / publishable public key**.

Do **not** use the `service_role` or secret key in the browser. The anon/publishable key is designed for client apps; RLS policies protect the data.

## 2. Configure the app

Open `supabase-config.js` and replace the two placeholder values:

```js
window.ARENA_CONFIG = {
  url: 'https://YOUR_PROJECT_REF.supabase.co',
  anonKey: 'YOUR_SUPABASE_ANON_PUBLIC_KEY'
};
```

Optional: add a TURN server if you want video to connect more reliably across mobile networks, college Wi-Fi, and restrictive NATs:

```js
turn: {
  urls: 'turn:YOUR_TURN_HOST:3478',
  username: 'TURN_USERNAME',
  credential: 'TURN_CREDENTIAL'
}
```

The included public STUN server is enough for some peer-to-peer connections, but it cannot relay media when a network blocks direct connectivity. A TURN service is strongly recommended for production video calling. Keep TURN credentials restricted/short-lived where possible; do not use a permanent administrator credential.

## 3. Configure Supabase Authentication

In Supabase:

1. Open **Authentication → Providers → Email** and make sure Email is enabled.
2. Open **Authentication → URL Configuration**.
3. Set the Site URL to your deployed app URL, for example `https://YOUR-USERNAME.github.io/YOUR-REPOSITORY/`.
4. Add that same URL to the allowed Redirect URLs. Also add `http://localhost:5500/**` for local development if you use that port.
5. Email confirmation can remain enabled. If it is enabled, a new user must confirm their email before signing in. For a quick private test, you may turn confirmation off in the Email provider settings, then turn it back on before public launch.

## 4. Run locally

Do not open `index.html` directly with `file://`; browser authentication and camera permissions need a web origin.

### Option A — VS Code Live Server

1. Open the project folder in VS Code.
2. Install the **Live Server** extension.
3. Right-click `index.html` → **Open with Live Server**.
4. Use the local URL, normally `http://127.0.0.1:5500`.

### Option B — Python

From the project folder:

```bash
python -m http.server 5500
```

Open `http://localhost:5500`.

Camera/microphone access generally requires HTTPS or localhost. Allow both permissions in the browser.

## 5. Publish publicly with GitHub Pages

1. Create a GitHub repository, for example `jee-arena`.
2. Upload `index.html`, `supabase-config.js`, `README.md`, and the `supabase` folder.
3. Open the repository **Settings → Pages**.
4. Under Build and deployment, select **Deploy from a branch**.
5. Select your branch (usually `main`) and folder `/ (root)`, then Save.
6. Wait for GitHub Pages to publish the site.
7. Copy the published URL into Supabase **Authentication → URL Configuration** as the Site URL and an allowed Redirect URL.

The Supabase SQL file is setup material; it does not need to be publicly served, but keeping it in the repository makes the project reproducible.

## 6. Test real matchmaking

You need two different authenticated users:

1. Open the public app in a normal browser and create/sign in to Account A.
2. Open the same URL in an incognito window or a second browser/device and create/sign in to Account B.
3. Click **Quick Match** in both sessions within a short time.
4. Both sessions should receive the same match and enter the battle.
5. Answer questions in both sessions. The opponent progress indicator and score should update live.
6. Send chat messages from both sessions.
7. Finish both matches. Open **Match History** to see each account's saved match and question-by-question review.
8. For private rooms, one player creates a room and shares the displayed code; the second player enters that code and joins.

A player is only matched with another real player who is currently in the queue. There are no fake bots or hard-coded opponents. If nobody else is queued, the app keeps waiting until someone joins or you cancel.

## 7. Video calling notes

- Camera/microphone calls are peer-to-peer WebRTC. Supabase Realtime is used only for signalling.
- Video requires HTTPS (GitHub Pages provides it) and explicit camera/microphone permission.
- The STUN server may work on many networks. A TURN relay is needed for reliable connectivity on restrictive networks.
- If the browser reports a camera error, check site permissions and ensure another app is not already using the camera.
- Video is optional; the quiz, matchmaking, chat, scoring, and history do not depend on camera access.

## Important deployment notes

- The HTML and browser JavaScript are public. Never put a Supabase service-role/secret key in `supabase-config.js`.
- Keep RLS enabled. The SQL file enables it and creates policies; do not disable RLS to “fix” a permissions error.
- The included question bank is still the question set already present in the supplied HTML. Add more questions to the `questions` array in `index.html` if you want longer matches.
- Match history is saved to Supabase after the player submits/finishes a match. Guest/offline practice is not synced to the cloud.
- Match progress is realtime, but each player answers at their own pace. The app shows the opponent's answer count and score rather than forcing both players onto the same question at the same instant.
- Browser-to-browser WebRTC can fail without TURN even when the rest of the multiplayer game works. For a public production launch, configure a managed TURN provider and test on mobile data and campus Wi-Fi.


## 8. PYQ paper catalogue

The published app includes a **PYQ Papers** entry in desktop and mobile navigation. It displays a searchable catalogue of 173 original PDF links:

- 15 AIEEE paper records (2002–2012)
- 158 JEE Main paper records (2013–2025)

Use the search box to find a paper by title, year, session, date, or shift. Use the exam/year filters to narrow the list. Open PDF takes you to the original Google Drive source.

### Important content and verification limits

- This is currently a paper-link directory, not an extracted in-app question bank.
- All 173 source records are marked unverified. The PDFs, question metadata, and answer keys have not been individually checked.
- No question text, diagrams, or answers from these PDFs are reproduced in the app.
- Public PDF links do not automatically grant permission to republish their contents.
- These unverified papers are not loaded into 1v1 battles. The existing battle still uses the question set already in the app.
- The supplied catalogue does not include 2026 papers.

### Catalogue checks

Run these commands from the repository root:

```bash
python scripts/check_pyq_catalogue.py
python scripts/check_pyq_ui.py
python scripts/validate_pyq_links.py
```

The first two validate the CSV structure, page controls, navigation, and inline JavaScript syntax. The link validator requires network access and checks only HTTP response status; it does not verify PDF contents or answer accuracy.

### Supabase PYQ database files

The PYQ database schema and metadata seed are prepared separately:

1. Review `supabase/migrations/20261205_create_pyq_library.sql`.
2. Apply that migration in the intended Supabase project.
3. Review and run `supabase/seed/pyq_papers_2002_2025.sql`.

The seed inserts metadata and source URLs only. All 173 records are inserted as `unverified`, so they remain hidden under the approved-only read policies. No question text or correct answers are included. **These SQL files have been committed to GitHub but have not been applied to the live Supabase project.**

Do not mark papers approved until their source PDFs, answer keys, and reuse permissions have been checked. Keep correct answers out of browser-readable tables; use a trusted server/Edge Function for question delivery and answer validation before adding PYQs to competitive matches.

## Troubleshooting

| Problem | What to check |
|---|---|
| “Configure Supabase first” | `supabase-config.js` contains the correct project URL and anon/public key; filename and path are exactly correct. |
| Sign-up succeeds but sign-in does not | Confirm the email if email confirmation is enabled; check Supabase Auth logs. |
| “relation does not exist” | Run the complete `supabase/schema.sql` in the correct Supabase project. |
| Permission/RLS error | Do not disable RLS. Re-run the schema and inspect the policy/function error in Supabase Logs. |
| Queue waits indefinitely | Open the app in a second browser/device with a different account and click Quick Match there too. |
| Chat does not update | Confirm `match_messages` is included in `supabase_realtime` publication; re-run the SQL setup. |
| Camera/video not connecting | Use HTTPS/localhost, allow camera and mic, and configure a TURN relay if the network blocks direct peer connections. |

## Current implementation boundary

This is a working static-client + Supabase architecture. It uses database-side atomic matchmaking and RLS, but the question set and answer key are still shipped to the browser as in the original HTML. For a high-stakes competitive exam platform, move question delivery and answer validation into a trusted server/Edge Function so a technically skilled player cannot inspect the answer key in browser source.
