# StudyMind AI server

A single-file Cloudflare Worker (free plan). Tests: `node --test` in this folder.

## Set it up (dashboard only, about 10 minutes)

1. No AI key is needed: the Worker uses Cloudflare Workers AI (daily free allowance).
2. In <https://dash.cloudflare.com>: **Workers & Pages → Create → Worker** (Hello World),
   name it `studymind-ai`, and deploy.
3. **Edit code**, delete everything, paste `worker.js`, **Deploy**.
4. Under **Bindings**, add a **Workers AI** binding named `AI`.
   Then in **Settings → Variables and Secrets**, add this as a **Secret**:
   - `ACCESS_CODE`: a long random password you invent (20+ characters).
5. Put your `https://….workers.dev` address in `aiServerUrlProvider`
   (`lib/features/chat/presentation/chat_providers.dart`). The app has no field for an
   access code, so to use it from the app, turn on open access or Firebase sign-in below.

Never commit the access code or put it in the app's build.

## Open to everyone

Add a variable `OPEN_ACCESS` with the value `true` to accept requests without a code.
Anyone with the address can then use your AI allowance. Delete the variable to close
it again. Do not do this on a paid Cloudflare plan: there would be no spending limit.

## With Firebase sign-in

Add `FIREBASE_PROJECT_ID`. Signed-in users are then accepted without an access code.
Remove `ACCESS_CODE` once you no longer need it. Note that this lets anyone who can
register in your Firebase project use your AI quota.

## Optional

Without the `AI` binding the Worker uses Gemini, with a `GEMINI_API_KEY` secret.
`CHAT_MODEL` and `EMBED_MODEL` override the models. After changing the embedding
model or provider, delete and re-add documents.
