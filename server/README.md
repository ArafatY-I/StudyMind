# StudyMind AI server

A single-file Cloudflare Worker (free plan). Tests: `node --test` in this folder.

## Set it up (dashboard only, about 10 minutes)

1. Get a Gemini API key at <https://aistudio.google.com> in a project **without billing**.
2. In <https://dash.cloudflare.com>: **Workers & Pages → Create → Worker** (Hello World),
   name it `studymind-ai`, and deploy.
3. **Edit code**, delete everything, paste `worker.js`, **Deploy**.
4. In the Worker's **Settings → Variables and Secrets**, add these as **Secret**:
   - `GEMINI_API_KEY`: your key.
   - `ACCESS_CODE`: a long random password you invent (20+ characters).
5. In StudyMind: **Profile → AI server**. Enter the `https://….workers.dev` address and
   the access code, then **Save and test**.

Never commit either secret or put it in the app's build.

## Later, with Firebase

Add `FIREBASE_PROJECT_ID`. Signed-in users are then accepted without an access code.
Remove `ACCESS_CODE` once you no longer need it. Note that this lets anyone who can
register in your Firebase project use your AI quota.

## Optional

`CHAT_MODEL` (default `gemini-3.8-flash`) and `EMBED_MODEL` (default
`gemini-embedding-001`). After changing the embedding model, delete and re-add documents.
