# edmundo.com C# to Node parity review

**Review date:** 2026-12-01  
**Source:** [edmundocom2](https://github.com/edmund-landgraf/edmundocom2)  
**Target:** [edmundocom_node](https://github.com/edmund-landgraf/edmundocom_node)  
**Target revision reviewed:** `65f28375f82c5b7e48c57c841f026f6ad2b82d8e` plus the subsequent CSS commit `e8aeab5`

## Result

The migration is **not yet confirmed at 80–90% functional parity**. Route and public-copy coverage is high, but admin, media, import, and delivery workflows are incomplete. By route presence alone, all nine public routes and five admin routes are represented. By source behavior, several high-value routes remain placeholders or only partly work. A reasonable code-review estimate is **about 55–65% overall feature parity**, not a measured runtime score.

This was a **static source comparison**. I could not clone either repository or run `npm install`, a build, browser navigation, or end-to-end checks: GitHub clone access failed in the environment. The source and target app were not available as live URLs to this review. This report does not claim live execution or visual verification.

## Page-by-page walk-through

| Source page / behavior | Target route | Code review result |
|---|---|---|
| Home | `/` | Present. Text/sections restored to source copy: hero, three feature cards, and personal/business split. |
| About | `/About` | Present and source copy recreated. |
| Portfolio | `/Portfolio` | Present and source copy recreated. `/Projects` is also an alias. |
| Activities | `/Activities` | Present and source copy recreated. |
| Trips | `/Trips` | Present and source copy recreated. |
| Blog listing | `/Blog` | Present, but listing copy is not an exact port. Database-backed public post listing exists. |
| Blog post | `/Blog/:slug` | Present, but Markdown rendering is incomplete in the React view: paragraphs, headings, and simple lists are handled; source Markdown behavior is broader. |
| Photos & Videos | `/PhotosVideos` | Present, but the original seven shared media files are absent from the target repo. The route will show an empty state unless media rows/files are added. |
| Links | `/Links` | Present with the source's four default links; database link results can replace defaults. |
| Contact | `/Contact` | Form and Zod validation exist. SMTP sending is present behind configuration, but delivery is not tested. Captcha/session behavior is not equivalent to the original's randomized session-bound challenge. |
| Admin sign-in | `/Admin/Login` | UI and API endpoint exist. Authentication uses a shared token/cookie scaffold and needs security hardening and verification. |
| Admin home | `/Admin` | Navigation cards for Blog, Photos, and Facebook Import are present. Route itself is not protected by the SPA and should be guarded. |
| Blog admin list | `/Admin/Blog` | UI/API scaffold exists. Draft status is displayed incorrectly as Published; verify authorization from browser/client use. |
| Blog create/edit | `/Admin/Blog/New`, `/Admin/Blog/Edit/:slug` | Create endpoint exists, but the edit route does not load an existing post and submits through a form incompatible with the JSON API. Drafts cannot currently be reliably edited. |
| Photos admin | `/Admin/Photos` | UI and list/remove endpoints exist. Google OAuth, Picker session creation, selection polling, download, import, and source metadata handling are not implemented; API returns 501 for these actions. |
| Facebook import | `/Admin/FacebookImport` | Screen is a stub. Source post/comment schemas, classifier/parser, pagination results, captured member table, and persistent member records are not ported. |

## Menu and routing checks

The target menu now contains all source public menu items: **Home, About, Projects, Activities, Trips, Blog, Media, Links, Contact**. The source-compatible paths `/Portfolio` and `/PhotosVideos` are mapped, and corresponding `/Projects` and `/Media` aliases are present. The admin routes are linked from the admin home screen.

Routes were checked in the committed React Router configuration. Browser clicks, direct URL refreshes, responsiveness, and server fallback behavior were not executed.

## Improvements and incomplete conversions

### P0 — Required to claim functional parity

1. **Complete Google Photos Picker integration.** Port the source OAuth state/callback, token exchange, session creation, Picker URI/autoclose behavior, session polling, paginated media retrieval, local media downloads, import/upsert, and session deletion. Store tokens/session state safely and add the callback route.
2. **Port the Facebook importer.** Bring over the source JSON files and port its Zod schemas, prompt classifiers, comment/member extraction, permanent-info and beliefs merge rules, paginated processing, and admin results/member table.
3. **Finish admin blog editing.** Load existing post fields by slug; submit create/update in a way the Express handler accepts; support draft status; display published/draft accurately; support delete if matching source behavior requires it.
4. **Protect all admin pages.** The source has an AdminOnly policy. Enforce authorization for page requests as well as API requests, and use a signed, expiring, secure session rather than a directly compared static cookie token.
5. **Restore the seven bundled public media assets.** Copy the files from `wwwroot/media/shared`, restore the matching metadata from `Content/Photos/shared-media.json`, and preserve image/video filenames and order.

### P1 — Close behavioral gaps

6. **Match source contact behavior.** Port its random math question bound to session state, honeypot success behavior, validation limits, and configured provider selection (Microsoft Graph or SMTP). Confirm the current form sends captcha fields that the API actually expects.
7. **Make blog output faithful and safe.** Port source Markdown rendering/metadata behavior, preserve tags and dates, and render HTML safely with an explicit sanitization policy.
8. **Persist Facebook member data in PostgreSQL or deliberately retain JSON compatibility.** Document how existing JSON data is imported and protect personal information in admin responses.
9. **Restore source branding details.** Verify the exact CSS, favicon, metadata, footer, responsive breakpoints, and empty/error states. Current CSS changes approximate source palette/layout; they do not replace the full source stylesheet.
10. **Preserve source configuration semantics.** Port blog settings (content path/recent count), email provider selection, Google OAuth client JSON configuration, and production/development behavior into environment/config files.

### P2 — Operational readiness

11. Add Prisma migrations, seed idempotency checks, and deployment startup guidance for PostgreSQL.
12. Add rate limiting and CSRF protection for login/contact/admin form endpoints; use secure cookies with production-aware settings.
13. Add structured logging, error handling, and user-facing loading/error states for API failures.
14. Add route-level tests and integration tests for public pages, admin auth, drafts, contact delivery, media import, and Facebook import.
15. Run the app against a configured PostgreSQL database, walk every public and admin route in a browser, and record screenshots/results. Test integrations with service credentials and test accounts.

## Recommended acceptance checklist

- [ ] `npm ci`, Prisma generate/migrate/seed, typecheck, and production build pass.
- [ ] Every route in the page table loads directly and via the menu.
- [ ] Public blog shows both original posts with source-equivalent content and formatting.
- [ ] Admin login guards all admin screens and APIs; unauthenticated requests are denied.
- [ ] Create, edit, draft, publish, and remove blog posts work.
- [ ] Google Photos connection and Picker import publish local media and allow removal.
- [ ] Facebook import processes source data and displays the same captured member details as C#.
- [ ] All seven original shared media items render and link correctly.
- [ ] Contact validation, randomized captcha, honeypot, and configured email delivery work.
- [ ] Desktop and mobile pages match the original styling and navigation closely.

**Parity claim:** Do not state “80–90% complete” until the P0 list and runtime acceptance checks pass.