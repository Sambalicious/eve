# EPIC-0003 architecture: Eve landing page

Inputs: `prd.md` (r1), `design-spec.md` (r1), `copy-deck.md` (authoritative strings), `gherkin/` (11 files), DESIGN.md, `apps/web` at `49d8a53` on `feat/epic-0003-landing`. Paths are relative to `apps/web/` unless marked repo root.

Measured baseline (production `vite build` of this worktree, gzip): entry `index-*.js` 171.8 KB, shared `button-*.js` 48.8 KB (modulepreloaded on every route), CSS 28.6 KB, `sign-in` 2.1 KB, `dashboard` 3.9 KB. Fonts: Bricolage latin opsz 76.9 KB, Geist latin wght 29.4 KB. Only `src/app/__tests__/test-app.tsx` calls `preloadPages()`; no production code does.

### Core technical problem

The headline has to paint fast for a signed-out phone on Slow 4G, while a signed-in Candidate at the same URL must never see it. The session cookie `__Host-ja_session` is `httpOnly` (`apps/api/src/auth/cookies.ts`), so the browser learns the answer only from a `GET /v1/session` round trip. Waiting for it before painting breaks LCP (Gherkin: a 1500 ms session check must still give LCP under 2.5 s). Painting first and redirecting later breaks AC 10.3. Separately, a client-rendered SPA serves one `index.html` for every path, so scrapers and no-JS visitors see no landing meta or content, and one file can't be indexable at `/` and `noindex` at `/dashboard`. The sections, the WAAPI timeline and the reveals are careful plumbing by comparison.

### Architecture decision

The landing page is one more code-split route in the existing Vite SPA, plus a build-time prerender of `/` and `/about` into static HTML. The prerender uses `react-dom/server` (already installed, MIT) through a second `vite build --ssr` pass and a short Node script. No runtime dependency, no server process. A small inline boot script in `<head>` reads a non-secret `localStorage` hint ("this browser had a valid session") and hides the prerendered landing for hinted browsers until the session check answers. Signed-out visitors get the content in the first HTML response. Signed-in Candidates get a blank frame, then `/dashboard`.

Ruled out: SSR (ADR 0001 makes the dashboard a static SPA, and a Node render process buys nothing for one static page); a separate marketing site (a second build and deploy unit for a page that shares tokens, fonts and `Button`); a route `loader` awaiting the session (blocks the router for every signed-out visitor and needs `routes` to close over the QueryClient); a server-readable "signed-in" cookie (a backend change with no static handler to read it).

### System context diagram

```
 Visitor / Candidate browser                  Scraper, crawler (no JS)
   | GET / or /about, /robots.txt               | GET /
   v                                            v
 +----------------------------------------------------------------------+
 | Static file server (production: DevOps; QA: vite preview + plugin)   |
 |   /             -> dist/index.html        prerendered, indexable      |
 |   /about        -> dist/about/index.html  prerendered, canonical = /  |
 |   /assets/*     -> hashed JS, CSS, woff2  immutable                   |
 |   /robots.txt, /favicon.svg, /og-image.png                            |
 |   anything else -> dist/app.html          SPA shell, noindex          |
 +----------------------------------------------------------------------+
   v
 +---------------------- apps/web SPA (one build) -----------------------+
 | <head> boot script: theme class, motion-ok, session-pending (hint)    |
 | app/main.tsx: prerendered? wait for router init, then render          |
 | app/router/routes.tsx: /sign-in, /, /about public; rest RequireSession|
 | pages/landing (lazy chunk): landing-page.tsx (session -> redirect|show)|
 |   ui/landing-content.tsx (pure, also prerendered), model/*            |
 | components/public-header    shared/lib/motion (WAAPI player)          |
 | entities/session/lib/session-hint.ts (localStorage "eve-session-hint")|
 +----------------------------------------------------------------------+
   | GET /v1/session (existing, same origin)
   v
 apps/api (unchanged)

 Build time only: VITE_OPERATOR_EMAIL, VITE_PUBLIC_ORIGIN.
 No third-party origin at runtime.
```

The page is presentation plus one existing read. The prerender is a build artifact. The static path mapping is the only new operational contract.

### Key design decisions

| Decision | Choice | Rationale | Reversibility |
|---|---|---|---|
| Rendering | SPA route plus build-time prerender of `/` and `/about` | LCP, no-JS content (3 Gherkin scenarios), scraper meta (AC 9.1, 9.2), no server | Easy |
| Deployment unit | Same `apps/web` build and static deploy | DevOps adds a path mapping only | Easy |
| Data store | None. One `localStorage` key `eve-session-hint` = `"1"` | UX hint; never trusted for access | Easy |
| Communication | Existing `GET /v1/session`, sync, once per landing mount | No new endpoint | Easy |
| Authentication | Unchanged cookie session. Redirect only after the API confirms | Hint grants nothing | Easy |
| Signed-in redirect | `<Navigate to="/dashboard" replace />` in the page after the query succeeds, like `SignInPage` | Existing pattern; replace keeps Back right (AC 10.1) | Easy |
| Caching | `/assets/*` immutable 1 year; the three HTML files `no-cache` | Standard Vite | Easy |
| Operator email | Build-time `VITE_OPERATOR_EMAIL`, validated; missing or invalid omits the line | Public by design, no backend change | Easy |
| Canonical origin | Build-time `VITE_PUBLIC_ORIGIN`; unset omits canonical, `og:url`, `og:image`, `twitter:image` | Domain is open question 4; release gate, not build gate | Easy |
| Motion | WAAPI player in `shared/lib/motion`, no library | About 2.5 KB; has pause, play, cancel, finish | Easy |
| Font fallback | Metric-matched fallback `@font-face`, app-wide | AC 7.7, no CLS on swap | Easy |
| Static path mapping | `/`, `/about` to prerendered files, else `app.html` | Only way to index `/` and `noindex` app routes from one build | Hard once crawled |

#### 1. Route placement and the signed-in redirect

`src/app/router/routes.tsx`:

- Add `landing: async () => (await import("@/pages/landing")).LandingPage` to `pages`. It stays in `preloadPages()` for tests.
- Add top-level public routes beside `SIGN_IN_PAGE_PATH`: `{ path: "/", lazy: page(pages.landing) }` and `{ path: "/about", lazy: page(pages.landing) }`.
- Delete `{ path: "/", element: <Navigate to="dashboard" replace /> }` from the `RequireSession` children.
- `*` stays inside `RequireSession`, so 404 behaviour is unchanged. Every other session-only route keeps its `next` redirect (AC 10.5).

`src/components/page-skeletons/model/route-skeleton.tsx:110` maps `/` to the dashboard skeleton. Make `/` and `/about` return `null`, and make `RouteFallback` in `src/app/router/root-layout.tsx` use `bg-background` (not `bg-sidebar`) for them. Update `src/app/__tests__/route-skeleton.test.tsx`, which asserts `["/", "Home"]`.

`src/pages/landing/ui/landing-page.tsx` (a `-page.tsx` file, so the ESLint query rule allows `useQuery`) calls `useQuery(sessionQueryOptions())`, reads the hint once on mount, and asks a pure function in `src/pages/landing/model/landing-route.ts`:

| Path | Hint | Session | Result |
|---|---|---|---|
| `/` | any | success | redirect |
| `/` | yes | pending, under 2000 ms | hold |
| `/` | yes | pending, 2000 ms or more | show (fail open) |
| `/` | no | pending | show |
| `/` | any | 401 or any other error | show, no error UI |
| `/about` | yes | pending, under 2000 ms | hold, so "Sign in" never swaps to "Open dashboard" in view |
| `/about` | otherwise | any | show; `signedIn = session.isSuccess` |

"Hold" renders `<div data-landing-root class="min-h-svh bg-background" />`. "Show" renders `LandingContent` and, in a `useLayoutEffect`, removes `session-pending` from `<html>` before paint.

How the session is known before JavaScript runs:

- `src/entities/session/lib/session-hint.ts`: `SESSION_HINT_KEY = "eve-session-hint"`, `readSessionHint()`, `markSignedIn()`, `clearSessionHint()`, each in try/catch for blocked storage. Export from `src/entities/session/index.ts`.
- `fetchSession` (`src/entities/session/api/session-repository.ts`) calls `markSignedIn()` on success and `clearSessionHint()` on a 401.
- `sendToSignIn` (`src/app/create-app.tsx`) and `leaveDashboard` (`src/features/sign-out/model/use-sign-out.ts`) call `clearSessionHint()`.
- The boot script adds `session-pending` to `<html>` on `/` or `/about` when the key is `"1"`. The prerendered head has `<style>html.session-pending [data-landing-root]{visibility:hidden}</style>`. `visibility` changes no layout.

Outcomes. Signed out, no hint: the prerendered page is the first paint and the background 401 changes nothing. Signed in: a blank page for one round trip, then the dashboard; the hero never paints. Expired session: blank for one round trip, then the landing page, and the hint is cleared. Sign-out in another tab clears the shared key, so the other tab shows the landing page at once.

Accepted gap: a Candidate with a valid cookie but no hint (storage cleared, or the first visit after this ships) sees the landing page until the session check returns, then redirects. The hint is written on that check, so it happens at most once per browser.

`src/app/main.tsx`:

1. Create the app with `createApp()` as today.
2. If `#root` carries `data-prerendered` equal to `location.pathname`, subscribe once to the router and wait for `router.state.initialized`. The prerendered DOM stays on screen; the landing chunk is small and modulepreloaded.
3. `createRoot(...).render(...)`. React replaces the container's children in the same commit, so the identical tree swaps in with no blank frame.
4. Set `window.__eveReady = true` for the boot script's fail-safe.

Mismatched markup (a misconfigured server) renders normally and React replaces it.

AC 10.6: wrap the `Wordmark` in `src/pages/sign-in/ui/sign-in-page.tsx` in `<Link to="/" aria-label="Eve, home">`. That is the only sign-in change. The `/privacy` half waits on EPIC-0002 S14 (see risks).

#### FSD file map

| Layer | Path | Contents |
|---|---|---|
| app | `src/app/router/routes.tsx`, `src/app/main.tsx`, `src/app/create-app.tsx` | as above |
| app | `src/app/prerender.tsx` | SSR entry: `renderLanding(path)` returns `{ head, body }` via `renderToString` and `MemoryRouter`, signed-out props, same wrapper `div` as `App` |
| app | `src/app/vite-env.d.ts` | `ImportMetaEnv { readonly VITE_OPERATOR_EMAIL?: string; readonly VITE_PUBLIC_ORIGIN?: string }` |
| app | `src/app/styles/index.css` | motion tokens (design spec 8.4), fallback `@font-face`, armed-frame and reveal rules, print rule |
| pages | `src/pages/landing/index.ts` | exports `LandingPage`, `LandingContent` |
| pages | `src/pages/landing/ui/landing-page.tsx` | session-aware route component |
| pages | `src/pages/landing/ui/landing-content.tsx` | pure tree, props `{ path, signedIn, operatorEmail }`, no query, no `window` in render |
| pages | `src/pages/landing/ui/{hero,hero-frame,steps-section,stops-section,limits-section,access-section,landing-footer,footer-wordmark}.tsx` | sections |
| pages | `src/pages/landing/model/copy.ts` | `landingCopy` keyed like `copy-deck.md` (`landing.hero.headline` is `landingCopy.hero.headline`) |
| pages | `src/pages/landing/model/{landing-route,operator-email,hero-scenes,meta}.ts` | decision table, email parser, design spec 4.4 table as data, prerender head tags |
| pages | `src/pages/landing/model/{use-hero-player,use-section-reveal}.ts` | hooks |
| components | `src/components/public-header/{index.ts,ui/public-header.tsx}` | sticky header, prop `cta: "sign-in" \| "dashboard"`. A slice of its own because EPIC-0002 S14 reuses it |
| entities | `src/entities/session/lib/session-hint.ts` | hint helpers |
| shared | `src/shared/lib/motion/{tokens,timeline,player,use-media-query,index}.ts` | domain-free motion engine |
| build | `index.html`, `public/robots.txt`, `public/og-image.png`, `scripts/prerender.mjs`, `scripts/check-bundle-budget.mjs`, `scripts/og-image.html`, `vite.config.ts`, `package.json` | |

This repo calls FSD widgets `components` (ADR 0003), so the design spec's `widgets/landing-hero/model/hero-timeline.ts` becomes `pages/landing/model/hero-scenes.ts` plus `shared/lib/motion`. The hero frame stays in the page slice because nothing else uses it. Landing code must not import `@/components/app-shell` or `@/components/page-skeletons`.

#### 2. Operator contact email

- `VITE_OPERATOR_EMAIL`, read as `import.meta.env.VITE_OPERATOR_EMAIL` through Vite's built-in `VITE_` exposure (env or `.env` at build time). No `define` entry like `VITE_BASENAME`, so `vi.stubEnv` works in tests.
- `parseOperatorEmail(raw)` in `src/pages/landing/model/operator-email.ts`: trim; `null` when empty, over 254 characters, or not matching `^[^\s@<>"'?&#/:;,()\\]+@[^\s@<>"'?&#/:;,()\\]+\.[^\s@<>"'?&#/:;,()\\]+$`. Excluding `?` and `&` stops a value like `a@b.co?subject=x` from adding `mailto:` parameters. Gherkin values `""`, `"   "`, `not-an-email` and `ops@` return `null`, and the paragraph is absent from the DOM.
- Link text is the address; href is `mailto:` plus the validated value. React escapes both, client and prerender.
- Not a secret. It is printed on a public page by design, and every `VITE_*` value ships in client JS. Never put a secret in a `VITE_` variable. The source tree holds no address; it appears only in the built JS chunk and prerendered HTML of the deploy that set it.
- Changing it needs a rebuild. Fine for one VPS. No backend change.

#### 3. Bundle, fonts, LCP, layout shift

Code splitting:

- The landing route is its own lazy chunk. Dashboard and other pages import nothing new. The entry chunk gains only `session-hint.ts` and the main.tsx handoff (under 0.5 KB).
- Landing chunk estimate: about 14 KB gzipped (sections 6 to 8 KB, motion 2.5 KB, 14 Lucide icons about 4 KB) against the 50 KB budget. `Button` and `ButtonLink` live in the already-preloaded shared chunk.
- First load of `/`: HTML about 8 KB, entry 172 KB, shared 49 KB, CSS 29 KB, landing 14 KB, two fonts 106 KB, about 378 KB against the 400 KB cap. Only about 22 KB of headroom.
- `scripts/check-bundle-budget.mjs` (`pnpm --filter @eve/web check:budget`), with `build.manifest: true`. It reads `dist/.vite/manifest.json`, gzips the `src/pages/landing/index.ts` chunk plus its imports outside the entry's static closure, and fails above 50 KB. It also fails if the entry chunk grows more than 1 KB over 171,835 bytes or the `dashboard` chunk moves more than 0.2 KB, which proves the app bundle did not grow.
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
  4. Write `dist/index.html` and `dist/about/index.html`. Prerendered content uses signed-out props and the operator email from the build env.
- Placeholder domain: tests and QA builds set `VITE_PUBLIC_ORIGIN=https://eve.example` (`.example` is reserved by RFC 2606). Production sets the real origin. DevOps's release check fails with "domain not set: og:url, canonical, og:image and robots.txt" when it is unset.
- `public/robots.txt`: `User-agent: *` and `Allow: /`. No domain and no sitemap, so it ships now; per-route `noindex` comes from `app.html`.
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
- `pages/landing/model/operator-email.test.ts`: the Gherkin outline plus `?`, `&` and over-length values.
- `pages/landing/model/landing-route.test.ts`: every table row.
- `entities/session/lib/session-hint.test.ts`: set, clear, storage throwing.
- `app/prerender.test.tsx`: `/` holds h1, title, description; `mailto:` only when the email is set; canonical only with an origin; `/about` canonical is `/`. Parity: SSR body equals client `LandingContent` `innerHTML` for the same props.
- Font fallback metrics, boot-script keys, and no address literal inside a `mailto:` anywhere in `src/`.

RTL integration (`src/app/__tests__/landing-*.test.tsx`, `renderApp` plus MSW like `session-flow.test.tsx`):

- `/` with session 401, 500, or malformed: landing shown, path stays `/`, never visits `/sign-in`, no error text.
- `/` with session 200, with and without the hint: path becomes `/dashboard` by replace; with the hint the h1 never enters the DOM.
- `/` with the hint and a hanging session: hold, then landing at 2000 ms (fake timers).
- `/about` signed in: three "Open dashboard" links to `/dashboard`, no redirect. Signed out: three "Sign in" links to `/sign-in`.
- Structure: landmarks, one h1, heading order, labelled regions, every visible string equal to its `landingCopy` key (table-driven from the copy deck), only allowed hrefs, no form or text input.
- Default jsdom and reduced motion: frame end state, Replay hidden, nothing at opacity 0.
- Existing `session-flow` cases stay green; `route-skeleton.test.tsx` updated.

QA against a production build (`VITE_OPERATOR_EMAIL=ops@eve.example VITE_PUBLIC_ORIGIN=https://eve.example pnpm --filter @eve/web build`, served by `vite preview` with the plugin or DevOps's compressed server):

- Playwright MCP at 320, 360, 768 and 1280, light and dark, reduced motion on and off via `browser_emulate_media`. Inject axe-core from QA tooling and require zero serious or critical violations. Assert same-origin requests only and no dashboard chunk before LCP.
- `curl` `/`, `/about`, `/dashboard`, `/robots.txt` for meta, canonical and `noindex`.
- JavaScript disabled, and the landing chunk blocked by request routing: content readable, the 3000 ms fail-safe leaves the frame finished.
- Signed-in redirect: with a valid session and the hint, record the `/` load and confirm the headline appears in no frame.
- Lighthouse: `npx lighthouse <url> --form-factor=mobile --throttling-method=simulate --only-categories=performance` (default Slow 4G, 4x CPU), 5 runs, median LCP under 2500 ms, CLS under 0.05, byte weight under 400 KB. Without compression on the server, take transfer size from `check:budget` and say so.
- Chrome trace at 4x CPU over the hero sequence and a scroll to the footer: no dropped frames from page work, no task over 50 ms after LCP.
- `pnpm --filter @eve/web check:budget` passes.

### Data flow

**Signed-out first visit to `/`.** The server returns `dist/index.html` with the prerendered page. The boot script sets the theme class and `motion-ok` and finds no hint. CSS, two preloaded fonts, the entry, shared and landing chunks download in parallel. The h1 paints from HTML (LCP). main.tsx creates the router, waits for `/` to resolve and renders the identical tree. `LandingPage` starts the session query; the API answers 401; `fetchSession` clears the hint (already absent); nothing visible changes. The frame passes its IO and font checks and plays for 3260 ms; scrolling adds `data-revealed` per section. Nothing is written to the server.

**Signed-in Candidate opens `/`.** The boot script finds the hint and adds `session-pending`, so the prerendered landing is laid out but invisible. The router resolves `/`; `LandingPage` holds a blank background during `GET /v1/session`; the API answers 200; `fetchSession` rewrites the hint; `<Navigate to="/dashboard" replace />` runs. The dashboard chunk loads under the progress bar, `RequireSession` reuses the cached session, and Back skips `/`.

**Candidate on `/about` presses Replay mid-sequence.** The player is `playing`, so it bumps the run id and fades `.hf-body` to 0 over 150 ms while scenes keep running underneath. On fade end it cancels every animation in the frame and recreates the set; the backwards fill shows the start state in the same frame the body returns to opacity 1. Hiding the tab adds the `hidden` reason and pauses every animation where it stands.

### Scalability and constraints

Load is not a concern. The page is static files plus one cookie lookup that returns 401, so 100x visitors cost bandwidth on Caddy and little else. What breaks first:

- The 400 KB first-load cap, with about 22 KB of headroom. The entry chunk (172 KB) eagerly includes the app shell skeleton and everything `RootFallback` and `RequireSession` import. A new heavy import into a shared module fails the landing budget before anything else. The fix is lazy-loading `AppShellSkeleton` out of the entry; it is not needed now, and `check:budget` will say when it is.
- Prerender drift. If `LandingContent` reads `window`, `localStorage` or the query client during render, SSR throws or the client tree differs from the HTML. The parity test catches the second; the build catches the first.
- The hint is per browser. Candidates on many devices hit the accepted one-time gap on each new browser.
- The 2000 ms hold cap. On a very slow API a signed-in Candidate may see the landing page for a moment before the redirect. That is fail-open by choice: a signed-out visitor must never stare at a blank page.

### Hard-to-reverse decisions

- **Public URLs `/` and `/about`, and `/` as indexable.** Once shared in invites and crawled, moving the page means redirects forever. I'm making the call because the PRD fixes both URLs (AC 1.1, 10.4).
- **The canonical origin.** Changing it after search engines index the page costs ranking and leaves stale previews in chat apps. It stays unset until the Candidate picks the domain, which is why it is a build variable and a release gate.
- **The static path mapping (`app.html` fallback).** Any server that falls back to `index.html` instead serves landing meta and indexable HTML for every app path. It's cheap to change but easy to get wrong silently, so QA checks `/dashboard` with `curl`.

Everything else (the hint key, the motion module, the env variable names) is local to `apps/web` and easy to change.

### What this design defers

- Lazy-loading the app shell skeleton out of the entry chunk (only if the budget needs it).
- A `sitemap.xml` and the `Sitemap:` line in `robots.txt`, until the domain exists.
- Per-route social images and prerendering `/privacy` (PRD backlog). `/privacy` stays a session route here.
- Moving dashboard static serving into `apps/api` as ADR 0004 describes. DevOps owns production serving.
- A runtime-configurable operator email. A rebuild is fine for one VPS.
- Any analytics, cookie or third-party script (PRD non-goals).
- The request-access form (see blocker below).

### Risks

| Risk | Likelihood | Mitigation |
|---|---|---|
| The production server falls back to `index.html`, so app routes lose `noindex` and get landing meta | Medium | Contract table above; `curl /dashboard` in QA; DevOps owns the config |
| First load exceeds 400 KB | Low, 22 KB headroom | `check:budget` in CI and in QA |
| Prerender and client DOM differ, so the swap shifts layout | Medium | `LandingContent` is pure; parity test; CLS measured in Lighthouse |
| Signed-in Candidate sees the hero once (no hint yet) | Certain once per browser | Accepted; hint written on first check |
| Bricolage preload (77 KB) competes with the entry chunk on Slow 4G | Medium | The h1 needs it; fallback metrics keep CLS at 0 even if it loses; measure, and drop to a `font-display: optional` variant only if LCP fails |
| Reveal behaviour differs from the design spec (`motion-ready` gate) | Low | Recorded above as a deviation; Designer review confirms |
| EPIC-0002 S14 builds a different public header for `/privacy` | Low | `components/public-header` is designed for reuse; whichever lands second adopts the first |
| `/privacy` wordmark link (AC 10.6) can't ship here | Certain | `/privacy` is still a session page inside `AppShell`; the link lands with EPIC-0002 S14 |

### Slices

One frontend slice, `EPIC-0003-S1`, on `feat/epic-0003-landing`. Order inside it, each step ending green:

1. Routing and hint: `routes.tsx`, `session-hint.ts`, `fetchSession`, sign-out and 401 paths, `landing-route.ts`, route-skeleton change, a placeholder `LandingContent` with only the h1. RTL redirect tests pass.
2. Content: copy module, all sections, public header, footer, access section with `parseOperatorEmail`. Structure and copy tests pass.
3. Motion: `shared/lib/motion`, `hero-scenes.ts`, `use-hero-player.ts`, `use-section-reveal.ts`, CSS tokens. Unit tests pass.
4. Build: boot script, fallback fonts, prerender script and SSR entry, `app.html`, preview plugin, `robots.txt`, `og-image.png`, `check:budget`. Prerender and parity tests pass.
5. QA, Designer review, Security, independent review.

No backend slice. DevOps delivers the static serving contract and the release check for `VITE_PUBLIC_ORIGIN`.

Release stays gated by AC 2.2 (K-INVITE, EPIC-0002 slice C) and PRD open question 4 (domain). Neither blocks build.

### Blockers

**🛑 BLOCKER[product-manager]: request-access form conflicts with the approved PRD.** After the inputs above were fixed, an orchestrator board message (`board_4fda2aef`) reported that the Candidate replaced the `mailto:` line with a "Request access" dialog that POSTs a visitor's email and note to a new public, unauthenticated API endpoint, which emails the Operator through the slice 6 outbox. The approved inputs say the opposite: PRD r1 non-goals ("Self sign-up, a waitlist form, a request-invite form ... Section 6 carries one `mailto:` contact link and nothing else"), AC 1.4 ("No control on the page offers ... a request-invite form"), Open question 1 answered "email link, no waitlist", and the PRD backlog item that defers this form because it "means storing a stranger's email with a retention policy and abuse handling". `access-contact.feature` asserts "the page holds no text input, form or submit control". This brief also said "No backend change".

I have not designed the endpoint. A board message is not an approved PRD, and designing a public write path before PRD, design spec, copy deck and Gherkin agree would hand Backend and Security a contract nobody signed. The architecture above stands as written for the approved `mailto:` scope, and nothing in it blocks a later form: the access section is one component and the page has no other write.

To unblock: the Product Manager issues `prd.r2.md` with the form in scope (AC 1.4, non-goals, Open question 1, retention rule and Privacy page line), then the Designer and Copywriter revise section 6 and the privacy notice slot, the Gherkin writer revises `access-contact.feature`, and the Architect issues `architecture.r1.md` covering the endpoint contract, validation, per-IP and global rate limits, honeypot plus minimum fill time, CSRF for an unauthenticated POST (Origin check and a non-simple content type), storage and retention, the outbox kind and payload, mailer-unconfigured behaviour, the abuse cost ceiling and a backend slice. Security review becomes mandatory for that endpoint.

No other blockers. Board questions 1 to 5 are answered above: prerender `/` and `/about` (no new runtime package, a dev-only capsize package for font metrics); blank or malformed operator email omits the line; `/about` canonical is `/`; `https://eve.example` is the test placeholder and production fails its release check while the origin is unset; fictional frame numbers raise no technical issue.

### TL;DR for downstream agents

The landing page is a lazy route in the existing Vite SPA at `/` and `/about`, outside `RequireSession`, with `/` no longer redirecting inside the guard and 404 unchanged. A second `vite build --ssr` pass prerenders both paths into static HTML that carries the landing meta, the content and two font preloads; every other path gets `app.html` with `noindex`. A head boot script sets the theme, `motion-ok`, and `session-pending` from a `localStorage` hint written by `fetchSession`. Signed-in Candidates see a blank frame, then `/dashboard` by replace, while signed-out visitors get the prerendered page as first paint and LCP. The operator email is the build-time `VITE_OPERATOR_EMAIL`, public, validated, and omitted when blank or malformed. `VITE_PUBLIC_ORIGIN` drives canonical and `og:url`, and stays unset until the domain is chosen. Motion is a WAAPI player in `shared/lib/motion` with an injected `animate` for tests, a pure timeline validator, and no library. The route chunk is about 14 KB against 50 KB, and first load is about 378 KB against 400 KB, enforced by `check:budget`.

- **Frontend Engineer:** keep `LandingContent` pure so SSR and client DOM match; never gate the h1 or subhead on motion.
- **DevOps:** implement the static mapping table (`/` and `/about` to prerendered files, everything else to `app.html`, compression on), and fail the release while `VITE_PUBLIC_ORIGIN` is unset.
- **Security:** the session hint is a UX flag that grants nothing; review the inline boot script under any CSP and the `mailto:` value validation.

The request-access form is blocked on a PRD revision (BLOCKER[product-manager]).
