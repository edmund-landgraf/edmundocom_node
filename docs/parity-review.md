# C# to TypeScript migration parity and verification

**Source:** [edmundocom2](https://github.com/edmund-landgraf/edmundocom2)  
**Target:** [edmundocom_node](https://github.com/edmund-landgraf/edmundocom_node)  
**Status:** broad implementation pass checked in; runtime parity is not yet verified.

## Page-by-page route map

| Original page | New page / route | Implementation status |
|---|---|---|
| Home | `/` | React page with the original home copy and section structure. |
| About | `/About` | React page with source copy. |
| Portfolio | `/Portfolio` | React page with source copy; `/Projects` alias retained. |
| Activities | `/Activities` | React page with source copy. |
| Trips | `/Trips` | React page with source copy. |
| Blog listing | `/Blog` | Prisma-backed listing of published posts. |
| Blog post | `/Blog/:slug` | Prisma-backed post view; Markdown HTML is sanitized server-side. |
| Photos & Videos | `/PhotosVideos` | Ordered public media gallery; source media metadata seeds into PostgreSQL. |
| Links | `/Links` | Source links plus database records. |
| Contact | `/Contact` | Server-issued random captcha, honeypot, Zod validation, SMTP/Graph delivery. |
| Admin login | `/Admin/Login` | Username plus scrypt password hash; signed expiring HttpOnly cookie. |
| Admin home | `/Admin` | Guarded page linking to blog, photo, and Facebook tools; includes sign out. |
| Admin blog list | `/Admin/Blog` | Guarded list, including draft/published status. |
| Blog create | `/Admin/Blog/New` | Guarded editor saves a new post. |
| Blog edit | `/Admin/Blog/Edit/:slug` or `/Admin/Blog/Edit?slug=...` | Loads existing post; supports edits and draft/publish state. |
| Admin Facebook import | `/Admin/FacebookImport` | Guarded import/process page with batch results and member summaries. |
| Admin photo manager | `/Admin/Photos` | Guarded Google Photos connection, picker, import, media list and remove. |
| Admin logout | `/Admin/Logout` | Clears the session cookie and returns to login. |
| Photos OAuth callback page | `/Admin/Photos/OAuthCallback` | React return page; configured Google redirect uses the secure server callback endpoint. |
| Error | `/Error` | Safe production error page with no exception details. |
| Not found | React Router catch-all | Friendly not-found page. |

The shared Razor layout is represented by the React layout and source-compatible navigation: **Home, About, Projects, Activities, Trips, Blog, Media, Links, Contact**.

## Features implemented in this pass

- Protected admin APIs and pages with signed, expiring HMAC cookies. Passwords are checked using scrypt hashes; login attempts are throttled and state-changing admin requests require a matching Origin header. Security headers include a production HSTS policy and a restrictive Content Security Policy.
- Blog post list/read/create/edit/draft/publish endpoints and an editor that loads existing post data. Rendered Markdown is sanitized.
- Server-held one-use contact challenges with expiry and attempt limits, honeypot handling, validation, and SMTP or Microsoft Graph delivery configuration.
- Facebook export Zod validation, bundled source posts, POST-only paginated processing, key location/skill/interest/belief extraction, and PostgreSQL member storage.
- Google OAuth and Photos Picker sessions, state validation, paginated selection retrieval, local file downloads, publish records, removal, and Picker session cleanup.
- PostgreSQL schema plus initial migration, idempotent seed for the source blog/links/media, and explicit build/start scripts.
- Original CSS and favicon copied. Six original media images are included locally. The seventh image blob could not be read by the GitHub file connector, so its seeded record falls back to the original public raw GitHub URL.

## Still needs configuration or verification

1. Set database, admin hash/session secret, Google OAuth, and email provider variables from `.env.example`. The docs include setup commands; no credentials are committed.
2. Run Prisma generate/migrate/seed and verify the seed against a clean PostgreSQL database.
3. Install dependencies, run typecheck/build, and start the app. I could not run these commands in this workspace because repository clone access failed.
4. Test all routes by direct URL and menu navigation at desktop and mobile sizes.
5. Test admin login lockout, cross-origin rejection, session expiry, blog draft/edit/publish, and sign-out.
6. Test captcha replay/attempt handling and actual SMTP or Graph delivery.
7. Test Google OAuth and import both a photo and a video. Picker tokens/session state are currently held in process memory and require reconnect after restart; use persistent encrypted storage for multi-instance production.
8. Compare Facebook importer outputs against the C# importer over the full source export. The TypeScript port covers core classification/extraction rules but needs fixture-by-fixture equivalence review.
9. Verify source media order/titles/descriptions. One image currently loads from the original public source repository until its blob can be copied locally.
10. Add automated route/API tests, contact rate limits, and operational logging.

## Verification statement

This is a **repository-level implementation review**, not a live acceptance run. The implementation commit was read back from GitHub. No percentage parity claim is made until a configured build and browser/service walkthrough pass.
