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

## Questions about a document (built)

1. Text is extracted page by page and split into passages that never cross a page.
2. Passages are embedded through the Worker in `server/`; the index stays on the device.
3. "pages 20-35" and "chapter 3" (from the PDF outline) select pages directly; other
   questions use cosine similarity. A single-page visual question also sends its image.
4. The app keeps only page references to passages it really sent, and shows a quote only if
   it appears word for word in one. A reference shows what the model used, not proof that
   the sentence is right.

Limits: scanned pages have no text (only single-page image questions work), extraction runs
once per document and can be slow for large books, and the free tier has rate limits.

## Cost and keys

| Service | Cost for development | Key or setup | Limit to watch |
|---|---|---|---|
| Firebase Auth, Firestore | Free on Spark | Project config (not secret) | Daily read/write quotas |
| Cloudflare Workers AI (default) | Free daily allowance | `AI` binding on the Worker | Daily limit |
| Gemini API (alternative) | Free tier, not offered to every project | AI Studio key | Rate limits; inputs may be used by Google |
| Cloudflare Workers | Free plan | Cloudflare account | 100,000 requests/day, 10 ms CPU each |
| Speech-to-text, text-to-speech | Free (device) | Microphone permission | Voice quality varies by phone |
| Cloud Storage | Needs Blaze | Billing account | Not used yet |

Figures were checked on 28 December 2026. Recheck before relying on them.
