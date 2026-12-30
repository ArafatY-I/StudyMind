# Architecture

## Layers

`presentation` (widgets, Riverpod providers) → `domain` (models and interfaces) ← `data`
(Firebase and other implementations). Screens never call a vendor SDK directly; `main.dart`
chooses the implementations.

## Library (built)

`LibraryService` coordinates three interfaces: `MetadataStore` (device or Firestore),
`DocumentFileStore` (app-private storage) and `PdfInspector` (page count and thumbnail).
`/document/:id/read?page=N` opens a given page, ready for citations. Android keeps PDFs
as files; the web build keeps them in IndexedDB through `hive_ce`.

## Planned pipeline (Phase 3 onwards, not built yet)

1. PDF stays on the device behind a `DocumentFileStore` interface.
2. Text is extracted page by page off the UI thread, then chunked with page numbers kept.
3. A Cloudflare Worker verifies the Firebase ID token and calls Gemini for embeddings and
   answers. The provider key is a Worker secret. Changing provider means changing the Worker.
4. Embeddings are stored on the device; search is cosine similarity over one document.
5. The model receives numbered chunks and cites chunk IDs. The app maps IDs to pages and
   drops unknown IDs. Quotes are shown only if they appear verbatim in the cited chunk.
6. Answers separate "from your document" and "additional explanation".

Scanned, image-only pages have no text to extract. Diagram questions will need the page
image sent to the model.

## Cost and keys

| Service | Cost for development | Key or setup | Limit to watch |
|---|---|---|---|
| Firebase Auth, Firestore | Free on Spark | Project config (not secret) | Daily read/write quotas |
| Gemini API | Free tier | AI Studio key, from a project with no billing | Rate limits; inputs may be used by Google |
| Cloudflare Workers | Free plan | Cloudflare account | 100,000 requests/day, 10 ms CPU each |
| Speech-to-text, text-to-speech | Free (device) | Microphone permission | Voice quality varies by phone |
| Cloud Storage | Needs Blaze | Billing account | Not used yet |

Figures were checked on 28 December 2026. Recheck before relying on them.
