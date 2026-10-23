# EPIC-0003 design spec r3, addendum: social preview image

Addendum to `design-spec.r3.md`. Every r3 decision stands. This file adds the 1200 × 630 social image (C-LAND-META-IMG) and closes architecture.r1 OPEN-FE-2 ("og-image.png is deferred"). It also replaces architecture.r1 section 5's method ("build `scripts/og-image.html`, screenshot it once with Playwright MCP") and its 60 KB target with the pipeline and the 200 KB limit below.

Inputs: `design-spec.r3.md` (I-HERO, Style decisions), `copy-deck.r3.md` (`landing.meta.og_image_alt`), `design-spec.md` 3.1 (C-LAND-META-IMG, C-LAND-META-IMG-ALT), `architecture.r1.md` sections 5 and 13, `apps/web/src/pages/landing/model/meta.ts`, `apps/web/src/shared/ui/logo.tsx`, `apps/web/src/app/styles/index.css`.

I built a throwaway prototype of this exact spec to check the measurements. It rendered at 87,184 bytes, and the text read cleanly at 600 × 315. The numbers below come from that render, not from estimates.

## Pipeline decision

**Chosen: a committed static PNG, generated once by a committed Node script.** The build does not rasterize anything.

- `apps/web/scripts/og-image/generate.mjs` builds the SVG in memory, outlines the text, rasterizes with `@resvg/resvg-js` and writes `apps/web/public/og-image.png`. It also writes `apps/web/scripts/og-image/og-image.svg` as the reviewable source.
- Run it by hand with `pnpm --filter @eve/web og:image` whenever the headline, wordmark or tokens change. Commit the script, the SVG and the PNG together.
- Vite copies `public/og-image.png` to `dist/` as it does `favicon.svg`. `pnpm build` stays unchanged.
- Dev dependencies, used by the script only: `@resvg/resvg-js` 2.6.2, `fontkit` 2.0.4 (MIT) and `wawoff2` 2.0.1 (MIT). Pin exact versions.

Licence correction: `@resvg/resvg-js` is **MPL-2.0**, not MIT. MPL is file-level copyleft. It only binds us if we ship modified resvg source files, and we ship none of its code: it runs on a developer machine and only the PNG gets committed. Acceptable for a dev-only tool. Record it in the licence notes. The Lucide `BadgeCheck` path used in F3 is ISC, the same as the app's existing icons.

Why this beats rasterizing on every build:

- **Page budget.** Both options cost the page nothing at load: the PNG lives in `public/`, so it never touches the JS route, entry or first-load budgets, and only scrapers fetch it. The difference is build cost. resvg ships a native binary for each platform (3.4 MB here). A build-time step would pull that into every CI, Docker and QA build, and the Alpine/musl image is one more platform to break. Generating once keeps `pnpm build` and `check:budget` exactly as measured.
- **No third-party requests.** The image is served from `VITE_PUBLIC_ORIGIN/og-image.png`, the same origin as the page, so nobody calls an OG-image service or a CDN. The script reads fonts from the local `@fontsource-variable` packages and passes `loadSystemFonts: false`, so it never fetches anything or falls back to a system font. The SVG has no `<text>`, no `<image>` and no external `href`.
- **Determinism.** One committed PNG means every deploy serves the same bytes. Scrapers cache hard, and one stable file is easier to reason about than a rebuilt one.

Rejected: Playwright screenshot of an HTML page (architecture.r1). It works, but the output depends on the browser version and on font hinting, and it needs a browser to run. The SVG route gives exact px control and a diffable source.

## Composition

Canvas 1200 × 630, light theme only. There is no dark variant and no `prefers-color-scheme` handling: scrapers ignore it.

```
0                                  600                               1200
┌──────────────────────────────────────────────────────────────────────┐ 0
│  field: tint→white, cobalt radial upper left, azure radial right     │
│                    ┊          (e) Eve            ┊                   │ 166-206
│                    ┊                             ┊ ╱Confirmed Submission╲ 206-262
│                    ┊      Applies for you.       ┊                   │ 320
│ ╭Strong core Match╮┊      Asks instead           ┊          ✉•       │ 388
│                    ┊      of guessing.           ┊                   │ 456
│                    ┊   square-crop safe area     ┊                   │
└──────────────────────────────────────────────────────────────────────┘ 630
                    285                          915
```

### Layers, back to front

All coordinates are absolute px on the 1200 × 630 canvas. The x values in the text rows are the left edges the prototype measured for centred text; the script computes them from the outlined width (`x = 600 - width / 2`), so they stay exact if the font package changes.

| # | Element | Geometry | Paint |
|---|---|---|---|
| 1 | Field base | rect 0,0 1200 × 630 | Linear, top to bottom: `#f1f6ff` (`--persuade-tint`) at 0, `#ffffff` at 0.92 |
| 2 | Field radial A | Ellipse centre (216, 139), radii 720 × 315 | `#2763d7` (`--primary`) at opacity 0.14, fading to 0 at 70% of the radius. This is r3's `radial-gradient(60% 50% at 18% 22%)` mapped to the canvas |
| 3 | Field radial B | Ellipse centre (1020, 189), radii 600 × 283.5 | `#168dd9` (`--persuade-accent`) at opacity 0.12, fading to 0 at 70%. Maps r3's `50% 45% at 85% 30%` |
| 4 | Wordmark mark | `Logo` path `M3.75 12H20.25A8.25 8.25 0 1 0 17.83 17.83`, scaled 40/24, top-left (541, 166), 40 × 40 | Stroke `#2763d7`, 2.25 in 24-unit space (3.75 px), round caps and joins |
| 5 | Wordmark "Eve" | Left edge 593, baseline 206 (gap 12 after the mark). Whole wordmark is 118 px wide, centred | Bricolage Grotesque 44 px, wght 600, opsz 96, tracking -0.02em, `#13161c` (`--foreground`) |
| 6 | Headline line 1 "Applies for you." | x 387, width 426, baseline 320 | Bricolage 68 px, wght 650, opsz 96, tracking -0.035em, `#13161c` |
| 7 | Headline line 2 "Asks instead" | x 423, width 353, baseline 388 | Same type, `#2347ae` (`--persuade-ink`) |
| 8 | Headline line 3 "of guessing." | x 433, width 334, baseline 456 | Same type, `#2347ae` |
| 9 | F2 Match chip | rect (40, 404) 205 × 48, r 12, rotated 2° about its centre | Fill `#ffffff`, stroke `#e2e5e8` (`--border`) 1.5. Shadow: the same rect offset y +6, `#13161c` at 7% (a flat offset, no blur filter). Meter bars 4 × 8, 4 × 12, 4 × 16 at x +16, +22, +28, bottoms aligned at y +34, r 1, `#2763d7`. Label "Strong core Match" Geist 17 px wght 500, `#13161c`, x +42, baseline y +30 |
| 10 | F3 Confirmed stamp | rect (941, 206) 227 × 56, r 14, rotated -6° about its centre | Fill `#dafbe1` (`--success-muted`). Inner dashed rect inset 5, r 10, stroke `#1f883d` (`--success`) 1.5, dash 4 3. `BadgeCheck` 18 px at (+14, +19), stroke `#1a7f37` (`--success-text`). Label "Confirmed Submission" Geist 16 px wght 600, `#1a7f37`, x +40, baseline y +33 |
| 11 | F4 Envelope | Group at (1036, 414), rotated 4°: body 96 × 66, r 8; flap polyline (8,10) (48,40) (88,10); dot centre (92, 4), r 9 | Body `#ffffff`, stroke `#2763d7` 2, round joins. Dot `#168dd9` with a 3 px `#ffffff` ring |

Headline line break: the page sets the h1 on 2 lines. The image uses 3, splitting line 2 after "instead". At 68 px, "Asks instead of guessing." is 655 px wide, which overflows the 630 px square crop. Three lines keep the whole headline inside the square, at a size that still reads at half scale. The colour split stays on the sentence boundary, as in r3 (line 1 ink, lines 2 and 3 persuade ink).

Fragments: F2, F3 and F4 from I-HERO. F1 (Eligibility) is left out because two text chips on one side crowd the headline. F3 and F4 sit on the right, F2 on the left, so neither side of the canvas is empty. Fragment labels come from `landing.hero.fragment_match` and `landing.hero.fragment_confirmed` (copy-deck.r3). They add no claim: F2 traces to K-MATCH and F3 to K-CONFIRM, the same rows as on the page.

No hero frame, no subhead, no URL text, no button. The scraper card already shows the title, description and domain beside the image, and a fake button invites a click on a static picture.

### Tokens as hex

Converted from the OKLCH values in `index.css` (light) and design-spec.r3 Style decisions, sRGB, rounded:

| Token | OKLCH | Hex |
|---|---|---|
| `--background` | `oklch(1 0 0)` | `#ffffff` |
| `--foreground` | `oklch(0.2 0.012 260)` | `#13161c` |
| `--primary` | `oklch(0.53 0.19 262)` | `#2763d7` |
| `--persuade-ink` | `oklch(0.44 0.17 265)` | `#2347ae` |
| `--persuade-accent` | `oklch(0.62 0.15 245)` | `#168dd9` |
| `--persuade-tint` | `oklch(0.972 0.014 262)` | `#f1f6ff` |
| `--border` | `oklch(0.92 0.005 255)` | `#e2e5e8` |
| `--success` | `oklch(0.552 0.145 148.2)` | `#1f883d` |
| `--success-text` | `oklch(0.524 0.14 148)` | `#1a7f37` |
| `--success-muted` | `oklch(0.957 0.049 151.6)` | `#dafbe1` |

Put these in one `TOKENS` object at the top of `generate.mjs`, with a comment naming each CSS variable, so a token change is a one-line edit followed by a rerun.

Contrast on the field, using r3's measurements: `#13161c` on the field peak is 15.7:1 or more, and `#2347ae` is 7.0:1 or more. `#1a7f37` on `#dafbe1` is 4.56:1, but that label is decorative.

### Font handling

**Outline every glyph. Embed no fonts.**

- Read the self-hosted variable fonts the page already ships: `@fontsource-variable/bricolage-grotesque/files/bricolage-grotesque-latin-standard-normal.woff2` (axes opsz, wght, wdth) and `@fontsource-variable/geist/files/geist-latin-wght-normal.woff2`.
- Decompress WOFF2 to TTF with `wawoff2`. fontkit 2.0.4 can't lay out variable WOFF2 directly (I hit `cmapTable undefined` on `getVariation`), but it works on the decompressed TTF.
- Use `font.getVariation({ wght, opsz, wdth })`, lay out the string, and write each glyph as a `<path>` scaled by `size / unitsPerEm` and flipped on y. Add tracking as `em × size` after each advance. Fontkit applies kerning through `layout()`.
- Bricolage uses opsz 96 (the axis maximum) for display sizes, which matches what the browser picks at 68 px with `font-optical-sizing: auto`.
- Licences: Bricolage and Geist are SIL OFL 1.1. Outlined glyphs inside an image are not a font redistribution, so the OFL allows it.

Why outline: resvg would need font files plus fontconfig matching for `<text>`, which brings back system-font fallback risk. Paths render the same everywhere and make the SVG source self-contained (47 KB).

### Safe areas

- **1.91:1 (full card: X, LinkedIn, Slack, Facebook).** Keep every text element 48 px or more from each edge. The wordmark and headline sit at x 387 to 813 and y 166 to 472. Fragments may come as close as 32 px, since a slight crop or rounded corner only clips decoration.
- **Square (WhatsApp, iMessage thumbnails, some Slack layouts crop to the centre 630 × 630, x 285 to 915).** The whole wordmark and the whole headline must sit inside x 285 to 915, with 40 px or more to spare on each side. The prototype has 102 px. All three fragments sit outside the square and drop out there, which is intended.
- **Vertical centre.** The text block (y 166 to 472, about 306 px tall) is centred on y 319, within 4 px of the canvas centre, so a 1.91:1 letterbox or a short crop never cuts the headline.

## Alt text

`og:image:alt` and `twitter:image:alt` use `landing.meta.og_image_alt` (C-LAND-META-IMG-ALT), already in `model/copy.ts`:

> The Eve wordmark above the line "Applies for you. Asks instead of guessing."

It stays as written. The fragments are decorative and the alt rightly leaves them out. The 3-line break doesn't change the alt, because the sentence is the same.

## Emission

Per architecture.r1 section 5 step 3, already in `landing-head`'s `meta.ts`:

- `og:image` and `twitter:image` (`${origin}/og-image.png`) appear only when `VITE_PUBLIC_ORIGIN` is a valid `https://` origin with no path. When it's unset they are omitted and never point at a placeholder.
- `og:image:alt`, `twitter:image:alt` and `twitter:card summary_large_image` appear in both cases (unchanged).
- Add `og:image:width` `1200`, `og:image:height` `630` and `og:image:type` `image/png`, inside the same origin-gated block. Facebook and LinkedIn then lay out the card on first share without fetching the image first.
- The PNG file ships in `dist/` in every build. Only the tags are gated. With no origin set, nothing references it.

Release checklist item (OPEN-FE-2) becomes: "`public/og-image.png` committed and matches `og-image.svg`; then set `VITE_PUBLIC_ORIGIN`."

## Acceptance checks

Automated, in `apps/web/scripts/og-image/og-image.test.ts` (Vitest, reads committed files, no rasterizer needed in CI):

1. **Dimensions.** The PNG IHDR reports width 1200 and height 630.
2. **File size.** `public/og-image.png` is under 204,800 bytes (200 KB). Prototype: 87,184 bytes. If a token change pushes it over, quantize to an 8-bit palette in the script before raising the limit.
3. **Source hygiene.** `og-image.svg` contains no `<text`, no `<image`, no `href=` and no `http`. Its root has `width="1200" height="630"`.
4. **Freshness.** The script writes the SHA-256 of the SVG into `og-image.svg.sha256`. The test recomputes it, so a hand-edited SVG with a stale PNG fails. Regenerating updates both.
5. **Emission.** Extend `prerender.test.tsx`: with `VITE_PUBLIC_ORIGIN=https://eve.example`, `/` and `/about` carry `og:image`, `twitter:image`, `og:image:width 1200`, `og:image:height 630` and the alt string. Without it, none of the image URL or size tags exist and the alt tags do.

Manual, by the Frontend Engineer when committing and by the Designer in review:

6. **Legible at 600 × 315.** Render at width 600 (the script writes `og-image-600.png` to a temp dir, not to `public/`). The headline renders at 34 px with about 24 px cap height and the wordmark at 22 px. Both must read without zoom. Fragment labels (8 to 9 px at that size) may soften, because they're decorative. The prototype passed.
7. **Square crop.** Crop the centre 630 × 630. The wordmark and all three headline lines must be whole, with no glyph touching the edge.
8. **Visual parity.** Side by side with the r3 hero at 1280, light theme: same field hues, same two-tone split, same fragment styling.

## Open design questions

1. **3-line headline in the image vs 2 lines on the page.** Default: 3 lines, for the square crop (reason above). Candidate may prefer 2 lines at 56 px and accept losing the square.
2. **The architecture.r1 60 KB target.** Replaced by the brief's 200 KB. The field gradient makes 60 KB unreachable without palette quantization, which bands the gradient. Architect to note it in the next revision.

## TL;DR for downstream agents

- Pipeline: `scripts/og-image/generate.mjs` (fontkit + wawoff2 outline the glyphs, `@resvg/resvg-js` rasterizes) runs once by hand and commits `og-image.svg` plus `public/og-image.png`. The build doesn't rasterize. No third-party request, no native binary in CI. resvg-js is MPL-2.0, dev-only.
- Composition at 1200 × 630, light only: r3 hero field (tint base, cobalt and azure radials), wordmark centred at y 166 to 206, headline at Bricolage 68/650 on 3 centred lines (baselines 320, 388, 456; lines 2 and 3 in `#2347ae`), F2 chip left, F3 stamp and F4 envelope right.
- Text stays inside the centre 630 px square with 102 px to spare. Fragments fall outside it on purpose.
- Alt is `landing.meta.og_image_alt`. Image tags, plus new width/height/type tags, appear only with a valid `VITE_PUBLIC_ORIGIN`.
- Checks: 1200 × 630, under 200 KB (prototype 87 KB), SVG has no text or external refs, hash freshness, legible at 600 × 315.

## Orchestrator ruling (2026-10-21 23:02)
The pipeline and limits above are accepted: a committed static PNG, resvg as a dev dependency (MPL-2.0 noted), 3 lines at 68 px, 200 KB limit. The two-line option is a PROPOSAL for the Candidate.
