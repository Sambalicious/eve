# EPIC-0003 architecture: Eve landing page (r1)

r1 (2026-10-21): revised from `architecture.md` (r0) for `prd.r2.md`, which resolves r0's `BLOCKER[product-manager]`. Changes from r0:

- `VITE_OPERATOR_EMAIL`, `parseOperatorEmail` and the `mailto:` line are removed.
- New public request-access backend: section 7.
- New lazy request-access dialog: section 8.
- Two slices: A for the backend, B for the frontend.
- DevOps gains `TRUST_PROXY` and `ACCESS_REQUEST_SECRET`, and must keep `PUBLIC_ORIGIN` equal to the browser origin.

All other r0 decisions stand unchanged: prerendering, the session hint, motion, fonts, meta and static serving.

Inputs:

- `prd.r2.md`, including the Candidate answers and the 13:01 orchestrator ruling.
- `design-spec.r2.md` and `copy-deck.r1.md`. The copy deck is authoritative for strings.
- `gherkin/`: 11 files, including `request-access.feature`.
- DESIGN.md, ADR 0004 and ADR 0007.
- The code at `49d8a53` (the same commit as `origin/main`). Paths in sections 1 to 6 and 8 are under `apps/web/`. Paths in section 7 are under `apps/api/` unless marked otherwise.

Measured baseline (production `vite build` at this commit, gzip):

- Entry chunk `index-*.js`: 171.8 KB (r0). The rebuild for r1 measured 172.4 KB at gzip -9.
- Shared `button-*.js`: 48.8 KB.
- CSS: 28.6 KB.
- The `@base-ui/react/dialog` primitive, `shared/ui/dialog.tsx`, `sheet.tsx` and `field.tsx` are already in the entry chunk, through `sidebar.tsx` and the app shell skeleton. The dialog primitive alone is 28.2 KB gzipped, and the landing page and its dialog pay nothing extra for it.

### Core technical problem

There are two hard problems. Everything else is plumbing.

1. **Fast first paint without a flash for signed-in Candidates.** The headline has to paint fast for a signed-out phone on Slow 4G, while a signed-in Candidate at the same URL must never see it. The session cookie is `httpOnly`, so the browser learns the answer only from `GET /v1/session`. The r0 answer stands: a build-time prerender plus a `localStorage` hint (sections 1 to 5).
2. **The only unauthenticated write in the API, inside a single-Candidate system built on "every route needs a session".** The request-access endpoint must accept a stranger's email from any browser without the CSRF token, while staying safe:
   - no other route can use the same exemption;
   - forged requests from another site are refused;
   - one IP and the whole internet are each capped;
   - bots are dropped without being told so;
   - the Operator gets exactly one email per visitor per 24 hours;
   - nothing ever reveals the Operator's address.

   Every guarantee has to hold under concurrency, and it has to cost nothing when the mailer is down. Section 7 holds the design.

### Architecture decision

**Frontend (r0, unchanged).** The landing page is one more code-split route in the existing Vite SPA. A second `vite build --ssr` pass and a short Node script prerender `/` and `/about` to static HTML. This adds no runtime dependency and no server process. r1 adds a request-access dialog: the shell is in the landing chunk and the form is a lazy chunk.

**Backend (new).** The endpoint is a new NestJS module, `access-request`, inside the existing `api` process. It is not a new service. Delivery goes through the existing slice 6 `notification_outbox` and the worker's sender. Rate limits, coalescing and the global cap are decided inside one Postgres transaction, serialized by one advisory lock. That is the same pattern the spend ledger uses with its month row lock (ADR 0004: "every concurrency rule is a provable Postgres transaction").

Ruled out:

- A separate form service or serverless function. It would be a second deploy unit, and the outbox write could not share the request's transaction.
- A third-party form or captcha. The PRD forbids third-party requests, and AC 7.8 forbids them on the page.
- In-memory or Redis rate limiting (justified in 7.5).
- Sending mail from the api process. ADR AC 7.6 keeps the Gmail password in the worker only.

### System context diagram

```
 Visitor / Candidate browser                         Scraper, crawler (no JS)
   | GET /, /about, /assets/*, /robots.txt             | GET /
   | GET  /v1/public/access-requests/proof   (new)     |
   | POST /v1/public/access-requests  (new, JSON)      |
   v                                                   v
 +-----------------------------------------------------------------------+
 | Caddy (DevOps): TLS, static files per r0 table, /v1/* -> api,          |
 |   sets X-Forwarded-For from the socket address, adds no CORS headers  |
 +-----------------------------------------------------------------------+
   | static                                  | /v1/*
   v                                         v
 dist/ (prerendered /, /about;      +---------------- apps/api: api process ----------------+
  app.html fallback)                 | AuthGuard (global): session + CSRF, except            |
                                     |   @Public() safe methods, and @PublicWrite() POSTs    |
                                     |   that pass exact Origin + JSON + size checks         |
                                     | AccessRequestModule (new): proof, validate, limits,   |
                                     |   honeypot, fill time, coalesce, store + outbox       |
                                     | NotificationController: status + access-request counts|
                                     +----------------------------+--------------------------+
                                                                  | one transaction
                                                                  v
                                     +----------------------- Postgres 17 -------------------+
                                     | access_request, access_request_drop (new)              |
                                     | notification_outbox (+ kinds access_request,           |
                                     |   access_request_cap), notification_sender_state,      |
                                     |   control_state, spend_entry                           |
                                     +----------------------------+--------------------------+
                                                                  | claim (skip locked)
                                     +---------------- apps/api: worker process -------------+
                                     | NotificationSender: renders access_request with       |
                                     |   Reply-To = visitor, sends to NOTIFY_TO               |
                                     | AccessRequestJobs (new): IP hashes 24 h, rows 90 days  |
                                     +----------------------------+--------------------------+
                                                                  | SMTP (Gmail, worker env only)
                                                                  v
                                                          Operator inbox (NOTIFY_TO)
```

Build-time env: `VITE_PUBLIC_ORIGIN` only. Runtime api env adds `TRUST_PROXY` and `ACCESS_REQUEST_SECRET`. `NOTIFY_TO` stays in the worker environment only, so the api process and the browser never hold it.

### Key design decisions

| Decision | Choice | Rationale | Reversibility |
|---|---|---|---|
| Rendering | SPA route plus build-time prerender of `/` and `/about` (r0) | LCP, no-JS content, scraper meta, no server | Easy |
| Deployment unit | Same `apps/web` static build. The endpoint lives in the existing `api` process and the jobs in the existing `worker` | No new service or image | Easy |
| Data store | Postgres only. New tables `access_request` and `access_request_drop`, plus two new outbox kinds. The browser keeps one `localStorage` key, `eve-session-hint` (r0) | ADR 0004 single store. The 50th-slot and same-email races need transactions | Easy (the schema is additive) |
| Communication | Sync `POST` that stores the request and writes the outbox row in one transaction. Email goes out async from the worker sender | AC 11.15: the response never waits on SMTP | Easy |
| Authentication | Unchanged cookie session for every route except one. `POST /v1/public/access-requests` uses the new `@PublicWrite()` decorator: exact `Origin`, `application/json` only, no cookie read, no CORS | AC 11.13, 11.14. The exemption is a closed class of one route, enforced by a test | Hard (a public write is a public promise) |
| Fill-time proof | Stateless HMAC token from `GET /v1/public/access-requests/proof`, fetched when the dialog opens. It must be at least 3 s and at most 24 h old | AC 11.11. Static HTML can't carry a signed render time, and client-sent elapsed time can be forged | Easy |
| Rate limiting | DB-backed counts under one advisory lock: per IP 3 per hour and 10 per day, globally 50 per UTC day | Survives restarts, makes the cap race-free, needs no new store | Easy |
| Client IP | Fastify `trustProxy` set to `TRUST_PROXY` hops (production: 1, Caddy). The value is hashed with HMAC-SHA256 under a server key. IPv6 is cut to its /64 prefix first | AC 11.8, 11.20. A visitor can't spoof the IP, and no raw IP is stored | Easy |
| Caching | `/assets/*` immutable; HTML `no-cache` (r0); both public endpoints `no-store` | Standard | Easy |
| Canonical origin | Build-time `VITE_PUBLIC_ORIGIN`; when unset, the canonical-dependent tags are omitted (r0). The api `PUBLIC_ORIGIN` must equal it | The Origin check compares against `PUBLIC_ORIGIN` | Easy |
| Operator address | Only in `NOTIFY_TO`, worker environment only. Never in `VITE_*`, the api process or any response | AC 11.22. The api can't leak a value it doesn't hold | Easy |
| Dialog code | Shell in the landing chunk. The form is a lazy chunk, loaded on hover, focus or press, with a 15 KB budget | AC 7.6 | Easy |
| Overlay header | New shared `shared/ui/overlay-header.tsx`, built to the design-spec r2 S2 header blueprint | Frontend rule: every overlay uses the shared header primitive. None exists yet (8.2) | Easy |
| Motion | WAAPI player, no library (r0) | About 2.5 KB | Easy |
| Static path mapping | `/` and `/about` go to the prerendered files; everything else goes to `app.html` (r0) | Index `/`, `noindex` app routes | Hard once crawled |

#### 1. Route placement and the signed-in redirect

Unchanged from r0. Summary:

- **Routes.** In `src/app/router/routes.tsx`, add `landing` to `pages`, and add public `/` and `/about` routes beside `SIGN_IN_PAGE_PATH`. Delete the `RequireSession` child that redirects `/` to `dashboard`. `*` stays inside the guard.
- **Skeletons.** `route-skeleton.tsx` returns `null` for `/` and `/about`. `RouteFallback` uses `bg-background` for them. Update `route-skeleton.test.tsx`.
- **Landing page.** `src/pages/landing/ui/landing-page.tsx` uses `useQuery(sessionQueryOptions())` and the pure decision table in `src/pages/landing/model/landing-route.ts`. The rows are the r0 rows: redirect on success; hold for at most 2000 ms with the hint; show on any error.
- **Session hint.** `src/entities/session/lib/session-hint.ts`: `fetchSession` writes it on success and clears it on 401. `sendToSignIn` and `leaveDashboard` clear it. The boot script adds `session-pending` when the hint is set, and the prerendered head carries `html.session-pending [data-landing-root]{visibility:hidden}`.
- **Hydration.** `src/app/main.tsx` waits for `router.state.initialized` when `#root[data-prerendered]` matches the path, then renders and sets `window.__eveReady`.
- **Sign-in link.** On `/sign-in`, the wordmark links to `/` (AC 10.6). The `/privacy` half waits for EPIC-0002 S14.

The accepted gap stands: a Candidate with a valid cookie and no hint sees the landing page once per browser.

#### FSD file map

Changed from r0 in bold.

| Layer | Path | Contents |
|---|---|---|
| app | `src/app/router/routes.tsx`, `src/app/main.tsx`, `src/app/create-app.tsx` | as r0 |
| app | `src/app/prerender.tsx` | SSR entry `renderLanding(path)`, signed-out props |
| app | `src/app/vite-env.d.ts` | **`ImportMetaEnv { readonly VITE_PUBLIC_ORIGIN?: string }`. `VITE_OPERATOR_EMAIL` is gone** |
| app | `src/app/styles/index.css` | motion tokens, fallback `@font-face`, armed-frame and reveal rules, print rule |
| pages | `src/pages/landing/index.ts` | exports `LandingPage`, `LandingContent` |
| pages | `src/pages/landing/ui/landing-page.tsx` | session-aware route component |
| pages | `src/pages/landing/ui/landing-content.tsx` | pure tree, **props `{ path, signedIn }`** |
| pages | `src/pages/landing/ui/{hero,hero-frame,steps-section,stops-section,limits-section,access-section,landing-footer,footer-wordmark}.tsx` | sections. **`access-section` renders `RequestAccessButton` and `RequestAccessDialog`** |
| pages | **`src/pages/landing/ui/request-access-dialog.tsx`** | **Dialog shell: `Dialog`, `DialogContent showCloseButton={false}`, `OverlayHeader`, chunk skeleton, chunk-failed panel. Mounts the lazy form** |
| pages | **`src/pages/landing/model/request-access-loader.ts`** | **Memoized `import("@/features/request-access")`. A failure clears the memo so Retry re-imports** |
| pages | `src/pages/landing/model/copy.ts` | `landingCopy` keyed like `copy-deck.r1.md` (`landing.*`; **the shell's `landing.request.title`, `close_label`, `error_load`, `retry`**) |
| pages | `src/pages/landing/model/{landing-route,hero-scenes,meta}.ts` | **`operator-email.ts` deleted** |
| pages | `src/pages/landing/model/{use-hero-player,use-section-reveal}.ts` | hooks |
| features | **`src/features/request-access/index.ts`** | **The lazy chunk's only entry. Exports `RequestAccessForm`** |
| features | **`src/features/request-access/ui/request-access-form.tsx`** | **Form, success state, honeypot, alert panel, live region** |
| features | **`src/features/request-access/model/{use-request-access.ts,copy.ts,form-state.ts}`** | **`useMutation` wrapper, `landing.request.*` strings, pure reducer mapping responses to states** |
| features | **`src/features/request-access/api/access-request-repository.ts`** | **`fetchProof()` and `sendAccessRequest()` through `publicRequest`** |
| entities | `src/entities/session/lib/session-hint.ts` | hint helpers |
| entities | **`src/entities/notification/ui/access-request-alert.tsx`**, **`model/notification.ts`** | **Home alert from `accessRequests` in the existing status query** |
| components | `src/components/public-header/{index.ts,ui/public-header.tsx}` | sticky header, `cta: "sign-in" \| "dashboard"` |
| shared | **`src/shared/ui/overlay-header.tsx`** | **Title plus close control on one row, bottom divider (8.2)** |
| shared | **`src/shared/api/http-client.ts`** | **Adds `publicRequest()`: no cookie, no CSRF header, 15 s timeout. `ApiError` gains `fields`** |
| shared | `src/shared/lib/motion/{tokens,timeline,player,use-media-query,index}.ts` | motion engine |
| pages | **`src/pages/privacy/ui/*`** | **One paragraph on access requests (AC 11.21). Copy pending, see Blockers** |
| build | `index.html`, `public/robots.txt`, `public/og-image.png`, `scripts/prerender.mjs`, `scripts/check-bundle-budget.mjs`, **`scripts/check-public-output.mjs`**, `scripts/og-image.html`, `vite.config.ts`, `package.json` | |

ADR 0003 calls FSD widgets `components`. Landing code must not import `@/components/app-shell` or `@/components/page-skeletons`.

#### 2. Operator contact

Removed in r1. There is no `VITE_OPERATOR_EMAIL`, no `parseOperatorEmail` and no `mailto:` anywhere. Visitors reach the Operator only through the request-access endpoint (section 7), and the Operator's address exists only in the worker's `NOTIFY_TO`. Section 7.13 describes the build test that proves the address never reaches the browser.

#### 3. Bundle, fonts, LCP, layout shift

Code splitting:

- The landing route is its own lazy chunk. Dashboard and other pages import nothing new. The entry chunk gains only `session-hint.ts` and the main.tsx handoff (under 0.5 KB).
- Landing chunk estimate (r1): about 15.5 KB gzipped against the 50 KB budget.
  - Sections: 6 to 8 KB.
  - Motion: 2.5 KB.
  - 14 Lucide icons: about 4 KB.
  - The dialog shell, `OverlayHeader`, skeleton, loader and Request access button: about 1.5 KB.

  `Button`, `ButtonLink`, the `@base-ui` dialog primitive and `shared/ui/dialog.tsx` are already in the entry or the preloaded shared chunk (measured: `dialog-content` and `sheet-content` are in `index-*.js`). The shell therefore adds no primitive code.
- Request-access form chunk (`src/features/request-access`): about 5 to 7 KB gzipped against its own 15 KB budget (AC 7.6).
  - Form, success state and reducer: about 3 KB.
  - `landing.request.*` copy: about 1 KB.
  - Repository and validation: about 1 KB, reusing the zod schemas that the entry already ships through `@eve/contracts`.
  - `Field`, `Input` and `Textarea`: in the entry chunk, so no extra cost.

  The chunk is never requested before LCP (section 8.1), so it counts toward neither the 50 KB nor the 400 KB budget.
- First load of `/`: about 380 KB against the 400 KB cap, about 20 KB of headroom.
  - HTML: about 8 KB.
  - Entry: 172 KB.
  - Shared: 49 KB.
  - CSS: 29 KB.
  - Landing chunk: 15.5 KB.
  - Two fonts: 106 KB.
- `scripts/check-bundle-budget.mjs` (`pnpm --filter @eve/web check:budget`), with `build.manifest: true`. It reads `dist/.vite/manifest.json` and fails when any of these holds:
  - **The landing chunk is too big.** It gzips the `src/pages/landing/index.ts` chunk plus its imports outside the entry's static closure. The limit is 50 KB.
  - **The form chunk is too big.** It does the same for `src/features/request-access/index.ts`, excluding modules in the entry or landing closure. The limit is 15 KB.
  - **The form chunk is eager.** The landing chunk must reach the form chunk only through `dynamicImports`, and it must never appear in `imports`.
  - **The app bundle grew.** The entry may grow at most 1 KB over 171,835 bytes, and the `dashboard` chunk may move at most 0.2 KB.
- AC 7.5 holds today: no production code calls `preloadPages()`. Keep it that way. QA checks it on the network log.

Fonts:

- The prerendered head preloads `bricolage-grotesque-latin-opsz-normal-*.woff2` (the h1 face) and `geist-latin-wght-normal-*.woff2`, `as="font" type="font/woff2" crossorigin`. `scripts/prerender.mjs` resolves the hashed names in `dist/assets/` and fails unless each pattern matches exactly one file.
- Fontsource already declares `font-display: swap`.
- Add "Geist Fallback" and "Bricolage Fallback" `@font-face` rules (`local("Arial")` with `size-adjust`, `ascent-override`, `descent-override`, `line-gap-override`) second in `--font-geist` and `--font-bricolage`. Generate values with `@capsizecss/core` and `@capsizecss/metrics` (MIT, dev-only), or `@capsizecss/unpack` on the woff2 if a face is missing. A unit test recomputes and compares them. App-wide; it only changes the pre-swap frame.

LCP and CLS:

- LCP element: the hero `h1` (or the subhead at 360px if larger). Static prerendered text at full opacity, never in a reveal, never gated on `motion-ok`.
- The boot script sets the theme class before paint, so dark users get no light flash.
- The hero frame holds its final box from first paint (design spec 2.5, 4.2) and animates only `opacity` and `transform`.
- The SSR-to-client swap renders identical DOM (parity test below).

Boot script, inline at the top of `<head>` in `index.html` so dev, `app.html` and the prerendered files all carry it (under 600 bytes):

- `html.dark` when `localStorage` `eve-theme` (or legacy `job-assistant-theme`) is `dark`, or is `system` or unset and `prefers-color-scheme: dark` matches.
- `html.motion-ok` when `prefers-reduced-motion: no-preference` matches and `IntersectionObserver` and `Element.prototype.animate` exist.
- `html.session-pending` on `/` or `/about` when `eve-session-hint` is `"1"`.
- After 3000 ms without `window.__eveReady`: remove `motion-ok` and `session-pending`, so a failed or very slow bundle leaves a finished, readable page.

A unit test checks the script's key strings against the `ThemeProvider` props in `src/app/app.tsx` and `SESSION_HINT_KEY`.

#### 4. Motion implementation

`src/shared/lib/motion/` (no React in `timeline.ts` or `player.ts`):

- `tokens.ts`: `EASE_STANDARD = "cubic-bezier(0.25, 1, 0.5, 1)"`, `EASE_EMPHASIZED = "cubic-bezier(0.23, 1, 0.32, 1)"`, durations, distances, staggers. Mirrors the CSS tokens.
- `timeline.ts`, pure. `Step = { target, start, duration, easing, from, to, stagger?, origin? }`. `resolveTimeline(steps, counts)` expands groups into per-element `{ index, delay, duration, keyframes, easing, fill: "backwards" }`. `totalDuration()`. `validateTimeline()` lists violations: a keyframe key other than `opacity` or `transform`, a duration outside 150 to 400 ms, a stagger outside 30 to 80 ms, a scale below 0.9, an easing outside the two tokens, a total over 5000 ms.
- `player.ts`: `createPlayer({ root, resolve, animate = (el, kf, o) => el.animate(kf, o), raf = requestAnimationFrame })`:
  - `play()` creates every animation and sets `data-motion="playing"`.
  - `replay()` is ignored while `rewinding`. Otherwise it bumps the run id, fades `.hf-body` from its current opacity to 0 over 150 ms, then in one synchronous block cancels `root.getAnimations({ subtree: true })`, cancels the fade and calls `play()`.
  - `pause(reason)` and `resume(reason)` keep a `Set` of `hover | blur | hidden | offscreen`. Non-empty pauses every animation; empty plays them.
  - `finish()` finishes all and sets `end`. Used when reduced motion turns on mid-run and on crossing 768px.
  - `destroy()` cancels all and drops listeners. Callbacks from an older run id return early, so runs never stack.
- `use-media-query.ts`: `useSyncExternalStore` over `matchMedia`, server snapshot `false`.

`src/pages/landing/model/use-hero-player.ts`:

- Starts when `html.motion-ok` is set, `document.visibilityState === "visible"`, two nested `requestAnimationFrame`s have run, `document.fonts.ready` resolved or 300 ms passed, and the design spec 4.4 IO rule holds (`intersectionRatio >= 0.5` or visible height at least half the viewport).
- Pause reasons: pointer enter and leave under `(hover: hover) and (pointer: fine)`, window blur and focus, `visibilitychange`, IO `isIntersecting` (AC 3.6).
- `prefers-reduced-motion: reduce` turning on: `player.finish()`, remove `motion-ok`, hide Replay (AC 5.5).
- Replay renders with the `hidden` attribute unless motion is allowed.

Scroll reveals (`use-section-reveal.ts`): one IntersectionObserver, `unobserve` after the first reveal. **Deviation from design spec section 5:** the hidden start state applies only under `html.motion-ok.motion-ready [data-reveal]:not([data-revealed])`, and `LandingPage` adds `motion-ready` after mount. Gherkin "slow JavaScript" requires no section at opacity 0 while the bundle loads, and sections 3 to 6 sit below the fold at every width, so a post-mount start state is never seen. The first IO callback marks in-view sections revealed with transitions off for one frame (AC 4.5). Hash loads and "How access works" clicks mark the target and every section above it first. The hero frame's armed state still uses `motion-ok` from the boot script, so there is no end-state flash (design spec 4.2), and the 3000 ms fail-safe clears it if the bundle never arrives.

Test seams:

- `timeline.ts` is pure.
- `player.ts` takes an injected `animate`. Tests pass a fake that records calls and returns fake `Animation`s with a resolvable `finished` and spied `pause`, `play`, `cancel`, `finish`. jsdom has no `Element.animate`.
- `vi.useFakeTimers()` drives the 150 ms rewind, 300 ms font cap and 2000 ms hold cap. `src/shared/testing/setup.ts` already restores real timers after each test.
- End state is the default in jsdom: no boot classes, so the frame shows its end state and reveals are off. That equals the reduced-motion and no-JS states. Motion tests add `motion-ok` to `document.documentElement` and stub `IntersectionObserver` and `matchMedia` per test.

#### 5. Meta, SEO, indexing

- Source `index.html` keeps the app defaults (`<title>Eve</title>`, `robots noindex, nofollow`) and gains the boot script.
- Build script in `package.json`: `tsc -b && vite build && vite build --ssr src/app/prerender.tsx --outDir node_modules/.tmp/prerender && node scripts/prerender.mjs`.
- `scripts/prerender.mjs`:
  1. Copy built `dist/index.html` to `dist/app.html` unchanged. It is the fallback for every non-public path, so `/sign-in`, `/dashboard` and the rest keep `noindex` (AC 9.3).
  2. For `/` and `/about`: replace `<title>`, drop the robots meta, insert the tags from `model/meta.ts` (description, `og:title`, `og:description`, `og:type website`, `og:image:alt`, `twitter:card summary_large_image`, `twitter:title`, `twitter:description`, `twitter:image:alt`), the two font preloads and the `session-pending` style, and put the body inside `<div id="root" data-prerendered="/">` (or `"/about"`). Keep `lang="en"`, theme-color and `favicon.svg`.
  3. When `VITE_PUBLIC_ORIGIN` is a valid `https://` origin with no path, add `<link rel="canonical">`, `og:url`, `og:image`, `twitter:image` on that origin. `/about` gets canonical `${origin}/`. Unset omits the four tags; they never point at a placeholder.
  4. Write `dist/index.html` and `dist/about/index.html`. The prerendered content uses signed-out props. It includes the closed "Request access" button and no dialog markup.
- Placeholder domain: tests and QA builds set `VITE_PUBLIC_ORIGIN=https://eve.example` (`.example` is reserved by RFC 2606). Production sets the real origin. DevOps's release check fails with "domain not set: og:url, canonical, og:image and robots.txt" when it is unset.
- `public/robots.txt` has three lines: `User-agent: *`, `Disallow: /v1/` and `Allow: /`. It names no domain and no sitemap, so it can ship now. Per-route `noindex` comes from `app.html`. `/v1/` covers the request-access paths (AC 9.3 r2) and every other API path, and it allows `/` and `/privacy`.
- `public/og-image.png`, 1200 by 630: the Frontend Engineer builds `scripts/og-image.html` from C-LAND-META-IMG, screenshots it once with Playwright MCP and commits the PNG (target under 60 KB).
- No SSR, no runtime meta library. The landing page does not call `useDocumentTitle`.
- Fictional numbers in the frame: no technical objection; `truthfulness.feature` already checks they sit inside the "Example" element. Accepting them is the product call in design spec open question 3.

#### Static serving contract (DevOps)

`apps/api` has no static-file handler today, although ADR 0004 names it as the static server. Production serving belongs to DevOps. Required behaviour, which a `configurePreviewServer` plugin in `vite.config.ts` reproduces for QA:

| Request | Serve | Cache-Control |
|---|---|---|
| `/` | `dist/index.html` | `no-cache` |
| `/about` | `dist/about/index.html` | `no-cache` |
| existing file in `dist/` | that file | `/assets/*` `public, max-age=31536000, immutable`; else `no-cache` |
| anything else | `dist/app.html` | `no-cache` |

gzip or zstd is required for the 400 KB budget.

#### 6. Test strategy

Unit (Vitest):

- `shared/lib/motion/timeline.test.ts`: expansion and staggers; `validateTimeline` rejects `width`, `box-shadow`, `scale(0.5)`, 420 ms, a 90 ms stagger, `ease-in`.
- `pages/landing/model/hero-scenes.test.ts`: wide total 3260 ms; narrow last rule badge at 820 ms; no violations; every `data-a` in the table exists in the frame markup.
- `shared/lib/motion/player.test.ts` (fake `animate`): replay during rewind ignored; old animations cancelled before new ones, so no element ever holds two; pause reasons behave as a set; `finish()` sets `end`; stale callbacks do nothing.
- `shared/lib/motion/tokens.test.ts`: reads `src/app/styles/index.css` and compares easing and duration tokens with `tokens.ts`.
- `pages/landing/model/landing-route.test.ts`: every row of the decision table.
- `entities/session/lib/session-hint.test.ts`: set, clear, and storage that throws.
- `app/prerender.test.tsx`:
  - `/` holds the h1, title and description, and no `mailto:`.
  - The canonical link appears only with an origin, and `/about` has canonical `/`.
  - Parity: the SSR body equals the client `LandingContent` `innerHTML` for the same props.
- Font fallback metrics, boot-script keys, and no `mailto:` anywhere in `src/`.
- Request-access unit tests (r1):
  - `features/request-access/model/form-state.test.ts` covers every row of the design-spec r2 feedback matrix. Each response maps to one state. Field codes map to slots, and the first invalid field gets focus. A 429 code picks the panel. Any other 4xx shows `error_rejected`, and a network error or 5xx shows `error_network`.
  - `note-length.test.ts` and `email.test.ts` run the shared contract helpers (7.3) on the Gherkin outlines: code points, line breaks, NBSP, ZWSP and BOM trimming.
  - `shared/ui/overlay-header.test.tsx`: the title and close control share one row, there is a divider, and the close button has an accessible name.

RTL integration (`src/app/__tests__/landing-*.test.tsx`, `renderApp` plus MSW like `session-flow.test.tsx`):

- `/` with session 401, 500, or malformed: landing shown, path stays `/`, never visits `/sign-in`, no error text.
- `/` with session 200, with and without the hint: path becomes `/dashboard` by replace; with the hint the h1 never enters the DOM.
- `/` with the hint and a hanging session: hold, then landing at 2000 ms (fake timers).
- `/about` signed in: three "Open dashboard" links to `/dashboard`, no redirect. Signed out: three "Sign in" links to `/sign-in`.
- Structure checks:
  - landmarks, one h1, heading order and labelled regions;
  - every visible string equals its `landingCopy` key, table-driven from the copy deck;
  - only allowed hrefs;
  - no form or text input while the dialog is closed.
- Default jsdom and reduced motion: the frame shows its end state, Replay is hidden, and nothing sits at opacity 0.
- Request-access dialog tests (`landing-request-access.test.tsx`, MSW handlers for `proof` and `access-requests`) follow the `request-access.feature` client scenarios:
  - opening on press, hover or focus loads the chunk, and the chunk is not loaded before that;
  - the skeleton, chunk failure and retry;
  - focus order and return focus;
  - every response state;
  - the in-flight double press;
  - closing while the request is in flight;
  - the honeypot is never focusable;
  - reopening shows a fresh form.
- Existing `session-flow` cases stay green. `route-skeleton.test.tsx` is updated. `home-notifications.test.tsx` gains the access-request alert cases.

QA runs against a production build: `VITE_PUBLIC_ORIGIN=https://eve.example pnpm --filter @eve/web build`, served by `vite preview` with the plugin or by DevOps's compressed server, in front of the api. Section 7.14 lists the backend and end-to-end request-access checks.

- Playwright MCP at 320, 360, 768 and 1280, light and dark, reduced motion on and off via `browser_emulate_media`. Inject axe-core from QA tooling and require zero serious or critical violations. Assert same-origin requests only and no dashboard chunk before LCP.
- `curl` `/`, `/about`, `/dashboard`, `/robots.txt` for meta, canonical and `noindex`.
- JavaScript disabled, and the landing chunk blocked by request routing: content readable, the 3000 ms fail-safe leaves the frame finished.
- Signed-in redirect: with a valid session and the hint, record the `/` load and confirm the headline appears in no frame.
- Lighthouse: `npx lighthouse <url> --form-factor=mobile --throttling-method=simulate --only-categories=performance` (default Slow 4G, 4x CPU), 5 runs, median LCP under 2500 ms, CLS under 0.05, byte weight under 400 KB. Without compression on the server, take transfer size from `check:budget` and say so.
- Chrome trace at 4x CPU over the hero sequence and a scroll to the footer: no dropped frames from page work, no task over 50 ms after LCP.
- `pnpm --filter @eve/web check:budget` and `check:public-output` pass.

#### 7. Request-access backend (new in r1)

Paths in this section are under `apps/api/` unless marked otherwise. Every behaviour cites PRD r2 area 11 or `request-access.feature`.

##### 7.1 Where it lives

New module `src/access-request/`, imported by `AppModule` beside `NotificationModule`:

| File | Responsibility |
|---|---|
| `access-request.module.ts` | Wires the controller, service, repository and `AccessRequestKeys` |
| `access-request.controller.ts` | `GET proof` with `@Public()`. `POST` with `@PublicWrite()`. Both send `cache-control: no-store` |
| `access-request.service.ts` | Order of checks (7.4). Returns `accepted`, `silent`, `invalid`, `rate_limited_ip` or `rate_limited_global` |
| `access-request.repository.ts` | One transaction: advisory lock, counts, drop or insert, coalesce, outbox row |
| `access-request-keys.ts` | Derives the two HMAC subkeys from `ACCESS_REQUEST_SECRET` and holds them in a closure (like `AnthropicConfig`) |
| `fill-proof.ts` | Pure `issueProof(now, key)` and `verifyProof(token, now, key)` |
| `client-ip.ts` | Pure: normalizes `request.ip` (IPv4 as is; IPv6 cut to its /64 prefix; IPv4-mapped IPv6 converted to IPv4), then `ipHash = HMAC-SHA256(ipKey, normalized)` as hex |
| `rate-limit.ts` | Pure: counts plus timestamps in, decision plus `retryAfterSeconds` out |
| `public-write-gate.ts` | Fastify `onRequest` hook (7.2) |
| `src/worker/access-request-jobs.ts` | Retention jobs (7.12), registered in `WorkerModule` |

The rendering and sending changes stay in `src/notification/` (7.9). The module adds no new process, image or port.

##### 7.2 CSRF exemption for exactly one route

Today `AuthGuard` (`src/auth/auth.guard.ts`) is the global `APP_GUARD`. It needs a session on every route without `@Public()`, plus a matching `x-csrf-token` on every non-safe method. `@Public()` skips both checks for every method. It is used today only on three GET routes: `google/start`, `google/callback` and `health`.

The design is two locks. Both must pass, and both are scoped to one method and one path:

1. **Transport gate, before body parsing.** `registerPublicWriteGate(fastify, config)` runs in `configureHttpApp`. It adds an `onRequest` hook that acts only when `request.method === "POST"` and `request.routeOptions.url === ACCESS_REQUEST_PATH`. Fastify routes before `onRequest`, so this compares the route pattern, never the raw URL or query. Checks run in order, and each refusal uses the standard error envelope:
   1. **Origin.** The `Origin` header must be a single string exactly equal to `config.publicOrigin`, which `env.ts` has already normalized with `new URL(value).origin`. A missing value, `"null"`, a different scheme, port or host, or a suffix trick all get `403 origin_forbidden` (AC 11.14).
   2. **Content type.** The media type must be `application/json` (case-insensitive, optional `; charset=utf-8`). A missing header or anything else gets `415 unsupported_media_type` (AC 11.13). The hook runs before Fastify's body parsers, so this check is what refuses `text/plain` (Fastify parses it by default), multipart (registered for the resume upload) and form-urlencoded alike.
   3. **Size.** `Content-Length` must be present and at most `ACCESS_REQUEST_BODY_MAX_BYTES` (4096). Otherwise the answer is `400 access_request_invalid` with `fields: ["body.too_large"]` (AC 11.7). Fastify already refuses a body whose length differs from `Content-Length`.
   4. On success it sets `request.publicWriteChecked = true`.

   The handler never runs on any refusal, so nothing is stored or counted (board question 2). Origin and content-type refusals don't count toward the per-IP limit, because they never reach the limiter.
2. **Session skip, in the guard.** New `@PublicWrite()` decorator with metadata `auth:isPublicWrite`. When a handler carries it, `AuthGuard` returns `true` only if `request.publicWriteChecked === true`, and it never reads the cookie. If the hook didn't run, the guard throws `origin_forbidden`, so a later path rename fails closed. The guard also stops honouring `@Public()` on non-safe methods: a `@Public()` POST falls through to the session and CSRF checks.
3. **CORS.** No CORS: never register `@fastify/cors`. A cross-origin `fetch` with `application/json` triggers a preflight. There is no `OPTIONS` route, so the preflight gets 404 with no `access-control-*` headers and the browser blocks the request (AC 11.13 and the "cross-site page" scenario). Neither endpoint ever sends an `access-control-*` header.
4. **Proof that it is one route.** `test/public-routes.int-spec.ts` lists every controller handler through Nest's `DiscoveryService`. It asserts:
   - every `@Public()` handler is GET;
   - exactly one handler carries `@PublicWrite()`: `AccessRequestController.create`, `POST /v1/public/access-requests`;
   - a session POST without the token still gets `csrf_invalid` (the "Other state-changing routes" scenario).

Why the Origin check is enough without a token: the endpoint reads no cookie and acts as nobody, so there is no ambient authority to forge. The Origin check and the preflight stop browser abuse from other sites. Scripts can forge `Origin`, so the limits, honeypot and fill-time proof (7.4 to 7.6) are what bound scripted abuse.

##### 7.3 Contract (`packages/contracts`, v1.12.0)

New file `packages/contracts/src/access-request.ts`, exported from `index.ts`. The version goes from v1.11.0 to v1.12.0 in the contract comments and in the `epics/active/EPIC-0001-job-application-assistant/api-contract.md` header and changelog. `test/api-contract-doc.spec.ts` fails until that doc's error table lists the new codes. Every change is additive.

```ts
export const ACCESS_REQUEST_PATH = "/v1/public/access-requests"
export const ACCESS_REQUEST_PROOF_PATH = "/v1/public/access-requests/proof"
export const ACCESS_REQUEST_EMAIL_MAX = 254          // code points, after trimming
export const ACCESS_REQUEST_NOTE_MAX = 500           // code points, after trimming and control stripping
export const ACCESS_REQUEST_BODY_MAX_BYTES = 4096
export const ACCESS_REQUEST_MIN_FILL_MS = 3000
export const ACCESS_REQUEST_HONEYPOT_FIELD = "kiwi"  // matches no autofill heuristic (design-spec r2 S2)

// GET ACCESS_REQUEST_PROOF_PATH -> 200
export const accessRequestProofSchema = z.object({ proof: z.string().min(1).max(200) }).strict()

// POST ACCESS_REQUEST_PATH, Content-Type: application/json, at most 4096 bytes
export const accessRequestBodySchema = z.object({
  email: z.unknown(),                 // checked by normalizeAccessRequest for field codes
  note: z.unknown().optional(),       // "" or absent means no note
  proof: z.unknown().optional(),      // absent or invalid: silent drop, never a 400
  kiwi: z.unknown().optional(),       // honeypot; a non-empty string is a silent drop
}).strict()                           // an unknown key gives body.unknown_field

// 202 for every accepted or silent outcome: same status, headers and body
export const accessRequestAcceptedSchema = z.object({ status: z.literal("received") }).strict()

export const accessRequestFieldCodeSchema = z.enum([
  "email.required", "email.format", "email.too_long",
  "note.too_long", "note.format",
  "body.unknown_field", "body.invalid_json", "body.too_large",
])

/** Pure, shared by the dialog and the server so both sides count and trim the same way. */
export function normalizeAccessRequest(body: unknown):
  | { ok: true; email: string; emailKey: string; note: string; proof: string | null; honeypot: boolean }
  | { ok: false; fields: AccessRequestFieldCode[] }
export function countCodePoints(text: string): number   // [...text].length
```

Rules inside `normalizeAccessRequest`:

- **Email trimming (AC 11.5; Designer board item 7).** Strip leading and trailing `[\s\u00A0\u200B-\u200D\u2060\uFEFF]`.
- **Email codes.**
  - Empty, or the key missing: `email.required`.
  - Over 254 code points: `email.too_long`.
  - Otherwise it must match `^[!#-'*+\-./0-9=?A-Z^-~]+@(?:[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?\.)+[A-Za-z]{2,63}$`. That is printable ASCII with no whitespace, `<>"',;:()[]\` or controls, and a dotted domain. Any failure is `email.format`.
  - A non-string value is also `email.format`.
- **Header-injection cases.** CR, LF, U+2028 and an embedded `>` all fail the email regex.
- **`emailKey`** is the trimmed email in lower case. It is the coalesce key (AC 11.19).
- **Note.**
  - Normalize CRLF and CR to LF, and U+2028 and U+2029 to LF.
  - Remove every other C0 or C1 control character and the bidi controls U+202A to U+202E and U+2066 to U+2069. U+202E is the reversed-text spoofing trick, and removing it is consistent with AC 11.6.
  - Trim the result.
  - Over 500 code points: `note.too_long`. A non-string: `note.format`.
  - The dialog counts code points of the trimmed raw text, and the server counts after stripping. The server count is never higher, so anything the dialog allows, the server accepts (Designer board item 6).
- **Honeypot.** `honeypot` is true when `kiwi` is a non-empty string after trimming.

Errors: four new `ApiErrorCode` values, all with `cache-control: no-store`.

| Code | HTTP | Extra | When |
|---|---|---|---|
| `origin_forbidden` | 403 | none | Wrong or missing `Origin` (7.2) |
| `access_request_invalid` | 400 | `fields: AccessRequestFieldCode[]`, in field order (email first) | Validation failed. Values are never echoed (AC 11.7) |
| `rate_limited_ip` | 429 | `Retry-After: <seconds>` | Per-IP limit (AC 11.8) |
| `rate_limited_global` | 429 | `Retry-After: <seconds to 00:00 UTC>` | Global daily cap (AC 11.9) |

`apiErrorResponseSchema` gains `fields: z.array(accessRequestFieldCodeSchema).optional()`, present only with `access_request_invalid`. `reason` stays exclusive to `resume_unreadable`. The `message` texts are fixed in `API_ERROR_MESSAGES` and the dialog never shows them; it uses copy-deck keys.

- `origin_forbidden`: "This request must come from the Eve page."
- `access_request_invalid`: "Check the highlighted fields."
- `rate_limited_ip` and `rate_limited_global`: the two AC 11.8 and 11.9 strings.

A JSON parse failure on `ACCESS_REQUEST_PATH` (`FST_ERR_CTP_INVALID_JSON_BODY`) is mapped by `ApiExceptionFilter` to `access_request_invalid` with `body.invalid_json`. Other routes keep `bad_request`.

`notificationStatusSchema` gains an optional field (7.11):

```ts
accessRequests: z.object({ waiting: z.number().int().min(0), failed: z.number().int().min(0) }).strict().optional()
```

`pendingCount` no longer counts the access-request kinds, so `C-NOTIFY-1` and the new alert never double-count.

Answers to the Designer board items:

1. The 429 machine codes are separate: `rate_limited_ip` and `rate_limited_global`.
2. The field codes are listed above.
3. A silent drop returns the same 202 body.
4. The proof is fetched on open (7.6).
5. The honeypot field is `kiwi`.
6. The dialog counts code points.
7. Both sides trim the same character set.

##### 7.4 Order of checks

`POST /v1/public/access-requests`:

| Step | Check | Outcome on failure | Stored | Counts toward per-IP |
|---|---|---|---|---|
| 1 | Origin, content type, size (7.2 hook) | 403 / 415 / 400 | nothing | no |
| 2 | JSON parses; strict keys; `normalizeAccessRequest` | 400 `access_request_invalid` with `fields` | nothing | no |
| 3 | Concurrency slot (7.5): at most 2 transactions in flight per process | 503 `service_unavailable` | nothing | no |
| 4 | In one transaction under the advisory lock: per-IP limit | 429 `rate_limited_ip` + `Retry-After` | nothing | no (a refusal never extends the window) |
| 5 | Global daily cap | 429 `rate_limited_global` + `Retry-After`; first refusal of the UTC day enqueues the cap alert (7.8) | the alert row once per day | no |
| 6 | Honeypot `kiwi` filled, proof missing, invalid, expired or under 3000 ms | 202 `{ "status": "received" }` | one `access_request_drop` row (hash, reason, time) | **yes** (AC 11.12) |
| 7 | Accept: insert `access_request`, coalesce (7.8), outbox row when a new window starts | 202 `{ "status": "received" }` | request (+ outbox row) | yes |

Why this order:

- **Validation (step 2) comes before the limits.** A 400 reveals nothing about a drop, stores nothing and costs one cheap request. Counting 400s would let one typo spend a real visitor's hourly allowance.
- **The limits (steps 4 and 5) come before the silent checks (step 6).** A honeypot or too-fast request then gets the same 429 a real request would get in the same state, so the response never tells a bot whether it was dropped.
- **Every 202 is identical.** It has the same status, the same headers (`content-type`, `cache-control: no-store`, no `set-cookie`, no `Retry-After`) and the same 21-byte body. `request-access.int-spec.ts` compares the raw responses byte for byte. The handler never reads the mailer state, so "mailer unconfigured" is not a code path at all. It is simply a pending outbox row (7.11).
- **The timing difference is accepted.** A drop writes one row and an accept writes two or three, both under the same lock. The difference is a few milliseconds, well inside network jitter.

##### 7.5 Rate limiting, client IP and concurrency

**Store: Postgres, not memory.** The deployment is one `api` container on one VPS (ADR 0004; `docker-compose.yml` has one `api` service with no replicas). An in-memory map would work for one process today, but Postgres is better on every point:

- **Restarts.** In-memory counters reset on every deploy, crash or OOM restart (SEC-201 restarts the container). The global daily cap must survive that.
- **The counted rows already exist.** The 50-per-day count is accepted `access_request` rows, and AC 11.12 drops need a record anyway. A second store would have to agree with the first.
- **Races.** The 50th-slot race and the same-email race have to be decided against the stored rows. Only one transaction can make "count, then insert" atomic. A memory counter plus a DB insert can disagree after a failed insert.
- **Retention.** The rows that hold the IP hash already need retention (7.12). A separate counter table would need its own.
- **Cost.** Each check is two index-range counts over at most a few hundred rows a day.

**Algorithm (`rate-limit.ts`, pure):**

1. Take the creation times of every `access_request` row and every `access_request_drop` row with the same `ip_hash` in the last 24 hours, sorted ascending. Call them `e[0..n-1]`.
2. The hourly rule fails when 3 or more fall in the last hour. Then `retryAfter = e[h-3] + 1 h - now`, where `h` indexes the hourly subset. The Gherkin case gives 600 s.
3. The daily rule fails when `n >= 10`. Then `retryAfter = e[n-10] + 24 h - now`.
4. When both fail, use the larger value. Round up to whole seconds, with a minimum of 1.

Global: count `access_request` rows with `created_at >= date_trunc('day', now() at time zone 'UTC')`. When the count is 50 or more, refuse with `Retry-After` set to the seconds until the next 00:00 UTC. Rolling windows use `>` against `now - interval`, so 11:00:01 passes when the oldest row is from 10:00.

The limits are deploy settings (PRD tech note): `ACCESS_REQUEST_LIMIT_IP_HOUR=3`, `ACCESS_REQUEST_LIMIT_IP_DAY=10`, `ACCESS_REQUEST_LIMIT_GLOBAL_DAY=50`. Each is a positive integer validated in `env.ts`.

**Serialization.** The transaction starts with `SET LOCAL lock_timeout = '2s'` and then `SELECT pg_advisory_xact_lock(hashtext('eve.access_request'))`, one installation-wide lock. Every count, insert and outbox write happens after it.

- At most 50 accepts a day plus bot traffic gives a few transactions a second at worst, each taking milliseconds.
- **Pool protection.** A process-local semaphore admits at most 2 access-request transactions at once. A third request gets `503` at once, which the dialog shows as `error_network` with Try again. The pg pool has 10 connections (`create-database.ts`), so a flood of public POSTs can hold at most 2 of them. A lock wait over 2 s also returns 503.

**Client IP.**

- `createFastifyAdapter(config)` passes `trustProxy: config.trustProxy`. The new env value `TRUST_PROXY` is an integer number of hops, default 0.
- Production sets 1. Caddy's `reverse_proxy` overwrites any client-sent `X-Forwarded-For` unless `trusted_proxies` is configured, so with one trusted hop `request.ip` is the address Caddy saw. A visitor-added header can't change it (the "forged client-IP header" scenario). The dev Vite proxy (`xfwd: true`) also uses 1.
- `client-ip.ts` normalizes the address:
  - an IPv4-mapped IPv6 address becomes IPv4;
  - IPv6 is cut to its /64 prefix, because one host can rotate through a whole /64.
- Then it computes `ipHash = hex(HMAC-SHA256(ipKey, normalized))`. The key is required because the IPv4 space is small enough to brute-force an unkeyed hash. The raw IP is never stored or logged. Fastify runs with `logger: false`, and the module logs only counts and reasons.
- With `TRUST_PROXY=0` every visitor would share Caddy's address, so the per-IP rule would become a 3-per-hour cap for the whole internet. In that case the module skips the per-IP rule, logs one warning at startup ("TRUST_PROXY is 0: access requests are limited by the global cap only"), and keeps the global cap (PRD tech note). DevOps's release check fails when `TRUST_PROXY` is not 1 in production.

**Keys.** The new api env value `ACCESS_REQUEST_SECRET` is required, at least 32 bytes, and set in compose with `${ACCESS_REQUEST_SECRET:?set in .env}`. `access-request-keys.ts` derives two subkeys with HKDF-SHA256 and the infos `eve/access-request/ip/v1` and `eve/access-request/proof/v1`. Rotating the secret resets the per-IP windows and voids outstanding proofs, and both effects are harmless.

##### 7.6 Fill-time proof and honeypot

Three options:

| Option | How | Verdict |
|---|---|---|
| Signed render timestamp in the HTML | Server stamps the page | Not possible. `/` is a static prerendered file shared by every visitor and cached as one file |
| Client-sent elapsed time | Dialog sends `elapsedMs`, server requires 3000 or more | Rejected. Any script sends `30000`. AC 11.11 rules it out |
| **Server-issued proof** | Dialog fetches a signed issue time when it opens. Server checks the time has passed | **Chosen.** A bot must make two requests at least 3 s apart, and the server keeps no state |

Shape:

- `GET /v1/public/access-requests/proof` returns `{ "proof": "<issuedAtMs>.<sig>" }`.
  - `issuedAtMs` is decimal epoch milliseconds from the server clock.
  - `sig` is base64url `HMAC-SHA256(proofKey, "ar1." + issuedAtMs)`, truncated to 16 bytes.
  - The route is `@Public()` GET with `cache-control: no-store`. It reads no cookie, writes nothing, and is not rate limited, since it costs one HMAC.
- `verifyProof` accepts when all of these hold:
  - the signature matches under a constant-time compare (`timingSafeEqual`);
  - `issuedAtMs <= now`;
  - `now - issuedAtMs >= 3000`;
  - `now - issuedAtMs <= 24 h`.

  It gives exactly 3.0 s a pass (boundary scenario). A missing, malformed, future, expired or early proof is a silent drop at step 6, never a 400.

Trade-offs, accepted:

- **Replay.** The proof isn't bound to the IP or single-use, so a scripted client can fetch one, wait 3 s and reuse it for 24 hours. The per-IP and global limits bound that. Binding to the IP hash would silently drop real phone visitors whose address changes between open and send, and those visitors would see a fake success. Making it single-use needs a store and doesn't stop a script that fetches a fresh proof each time.
- **Fast humans.** Someone who autofills and presses Enter within 3 s is dropped silently, as AC 11.11 accepts.
- **Client clock.** The client clock doesn't matter. Only server times are compared.

Client behaviour (Designer board item 4):

- The form chunk fetches a proof on mount, every time the dialog opens. It never fetches on page load. The form records `openedAt` (when the shell opened) and `proofAt` (when the proof arrived), both from `performance.now()`.
- **Alignment rule.** The proof is issued after the dialog opens, by the chunk load plus about one round trip. A visitor who sends exactly 3.0 s after opening could therefore present a proof just under 3000 ms old. On submit:
  - When `now - openedAt < 3000`, post at once. The request is dropped as AC 11.11 intends, so the "2.9 seconds" scenario holds.
  - Otherwise, when `now - proofAt < 3250`, keep the button in its pending state until `proofAt + 3250`, then post. The 250 ms margin covers server and client clock skew within one session.
  - So a real visitor who waited 3 s is never dropped because of the slow chunk (the "3.0 seconds" boundary). The longest wait is the chunk-plus-proof load time, which is under 1.5 s on the throttled profile.
- If the proof fetch failed, Send shows `error_network`. Try again fetches a new proof and applies the same rule, so it waits about 3.25 s with the button pending.
- A proof older than 23 hours at submit time is refreshed the same way.
- The rule lives in the pure `form-state.ts` helper `proofWaitMs(openedAt, proofAt, now)`, which is unit-tested on these boundaries.

Honeypot:

- Field name `kiwi` (`ACCESS_REQUEST_HONEYPOT_FIELD`), label `landing.request.honeypot_label` ("Leave this field empty"). Neither matches Chrome's or Safari's autofill heuristics, which key on email, name, company, url, website, phone and address (Designer board item 5).
- The body always carries `kiwi: ""` from the dialog. A non-empty value after trimming is a drop with reason `honeypot`.

##### 7.7 Migration `0014-access-request` (renumbered from `0011` on merge after slice 8, from `0012` on merge after EPIC-0004, then from `0013` on merge after EPIC-0005)

The number follows whatever EPIC-0002 has merged (PRD tech note). EPIC-0002 r2 plans its own `0010`, which collides with the `0010-cost-ceiling` already on main. Whoever merges second renumbers, and the migration list test catches a duplicate.

```sql
create table access_request (
  id            uuid primary key,
  email         text not null check (char_length(email) between 3 and 254),
  email_key     text not null check (email_key = lower(email)),        -- coalesce key
  note          text not null default '' check (char_length(note) <= 500),
  created_at    timestamptz not null,
  ip_hash       text check (ip_hash is null or ip_hash ~ '^[0-9a-f]{64}$'),  -- cleared after 24 h
  window_id     uuid not null,                                         -- first request's id in this 24 h window
  status        text not null default 'waiting' check (status in ('waiting', 'sent', 'failed'))
);
create index access_request_created on access_request (created_at);
create index access_request_ip on access_request (ip_hash, created_at) where ip_hash is not null;
create index access_request_window on access_request (email_key, created_at desc);

create table access_request_drop (                                     -- AC 11.12 counter rows, no content
  id         uuid primary key,
  ip_hash    text not null check (ip_hash ~ '^[0-9a-f]{64}$'),
  reason     text not null check (reason in ('honeypot', 'fill_time')),
  created_at timestamptz not null
);
create index access_request_drop_ip on access_request_drop (ip_hash, created_at);

alter table notification_outbox drop constraint notification_outbox_kind_check;
alter table notification_outbox
  add constraint notification_outbox_kind_check check (kind in
    ('confirmed', 'blocked', 'uncertain', 'daily_summary', 'cost_pause', 'access_request', 'access_request_cap')),
  add column access_request_window_id uuid,
  add constraint notification_outbox_access_request_window
    check ((kind = 'access_request') = (access_request_window_id is not null));
create unique index notification_outbox_access_request_once
  on notification_outbox (access_request_window_id) where kind = 'access_request';
create unique index notification_outbox_access_request_cap_once
  on notification_outbox (wat_day) where kind = 'access_request_cap';
```

Notes on the schema:

- **`status` meaning (AC 11.20 "delivery status").** `waiting` means the window's email has not gone out. `sent` and `failed` mirror the window's outbox row when the sender finishes it, and every row in the window takes that value.
- **No foreign key from the outbox to `access_request`.** The window's first row may be deleted by retention before later rows (7.12). The retention job deletes the outbox row explicitly when its last request is gone.
- **`access_request_cap` needs a `wat_day`.** `notification_outbox_summary_day` (0009) requires `wat_day` to be null for every kind but `daily_summary`. The migration therefore replaces that check with `((kind in ('daily_summary', 'access_request_cap')) = (wat_day is not null))`. The cap row stores the UTC day of the cap in `wat_day`. The name is legacy, and the column comment records that.
- **`schema.ts` changes.** `NotificationKind` gains the two kinds. The new `AccessRequestTable` and `AccessRequestDropTable` are added. The outbox gets `access_request_window_id`.
- **Grants.** No grant changes. `migrate-and-grant` already grants DML on every table to the runtime role.
- **Isolation (AC 11.23).** No Candidate code path selects these tables. `test/access-request-isolation.int-spec.ts` scans `src/` for `"access_request"` outside `src/access-request/`, `src/notification/`, `src/worker/access-request-jobs.ts` and `db/`, and fails on any hit. If EPIC-0002 adds `candidate_id` row security, these tables stay installation-scoped with no `candidate_id`.

##### 7.8 Coalescing and the outbox row

Inside the step 7 transaction, still under the advisory lock:

1. Find the latest row with the same `email_key` where `created_at > now - 24 h` and `id = window_id`. That row is the open window's first request.
2. **No open window.** Insert the request with `window_id = id`. Insert one outbox row with:
   - `kind = 'access_request'`;
   - `access_request_window_id = id`;
   - `status = 'pending'`;
   - `next_attempt_at = null`;
   - `payload = null`.

   The outbox carries no PII. The sender reads the window's rows at send time, so a later note joins an email that hasn't gone out yet without any update to the outbox row.
3. **Open window.** Insert the request with that `window_id`. It gets `status = 'sent'` or `'failed'` when the window's outbox row has already finished, and `'waiting'` otherwise. No outbox row is written.

The window opens at the first request and lasts 24 hours from it (AC 11.19). A request 24 hours and 1 second later opens a new window and sends a new email (boundary scenario). Two requests from the same email at the same instant serialize on the advisory lock: the second sees the first's window. The partial unique index guarantees one email per window even if a future change drops the lock.

A failed outbox insert aborts the whole transaction, so nothing is stored and the handler returns 500 (the "outbox row fails" scenario).

Cap alert: at step 5, the first refusal of a UTC day inserts `kind = 'access_request_cap'` with `wat_day = <UTC date>` and `on conflict do nothing`. That gives one alert per day (AC 11.9; Gherkin "one alert email that day").

##### 7.9 Sender, templates and header safety (`src/notification/`)

**Claiming.**

- `claimDue` adds `access_request` and `access_request_cap` to its kind list.
- A new `blockedKinds` filter is applied in the same query:
  - while `control_state.cost_paused` or `global_paused` is true, `access_request` rows are not claimed and stay `pending` (AC 11.25: "their emails wait like other paid work"). This uses the existing `globalPaused()` reader plus `cost_paused`.
  - `access_request_cap` is band-1-like: it is always claimed, so the Operator learns about a flood during a pause.
- Everything else in the sender is unchanged:
  - `BATCH = 1` (SEC-601);
  - the retry schedule of 1, 5, 15 and 60 minutes with 5 attempts (`RETRY_DELAYS_MS`, `MAX_ATTEMPTS`);
  - "never resend sent or failed";
  - `failInterrupted` at startup.

**Rendering.** `render(row)` gains two branches:

- `access_request` calls `repository.accessRequestWindow(windowId)`, which returns `{ email, requests: [{ note, createdAt }] }`, oldest first, all rows of the window. If no rows remain (retention deleted them), it returns `null`, so the row closes as sent with nothing mailed (the existing pattern for deleted Applications). Otherwise it calls `renderAccessRequest(window)`.
- `access_request_cap` calls `renderAccessRequestCap(day)`.

`renderAccessRequest` in `email-content.ts` uses the copy-deck r1 `email.access_request.*` strings exactly:

- Subject: `Eve access request from {email}`.
- Single request: intro, then the `Note` heading, then the note or `No note.`, then `Received {formatWat(createdAt)}`.
- Two or more requests: the `coalesced` line with `count = requests.length`, then the first 5 numbered notes, each with its WAT time, then `coalesced_capped` when the count is over 5. The count is the window's total, so 6 requests show the count 6 and five notes (board question 3).
- Then the `no_email_sent` line and the copy-deck footer, which replaces the dashboard-link `FOOTER`. It has no link of any kind (AC 11.18).

Gherkin requires "plain text", so the email is **text-only**: `RenderedEmail.html` becomes optional. `NodemailerMailer` omits `html` when it is absent. The note is never put into HTML, and mail clients show the text part as typed.

**`RenderedEmail` gains `replyTo?: string`.** `NodemailerMailer.send` passes `replyTo: email.replyTo` when it is present. `to` stays `this.config.to`. Nothing from a request ever reaches `to`, `cc`, `bcc` or `from` (AC 11.17).

Header-injection safety (extends SEC-602's rule that untrusted text is capped and defanged). Only the visitor email reaches any header, in `Subject` and `Reply-To`. The note goes only to the body.

1. **Email: allow-list at the edge.** `normalizeAccessRequest` (7.3) admits only printable ASCII without whitespace, quotes, angle brackets, commas, semicolons, colons or parentheses. CR, LF, U+2028 and every display-name or group syntax fail as `email.format` before storage. The Gherkin injection outlines all hit this.
2. **Email: second check at send time.** `renderAccessRequest` re-validates the stored email with the same contract function. On failure it throws `MailerError("send_refused")`. The row then fails and raises the dashboard alert, and nothing malformed is ever handed to SMTP. This guards against a row written by some future path.
3. **Transport.** Nodemailer encodes `subject` (RFC 2047) and validates `replyTo` as an address. It rejects line breaks in header values. The plain-string `replyTo` from step 1 holds no syntax Nodemailer could read as a second address.
4. **Note: body only.** The note was already stripped of controls (7.3). In the text body it is inserted as is, without `untrusted()` truncation, because the 500-character cap already bounds it. `://` and `www.` are defanged with the existing `untrusted` replacements (max 500), so the Operator's mail client doesn't auto-link a visitor's URL (SEC-602). The Gherkin "literal markup" scenario still holds: `<script>` is untouched in a text/plain part.
5. **Tests.** `email-content.spec.ts` "access request (SEC-602)" covers the Gherkin injection notes and the coalesced and capped bodies. `notification-sender.int-spec.ts`, run against a local SMTP sink, asserts:
   - exactly one recipient, no Cc or Bcc;
   - the subject is unchanged;
   - `Reply-To` is the visitor;
   - the note appears only after the blank line that ends the headers.

**Status writes.**

- `markSent` and `markAttemptFailed` with `last = true` also run `update access_request set status = 'sent' | 'failed' where window_id = ?` for `access_request` rows, in the same statement batch.
- `failInterrupted` does the same for interrupted `access_request` rows.

**Cap alert template** (`renderAccessRequestCap`): subject and body come from the copy deck. That copy is missing, see Blockers.

##### 7.10 Spend, the ceiling and the EPIC-0002 band cap

**Spend (AC 11.25).**

- `sendOne` already calls `ledger.recordEmail()` after every successful send. That records `category: "email"` at `SPEND_EMAIL_USD`, default 0, for every kind, so access-request emails need no new code.
- `record()` returns early when `micros <= 0`, so at USD 0 no row is written. The ceiling arithmetic counts only rows, so a USD 0 email is exactly zero against the USD 50 ceiling.
- If `SPEND_EMAIL_USD` is ever raised, each access-request email writes a settled `email` entry. Email is "tracked, never refused" in the ledger, so a sent email can push spend over the ceiling, and the existing settle path then starts the cost pause.
- Worst case per day: 50 request emails plus 1 cap alert.

**Pause interaction.**

- During `cost_paused` or `global_paused`, `access_request` rows wait (7.9). `access_request_cap` still sends.
- The endpoint itself never checks the pause. Requests are stored and the visitor sees success (Gherkin "global cost pause").

**EPIC-0002 band 4 (AC 11.24).** EPIC-0002 r2's 400-emails-per-rolling-24-hours cap with bands is **not on main**: `notification-sender.ts` has no band or cap logic at `49d8a53`. Two cases:

- **Before EPIC-0002 slice F.** Only the global cap in AC 11.9 bounds access-request mail (PRD AC 11.24), which gives at most 51 emails a day.
- **When slice F lands.** Its band classifier must map `access_request` to band 4, beside E3 daily summary, and `access_request_cap` to band 1. A held `access_request` row is dropped as slice F's rule says, and the requests stay stored.

To make the second case hard to miss, `notification-kinds.ts` exports `ACCESS_REQUEST_EMAIL_BAND = { access_request: 4, access_request_cap: 1 } as const`. A unit test asserts that every `NotificationKind` has an entry in a `BAND_BY_KIND` table. The table is created here with today's kinds, so slice F extends it instead of inventing it. That is recorded as a dependency in the slices.

##### 7.11 Mailer unconfigured and the dashboard alert

**Mailer unconfigured.**

- The api process never knows whether Gmail is configured. The handler stores the request and writes the outbox row as usual, and the response is the normal 202 (AC 11.16).
- The worker's `sendDue` returns `not_configured` and claims nothing, so the row stays `pending`.
- Once the Operator sets the Gmail variables and restarts the worker, the next minute's run sends each window exactly once. The claim is `for update skip locked`, and the row moves to `sent`.
- Rows that reach 90 days unsent are deleted unsent (7.12).

**Alert endpoint (board question 4).** Extend `GET /v1/notifications/status` (`NotificationStatusService.status`) instead of adding a route:

```ts
accessRequests: {
  waiting: count(outbox where kind = 'access_request' and status in ('pending', 'sending') and not senderConfigured),  // 0 when configured
  failed:  count(outbox where kind = 'access_request' and status = 'failed')
}
```

Two exclusions keep C-NOTIFY-1 from double-counting:

- `pendingCount` and `latestFailure` exclude both access-request kinds.
- `access_request_cap` failures are counted in `failed`, so a failed flood alert also surfaces.

`waiting` counts outbox rows, which are windows. That is one per visitor email per 24 hours, matching "one Operator email each".

Frontend: `entities/notification` maps the field to `accessRequests: { waiting, failed }`. `src/entities/notification/ui/access-request-alert.tsx` renders on Home under the Automation status card, beside C-NOTIFY-1, with the existing warning `Alert`. The copy-deck keys:

- `dashboard.access_requests.title_waiting` and `text_waiting` (ICU plural on `count`) when `waiting > 0`;
- `title_failed` and `text_failed` when `failed > 0`;
- both alerts when both counts are above zero.

The alert shows counts only (AC 11.23). It is visible to every signed-in session until EPIC-0002 adds the Operator role (OQ7). Then the status service returns `accessRequests` only to the Operator, and invitees get `undefined`, which the field's `.optional()` already allows. The alert lives only on the session route `/dashboard`, so it never reaches a public page.

##### 7.12 Retention jobs (worker)

`src/worker/access-request-jobs.ts`, registered like `NotificationJobs` with `boss.schedule(..., { tz: "UTC" })` and singleton policy.

| Queue | Cron | Statement |
|---|---|---|
| `access-request-ip-hash` | `*/15 * * * *` | `update access_request set ip_hash = null where ip_hash is not null and created_at <= now() - interval '24 hours'`; `delete from access_request_drop where created_at <= now() - interval '24 hours'` |
| `access-request-retention` | `30 3 * * *` (daily) | In one transaction: `delete from access_request where created_at <= now() - interval '90 days' returning window_id`; then delete each `access_request` outbox row whose window has no remaining request (`not exists (select 1 from access_request where window_id = o.access_request_window_id)`); then delete `access_request_cap` rows older than 90 days |

Retention details:

- **Timing.** "Cleared at 24 hours" means within 15 minutes after 24 hours. The Gherkin boundary runs the job at the exact instant, which the `<=` comparisons satisfy. AC 11.20 says "deleted after 24 hours", and a 15-minute tail is well inside that. The per-IP window needs at most 24 hours of hashes, so clearing never weakens the limiter.
- **Waiting rows at 90 days.** A request still waiting is deleted with its outbox row once its window is empty. Deleting a `pending` outbox row is safe. A row in `sending` is not deleted; the job skips it with `status <> 'sending'`, and the next day's run removes it.
- **Backups.** ADR 0004's backups keep rows at most 30 days past deletion (AC 11.20). Nothing more to do here.

##### 7.13 The Operator address never reaches the browser

Structural guarantee:

- `NOTIFY_TO` is read only by `mailer-config.ts`, inside the worker. `docker-compose.yml` sets it only on the `worker` service. The `api` service doesn't have it, and the api's `parseConfig` doesn't read it.
- No `VITE_*` value holds it. Vite exposes only `VITE_`-prefixed env, and `vite-env.d.ts` declares only `VITE_PUBLIC_ORIGIN`.
- No response is built from mailer config. `NotificationStatusService` already returns only `senderConfigured`, and SMTP error text never leaves the worker (`MailerError` carries a code).

Tests:

1. **`apps/web/scripts/check-public-output.mjs`**, run in the `build` script after prerender and in CI (`pnpm --filter @eve/web check:public-output`):
   - reads every file under `dist/`, including `.map` files when present;
   - fails on any `mailto:`;
   - fails on the value of `NOTIFY_TO` when that env var is set, matched case-insensitively and also in URL-encoded form;
   - fails on any string matching `NOTIFY_TO`, `GMAIL_SMTP` or `@eve-operator.invalid`.

   CI runs the build with `NOTIFY_TO=operator@eve-operator.invalid`, a reserved TLD, and the check proves it appears nowhere. Gherkin "built web output".
2. **`apps/api/test/access-request.int-spec.ts`** "no endpoint answer reveals the Operator address". It boots the api with `NOTIFY_TO=operator@eve.example` set in `process.env`, to prove the api ignores it. It drives every case in the Gherkin outline, including a faked SMTP 550 error text through the worker module, and asserts that no response body or header contains the address.
3. **`apps/api/test/env-isolation.spec.ts`** parses `docker-compose.yml` and asserts that `NOTIFY_TO` and `GMAIL_SMTP_*` appear only under `worker`.

##### 7.14 Backend test strategy

- **Unit tests:**
  - `fill-proof.spec.ts`: 2999 ms is a drop and 3000 ms passes. Also covers a future time, 24 h plus 1 ms, a tampered signature, and a malformed token.
  - `rate-limit.spec.ts`: every Gherkin boundary, and `Retry-After` 600.
  - `client-ip.spec.ts`: IPv4, mapped IPv6, the /64 cut, and the key requirement.
  - `access-request.spec.ts` in contracts: every normalization and field-code outline, code points, control stripping, and the injection emails.
  - `email-content.spec.ts`: the single, coalesced, capped and injection bodies.
- **Integration tests** (Postgres, `*.int-spec.ts`, Fastify `inject`):
  - `request-access.int-spec.ts`: the endpoint scenarios, the Origin and content-type outlines, the 4096 and 4097 byte bodies, the identical 202s, drops counting, and a forged `X-Forwarded-For` with `TRUST_PROXY=1`.
  - `access-request-race.int-spec.ts`: the 49 + 2 race and the same-email race, using two connections and `Promise.all`.
  - `public-routes.int-spec.ts` (7.2).
  - `notification-sender.int-spec.ts`: the SMTP sink checks, the pause gating, and the retry schedule.
  - `access-request-jobs.int-spec.ts`: the 24 h and 90 day boundaries and the empty-window outbox deletion.
- **Contract doc.** `api-contract-doc.spec.ts` passes with v1.12.0 and the four error codes.

#### 8. Request-access dialog (new in r1)

##### 8.1 Loading and budget

- **Split.** `access-section.tsx` renders `RequestAccessButton` and the closed `RequestAccessDialog` shell. Both are in the landing chunk. The form lives in `src/features/request-access/`, reached only through `loadRequestAccessForm()` in `request-access-loader.ts`, which does `import("@/features/request-access")` and memoizes the promise. A rejection clears the memo.
- **Triggers.** `onPointerEnter` (only when `matchMedia("(hover: hover)")` matches), `onFocus` and `onClick` each call `loadRequestAccessForm()`. Nothing calls it on load, idle or IntersectionObserver, so the chunk is never requested before the visitor touches the button (Gherkin "not requested on page load"; AC 7.5).
- **Open.**
  - The shell opens at once with the real header.
  - While the promise is pending, the body is the S2 skeleton with `aria-busy="true"`.
  - When the promise resolves, `RequestAccessForm` mounts in place.
  - When it rejects, the body shows the `error_load` panel with Retry, which calls the loader again.

  The shell uses `React.lazy` only as a convenience: the loader promise is the source of truth, so hover-prefetch and open share one request.
- **Focus.** Base UI `Dialog.Popup initialFocus` points at the panel (`tabIndex={-1}`). `RequestAccessForm` focuses the email field on mount only when `document.activeElement` is still the panel (design-spec r2 accessibility; Gherkin "focus stays where the visitor moved it").
- **Budget.** The form chunk must stay at or under 15 KB gzipped, which `check:budget` enforces (section 3). Expected size is 5 to 7 KB.

##### 8.2 Shared overlay header

The frontend rules (`frontend-engineer.md`) require every overlay to be built from the design system's shared header primitive: a visible title, the close control on the same line, and a divider. Nothing in `apps/web` meets that today:

- `DialogHeader` is a bare `flex-col` with no divider and no close control.
- `SheetHeader` has a divider but no close control.
- `AlertDialogHeader` has neither.

r1 adds **`src/shared/ui/overlay-header.tsx`**:

```tsx
type OverlayHeaderProps = {
  title: React.ReactNode
  closeLabel: string
  titleSlot?: "dialog" | "sheet"
  // "inline" (default): close is the header's last child. "end": `children` (the body) render
  // between the title and the close control in DOM order, while CSS grid keeps close in the header row.
  closePlacement?: "inline" | "end"
  children?: React.ReactNode
  className?: string
}
// Renders: <div data-slot="overlay-header" class="flex items-center justify-between gap-3 border-b py-4 pr-4 pl-6">
//            <DialogTitle class="min-w-0 font-bricolage text-xl font-semibold tracking-[-0.015em]">{title}</DialogTitle>
//            <DialogClose render={<Button variant="ghost" size="icon-sm" />}><XIcon /><span class="sr-only">{closeLabel}</span></DialogClose>
//          </div>
```

- The geometry is the design-spec r2 S2 header blueprint: 16 / 16 / 16 / 24 padding, `border-bottom: 1px solid var(--border)`, Bricolage 20 / 600, and a ghost `icon-sm` close control.
- The title wraps to 2 lines before it truncates.
- With `titleSlot: "sheet"` it renders `SheetTitle` and `SheetClose` instead, so sheets can adopt it later.
- `dialog.tsx` and `sheet.tsx` are not changed.

The request dialog passes `showCloseButton={false}` to `DialogContent`, adds `p-0 gap-0` overrides, and places `OverlayHeader` first. That is the only consumer this epic adds. Migrating the existing confirm, reason and sheet overlays is out of scope; whoever next touches each one migrates it.

The close control sits top right but must be last in tab order (design-spec r2 keyboard order). The shell therefore renders `OverlayHeader` with `closePlacement="end"`, which keeps the close button visually in the header row through `order` and grid placement while its DOM position is after the body. The primitive accepts `children` for the body for that reason. This is a frontend detail, but the primitive's API must allow it.

##### 8.3 Form and API calls

- `shared/api/http-client.ts` gains `publicRequest(path, { method, json?, timeoutMs = 15000 })`:
  - `credentials: "omit"`, so no session cookie is sent and the stored request is never linked to an account;
  - `cache: "no-store"`;
  - no CSRF header;
  - `AbortSignal.timeout(timeoutMs)`.

  The browser adds `Origin` to every same-origin POST. It reuses `toApiError`, which gains `fields` (parsed through `apiErrorResponseSchema`).
- `access-request-repository.ts`:
  - `fetchProof()` parses `accessRequestProofSchema`.
  - `sendAccessRequest({ email, note, proof, kiwi })` posts JSON and parses `accessRequestAcceptedSchema`.
- `form-state.ts` is a pure reducer with states `idle`, `submitting`, `fieldErrors`, `sendError` and `success`. It maps:
  - 202 to `success`;
  - 400 with `fields` to `fieldErrors`;
  - 429 with the matching code to the IP or global panel;
  - any other 4xx to `rejected`;
  - 5xx, timeout or network failure to `network`.
- **Client checks.** Client validation uses `normalizeAccessRequest` from `@eve/contracts`, the same function the server uses, so trimming, code-point counting and field codes can't drift. The email error appears on blur when the field is non-empty, and on submit.
- **Closing in flight.** Closing while a request is in flight lets the request finish. Its result is ignored because the form unmounts, and the next open mounts a fresh form with a new proof (Gherkin "closing while in flight").
- **Copy.** All strings come from `features/request-access/model/copy.ts`, keyed `landing.request.*` per `copy-deck.r1.md`. The dialog never renders an API `message`.

##### 8.4 Motion

The dialog uses the shared primitive's existing animation. It is already `zoom-in-[0.97]` and `fade-in-0` over 200 ms with the standard ease, which matches the orchestrator ruling (scale 0.97, overriding AC 11.29's 0.96).

- **Exit.** The landing class override changes the exit to 150 ms and `zoom-out-[0.98]`.
- **Success swap.** A 150 ms opacity crossfade in a shared grid cell (design-spec r2 S2).
- **Reduced motion.** `motion-reduce:animate-none` on the popup and backdrop, and an instant swap.
- **Hero.** Opening the dialog doesn't touch the hero player. Base UI's inert page doesn't trigger the player's `blur` or `visibilitychange` reasons, and a test asserts the player gets no `pause` call on open.

### Data flow

The r0 flows are unchanged: the signed-out first visit, a signed-in Candidate opening `/`, and Replay mid-sequence. The first visit now ends with the closed "Request access" button in section 6, and the form chunk is not loaded.

**A visitor sends an access request.**

1. The visitor hovers over the button. `loadRequestAccessForm()` fetches the form chunk, about 6 KB.
2. The visitor presses the button. The shell opens within one frame with the overlay header. The chunk is ready, so the form mounts and focuses the email field. On mount it calls `GET /v1/public/access-requests/proof`, and Caddy forwards it to the api, which returns `{ proof: "1792580000000.<sig>" }`.
3. The visitor types for 20 s and presses Send. The browser posts to `POST /v1/public/access-requests` with `Origin: https://eve.example`, `content-type: application/json`, no cookie and the body `{ email, note, proof, kiwi: "" }`.
4. Caddy sets `X-Forwarded-For` and forwards the request.
5. In the api:
   1. The `onRequest` hook checks the Origin, media type and length.
   2. The guard sees `@PublicWrite()` and the hook's flag.
   3. The controller parses and normalizes the body.
   4. The service takes a slot, then opens a transaction with the advisory lock. The per-IP and global counts pass, the honeypot is empty and the proof is 20 s old.
   5. No open window exists for `ada@example.com`, so the service inserts the `access_request` row and the outbox row, and the transaction commits.
6. The api returns `202 {"status":"received"}` in a few milliseconds, and the dialog crossfades to the success state.
7. Within a minute the worker's `notification-send` run claims the row (no pause, mailer configured). It reads the window's one request, renders the text email with Subject `Eve access request from ada@example.com` and `Reply-To: ada@example.com`, and sends it to `NOTIFY_TO`. It marks the outbox row and the request `sent`, and `recordEmail()` writes nothing at USD 0.
8. 24 hours later the IP hash is nulled. 90 days later the row and its outbox row are deleted.

**A bot posts directly with a filled honeypot.** The Origin header is forged, so the hook passes. Validation passes and the limits pass. The honeypot is filled, so the service writes one `access_request_drop` row with the IP hash and returns the identical 202. The fourth such post in an hour gets `429 rate_limited_ip`.

**The mailer is down for a week.** Requests are stored and their outbox rows stay pending. Home shows "Access requests are waiting" with the count of windows. When the Operator sets the Gmail variables and restarts the worker, each window sends once and the alert clears on the next status poll.

### Scalability and constraints

Load is not a concern for the page (r0). The endpoint is bounded by design:

- at most 50 stored requests a day;
- at most 2 concurrent access-request transactions per process;
- one advisory lock;
- at most 51 emails a day.

What breaks first:

- **The 400 KB first-load cap,** now with about 20 KB of headroom. The dialog shell takes 1.5 KB of it, and the form chunk is excluded. A new heavy import into a shared module fails the landing budget first. The fix is lazy-loading `AppShellSkeleton` out of the entry.
- **Prerender drift** (r0). The shell must not read `window` during render. The loader runs only in event handlers.
- **Shared IPs.** Visitors behind one carrier-grade NAT share the per-IP limit of 3 per hour. That is acceptable for "a handful a week" (PRD tech note). The limits are deploy settings.
- **The single advisory lock.** It serializes every request transaction, including drops. At bot rates of thousands a minute, requests would queue behind it. The 2-slot semaphore and the 2 s lock timeout turn the overflow into fast 503s, so the pool and the dashboard stay healthy. A real flood belongs in Caddy (DevOps can add `rate_limit` for `/v1/public/*`). Recorded as deferred.
- **More api instances.** Scaling the api horizontally keeps the guarantees, because the lock and the counts live in Postgres. Only the per-process semaphore multiplies.

### Hard-to-reverse decisions

r0's three stand: public URLs `/` and `/about`, the canonical origin, and the static path mapping. r1 adds:

- **A public, unauthenticated write route and the `@PublicWrite()` exemption.** Once the dialog ships, removing the endpoint breaks every cached page that posts to it. The decorator is a precedent: the `public-routes` test pins it to one handler, so a second use must change that test and go through Security review.
- **The contract path `/v1/public/access-requests` and the 202 body.** The static HTML and the cached form chunks depend on them. Additive changes only.
- **The data the Operator receives.** The email content and `Reply-To` behaviour are visible to the people who use it. They are easy to change in code but hard to change in expectation.

The rest of r1 is easy to reverse:

- the HMAC proof format, which can be versioned as `ar1.`;
- the drop table;
- the limit values, which are env settings;
- the job schedules;
- the overlay header API.

### What this design defers

- Lazy-loading the app shell skeleton out of the entry (r0).
- `sitemap.xml` and the `Sitemap:` line, until the domain exists (r0).
- Per-route social images and prerendering `/privacy` (r0).
- Moving static serving into `apps/api` (r0). DevOps owns it.
- Analytics, cookies and third-party scripts (PRD non-goals).
- An Operator console list of access requests (PRD backlog). The tables are shaped so it can read them.
- Caddy-level rate limiting for `/v1/public/*`. Add it if logs show floods.
- Migrating existing overlays to `OverlayHeader`.
- Band enforcement for access-request mail, which arrives with EPIC-0002 slice F (7.10).

Removed from r0's list: "A runtime-configurable operator email". There is no browser-side operator email any more.

### Risks

| Risk | Likelihood | Mitigation |
|---|---|---|
| The production server falls back to `index.html`, so app routes lose `noindex` | Medium | Static contract; `curl /dashboard` in QA; DevOps (r0) |
| First load exceeds 400 KB | Low, about 20 KB headroom | `check:budget`, which also proves the form chunk is lazy |
| Prerender and client DOM differ | Medium | Pure `LandingContent`; parity test (r0) |
| Signed-in Candidate sees the hero once | Certain once per browser | Accepted (r0) |
| Bricolage preload competes with the entry on Slow 4G | Medium | Fallback metrics; measure (r0) |
| `TRUST_PROXY` misconfigured: 0 makes all visitors share one IP, while a value above the real hop count lets visitors spoof `X-Forwarded-For` | Medium | Startup warning, global-cap fallback at 0; DevOps release check requires exactly 1 behind Caddy; integration test with a forged header |
| `PUBLIC_ORIGIN` differs from the browser origin (`www.`, port, http), so every real request gets 403 and the Operator never learns | Medium | `env.ts` normalizes with `new URL().origin`; DevOps release smoke test posts one request through Caddy and expects 202; the dialog shows `error_rejected` (not success), so the visitor knows |
| A real visitor is silently dropped (autofill hit `kiwi`, sent under 3 s, proof fetch raced) | Low | Name outside autofill heuristics; the Retry path refreshes and waits for the proof; manual Gherkin autofill test |
| A bot replays one proof within limits | Certain if targeted | Bounded by 3 per hour per IP and 50 per day; accepted (7.6) |
| Operator email spoofing via the visitor-chosen `Reply-To` | Low | Allow-listed address syntax; never a recipient; the body says Eve hasn't emailed the visitor (copy deck) |
| The EPIC-0002 migration number collides | Certain if both merge | Renumber on merge; the migration list test fails on duplicates (7.7) |
| EPIC-0002 slice F forgets the new kinds | Medium | `BAND_BY_KIND` exhaustiveness test (7.10) |
| An overlay header primitive lands elsewhere first (EPIC-0002, the web-skeletons branch) | Low | Whichever lands second adopts the first; same blueprint |

### Slices

Two slices, built in parallel once the contract (7.3) is merged first as a small commit on `feat/epic-0003-landing`. That commit holds the contracts package at v1.12.0, the `api-contract.md` doc update and the `normalizeAccessRequest` tests. Both slices then build against it.

**`EPIC-0003-SA`: backend endpoint and outbox** (Backend Engineer, `apps/api` and `packages/contracts`). Each step ends green:

1. Contract commit (above).
2. Config: the env keys `ACCESS_REQUEST_SECRET`, `TRUST_PROXY` and the three limits; `createFastifyAdapter(config)` with `trustProxy`; `AccessRequestKeys`; `client-ip.ts`; `fill-proof.ts`; `rate-limit.ts`. Unit tests pass.
3. Migration `0014-access-request` and the `schema.ts` types. Migration tests pass.
4. `@PublicWrite()`, the guard change (`@Public()` restricted to safe methods), `public-write-gate.ts`, and the filter mapping for invalid JSON. `public-routes.int-spec.ts` and the existing CSRF tests pass.
5. `AccessRequestModule`: the proof route, the POST, the semaphore, and the transaction (limits, drops, coalescing, outbox, cap alert). `request-access.int-spec.ts` and the race tests pass.
6. Sender: claim kinds and pause gating, `renderAccessRequest` and `renderAccessRequestCap`, `replyTo` and text-only mail, the window status writes, the `BAND_BY_KIND` table. Sender and email-content tests pass, including SEC-602 injection.
7. Status service: `accessRequests` and the `pendingCount` exclusion.
8. Worker retention jobs. Job tests pass.
9. `env-isolation.spec.ts` and the no-leak response test.

**`EPIC-0003-SB`: landing frontend including the dialog** (Frontend Engineer, `apps/web`). The r0 steps, with r1 changes:

1. Routing and hint (r0).
2. Content: the copy module, all sections, the public header and footer, and the access section with `RequestAccessButton`. Structure and copy tests pass. `parseOperatorEmail` is gone.
3. Motion (r0).
4. Build: the boot script, fallback fonts, the prerender script and SSR entry, `app.html`, the preview plugin, `robots.txt` with `Disallow: /v1/`, `og-image.png`, `check:budget` with the form-chunk rules, and `check:public-output`. Prerender and parity tests pass.
5. Dialog:
   - `shared/ui/overlay-header.tsx`;
   - `publicRequest` and `ApiError.fields`;
   - the shell, loader, skeleton and load error;
   - `features/request-access`: the form, reducer, repository and copy;
   - motion overrides.

   The RTL dialog tests pass against MSW handlers generated from the contract. They need no running api.
6. The Home access-request alert (`entities/notification`) and the Privacy page paragraph, once copy exists (Blockers).

**Joint verification** (after both slices): QA runs `request-access.feature` end to end against a production web build in front of the api, the worker and an SMTP sink (for example `mailpit` in a compose override). Then Designer review, Security review (mandatory for the public write), and fresh independent code review.

**DevOps owns:**

- the static serving contract (r0 table) and compression;
- `PUBLIC_ORIGIN` in the api env, exactly equal to the browser origin (scheme, host and port), and equal to `VITE_PUBLIC_ORIGIN` at build time. The release check fails if they differ;
- Caddy `reverse_proxy` with default `X-Forwarded-For` handling and no `trusted_proxies` for client ranges, plus `TRUST_PROXY=1` in the api env;
- a generated `ACCESS_REQUEST_SECRET` (32 random bytes) in `.env`;
- `NOTIFY_TO` and `GMAIL_SMTP_*` on the worker service only;
- no CORS headers at Caddy for `/v1/*`;
- the release smoke test: proof, then a wait of at least 3 s, then a POST through the public URL expecting 202, then a check that the outbox row exists;
- the existing release check for `VITE_PUBLIC_ORIGIN`.

Release stays gated by AC 2.2 (K-INVITE, EPIC-0002 slice C) and PRD open question 4 (domain). Neither blocks the build.

### Blockers

r0's `BLOCKER[product-manager]` is resolved by `prd.r2.md`.

Open blockers. None of them blocks the contract commit or either slice from starting:

- `BLOCKER[copywriter]`: no copy for the **daily-cap alert email** (`access_request_cap`, AC 11.9: "the Operator gets one alert email for that day"). It needs a subject and body under `email.access_request_cap.*`, saying the day's 50-request cap was reached and that later visitors saw "try again tomorrow". It must include no visitor data. This blocks only step 6 of slice A for that template.
- `BLOCKER[copywriter]`: no copy for the **Privacy page paragraph** on access requests (AC 11.21; design-spec K-RETAIN "Release blocker"). It needs one paragraph key: what is stored, 90 days, IP hash for 24 hours, emailed to the person who runs Eve, used only to reply. This blocks only slice B step 6 and release.
Not blockers. Each is recorded so the owner can confirm:

- **Gherkin fit.** `request-access.feature` assumes a server-issued proof (its header note). 7.6 supplies one, so no Gherkin change is needed. The IP-hash and retention boundaries run the job directly, and the `<=` comparisons satisfy them at any instant.

- **Global-pause wording.** AC 11.25 says request emails wait during a "global cost pause". This design also holds them during a manual global pause, because both are "paid work waits" states in the sender. If the PM wants them sent during a manual pause, it is a one-line change to `blockedKinds`.
- **`TRUST_PROXY` assumption.** The PRD tech note assumes the VPS reverse proxy sets a trusted client-IP header. Caddy does this by default. The design depends on DevOps setting `TRUST_PROXY=1`, and falls back to the global cap only, with a warning, when it is 0.

### TL;DR for downstream agents

**Landing page (r0, unchanged).**

- The landing page is a lazy route in the Vite SPA at `/` and `/about`, prerendered to static HTML by a second `vite build --ssr` pass. Every other path gets `app.html` with `noindex`.
- A head boot script sets the theme, `motion-ok` and `session-pending` from the `eve-session-hint` value in `localStorage`. Signed-in Candidates are sent to `/dashboard` by replace.
- Motion is a WAAPI player with no library.
- `VITE_PUBLIC_ORIGIN` drives canonical and `og:url`.

**The Operator's address is gone from the browser.** r1 removes `VITE_OPERATOR_EMAIL` and every `mailto:`. The Operator's address lives only in the worker's `NOTIFY_TO`, and `check:public-output` proves it never appears in `dist/`.

**Request-access backend.** Section 6 gets a "Request access" button. Its dialog posts to `POST /v1/public/access-requests`, a new `AccessRequestModule` in the existing api.

- **Exemption.** The route is the only `@PublicWrite()` handler. A Fastify `onRequest` hook requires an exact `Origin` equal to `PUBLIC_ORIGIN`, `application/json` and at most 4096 bytes. The route reads no cookie, sends no CORS headers and has no CSRF token. `@Public()` is narrowed to GET.
- **Bot defences.** A stateless HMAC fill-time proof comes from `GET .../proof` when the dialog opens. A request is silently dropped when the proof is under 3 s old or missing, or when the `kiwi` honeypot is filled.
- **Limits.** Per IP: 3 per hour and 10 per day. Globally: 50 per UTC day. The limits are counted from Postgres rows under one advisory lock. The IP is the Caddy-forwarded address under `TRUST_PROXY=1`, HMAC-hashed, with IPv6 cut to /64.
- **Fake success.** Every accepted or dropped request gets the same `202 {"status":"received"}`.
- **Storage and email.** The service stores into `access_request` (email, note, created_at, coalesce key, ip_hash, window, status). It writes one `access_request` outbox row per email per 24-hour window. The slice 6 sender sends a plain-text email to `NOTIFY_TO` with `Reply-To` set to the visitor, holds it during pauses, and records USD 0 spend.
- **Retention.** Worker jobs clear IP hashes at 24 hours and delete rows at 90 days.
- **Dashboard alert.** Home shows counts from the new `accessRequests` field in `/v1/notifications/status`.
- **Contract.** v1.12.0.

**Dialog.** The dialog shell and a new `shared/ui/overlay-header.tsx` are in the landing chunk. The form is a lazy chunk, at most 15 KB, loaded on hover, focus or press, and it shares the server's `normalizeAccessRequest`.

**Per role.**

- **Backend Engineer:** slice A in the order above. Keep the transaction the single place where limits, drops, coalescing and the outbox are decided.
- **Frontend Engineer:** slice B. Never load the form chunk before interaction, and keep `LandingContent` pure.
- **DevOps:**
  - set `PUBLIC_ORIGIN` equal to the browser origin and to `VITE_PUBLIC_ORIGIN`;
  - set `TRUST_PROXY=1` behind Caddy and generate `ACCESS_REQUEST_SECRET`;
  - keep `NOTIFY_TO` and Gmail settings on the worker only;
  - add no CORS;
  - provide the static mapping table;
  - run the release smoke test.
- **Security** (mandatory):
  - review the `@PublicWrite()` gate and the `public-routes` test;
  - review the Origin check, the proof replay trade-off, IP trust, and header injection in `Reply-To` and `Subject`;
  - review the identical 202s and the session hint (r0).

Open: `BLOCKER[copywriter]` for the cap alert email and the Privacy page paragraph.


## Orchestrator rulings during build (2026-10-21 16:40)
- OPEN-FE-1: the dashboard-chunk drift allowance rises from 0.2 KB to 0.5 KB gzipped for this epic only. The access-request alert on Home (8.5) is required, and the 0.2 KB rule predates it. check:budget records the new baseline; any further growth fails.
- OPEN-FE-2: og-image.png is deferred. og:image is emitted only when VITE_PUBLIC_ORIGIN is set, and release is already gated on the domain. Release checklist item: deliver the image before setting the origin.
- OPEN-FE-3: fallback font metrics are deferred unless QA measures CLS at 0.05 or higher on / at 360 and 1280 px. If it does, it becomes a blocker for the frontend.
