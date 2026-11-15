# EPIC-0016 · Eve fill popup: implementation brief

One artifact for Flash. It combines the visual system, the fill behaviour, the tests and the acceptance matrix for `apps/extension`. Written by the Sonnet lead (design sub-agent). Merged by the Sonnet lead (§8).

Base: branch `design/extension-popup-brief` is cut from `9cee42fd` (PR #154, `feat/extension-documents`), as instructed. `origin/main` has since moved to `d0cd8929`; `9cee42fd` is its ancestor, so the implementation branch should start from current `origin/main`, not from this brief's branch.

**Reconciled again on 2026-11-15 to the design-blocker rewrite** (PR #155, head `42abaed6`): the copy table (§5), the DOM sketch (§3.1), the view table (§3.2), the live region (§3.2), the sensitive badge (§2.4, now lowercase), the review rows and unanswered rows (§2.4, A2) and the test list (§6.4). Where this file and PR #155 differ after that date, the PR's behaviour is the one that was reviewed; §10 lists what changed and what is still open. The design-blocker numbers `B1–B11` in the PR are a different list from the `B1–B14` background tests here.

## 0. How to read this brief

- **Verified** means read from the repo at `9cee42fd` or measured by script on 2026-11-14. Source files are cited as `file:line`.
- **Approved** means settled by the approved behaviour brief (decisions, exact copy and test IDs). Where this file and that brief differ, the brief wins. §4, §5 and §6 are reconciled to it; the earlier DRAFT and TC-1 notes are gone because it settles them.
- **TC-n** marks something that could not be verified here. Each is listed in §9. Do not treat a TC item as settled; confirm it, or leave the stated default and say so in the PR.
- **DRAFT** is no longer used. The sensitive badge capitalisation it covered was settled by the design review: it stays lowercase `sensitive` (§2.4, §5).

Meaning of the test prefixes used here: **B** = `background.spec.ts`, **P** = `page.spec.ts`, **U** = `popup.spec.ts` (and the asset contract). **G** = the new guardrail spec (§6.5). **A** = extra asset/style tests this file adds (§6.4). **D** = the design-review checks added by the rewrite, in `popup.spec.ts` and `assets.spec.ts` (§6.4).

### Files Flash may touch

| File | Change |
|---|---|
| `apps/extension/src/popup.html` | Markup restructure (§3) |
| `apps/extension/src/popup.css` | **New.** All styling; no inline `<style>` |
| `apps/extension/src/fonts/*` | **New.** Three `.woff2` and two OFL files (§2.2) |
| `apps/extension/src/popup.ts` | Render from `fillRun`; Stop; guards (§3.2, §4) |
| `apps/extension/src/background.ts` | Stepped run, Stop, heartbeat, reconcile (§4) |
| `apps/extension/src/types.d.ts` | `EveFillRun`, `FILL_STOP`, stepped `EvePageApi` (§4.2, §4.8) |
| `apps/extension/src/review.ts` | No change expected |
| `apps/extension/src/page.ts` | Add `begin`, `fillValue`, `attachFile`, `finish`; `fill` kept as their composition (§4.8) |
| `apps/extension/manifest.json` | Only `minimum_chrome_version` if TC-5 confirms |
| `apps/extension/README.md` | Fill lifetime paragraph, fonts and licences |
| `apps/extension/src/*.spec.ts` | §6 |

Not touched: `apps/web`, `apps/api`, `eve-bridge.ts`, `origin.ts`, the permission list. No side panel, no new permissions. `permissions` stays exactly `["activeTab","scripting","storage"]`.

## 1. What changes and why

1. **The popup is not the owner of a fill any more.** Today `FILL_APPLY` is one awaited message (`popup.ts:200`, `background.ts:275`). If the popup closes (it does when focus leaves it), the result is lost while the fill keeps running (README, "Connect and fill"). The background now steps the page one item at a time and writes run state to `chrome.storage.session`; the popup only renders that state, on open and whenever it changes. The page sends no messages.
2. **The Candidate can stop a fill.** Stop abandons the in-flight download, keeps what is already filled and never submits. Values now go before documents.
3. **The popup is restyled** onto Eve's system (`DESIGN.md`): bundled Geist and Bricolage, the app's OKLCH tokens, hairline rows, one filled cobalt primary per view. Today it is system-ui with hard-coded hex colours (`popup.html:6-9`, `#6b6b6b`, `#fde7e7`) and a boxed, inner-scrolling list (`popup.html:62-69`).

Out of scope, on purpose: restoring a half-finished review after the popup closes (reopening shows idle; **Review again**), any change to what is filled or when, any change to the bridge, a toolbar icon. (Collapsing the address form when connected was out of scope here and was brought in by the design review: see §3.1 and §10.)

## 2. Visual system

### 2.1 Tokens

`popup.css` declares tokens on `:root` for light and re-declares them under `@media (prefers-color-scheme: dark)`. The extension has no theme toggle, so the OS decides (the app's `.dark` class is not used here). Values are copied from `apps/web/src/app/styles/index.css` (`:root` at lines 63-143, `.dark` at 145-193); **do not retune them**. A1 compares them to the app file so they cannot drift.

| Token | Light | Dark | Used for |
|---|---|---|---|
| `--background` | `oklch(1 0 0)` | `oklch(0.175 0.008 260)` | page, input and sticky-bar ground |
| `--foreground` | `oklch(0.2 0.012 260)` | `oklch(0.95 0.004 255)` | body text, values, status text |
| `--muted` | `oklch(0.967 0.004 255)` | `oklch(0.24 0.009 260)` | status panel ground, sensitive badge ground |
| `--muted-foreground` | `oklch(0.5 0.014 258)` | `oklch(0.71 0.012 258)` | labels, secondary text, neutral icons |
| `--accent` | `oklch(0.955 0.006 255)` | `oklch(0.26 0.01 260)` | outline-button hover ground |
| `--primary` | `oklch(0.53 0.19 262)` | `oklch(0.68 0.16 262)` | the one filled button |
| `--primary-foreground` | `oklch(0.99 0.004 260)` | `oklch(0.16 0.02 262)` | text on it |
| `--ring` | `oklch(0.53 0.19 262)` | `oklch(0.68 0.16 262)` | focus ring |
| `--border` | `oklch(0.92 0.005 255)` | `oklch(0.95 0.01 255 / 9%)` | hairlines (decorative) |
| `--success-text` | `oklch(0.524 0.14 148)` | `oklch(0.695 0.181 145.6)` | success icon |
| `--warning-text` | `oklch(0.5 0.12 65)` | `oklch(0.8 0.13 80)` | needs-you icon |
| `--destructive-text` | `oklch(0.557 0.206 24.6)` | `oklch(0.665 0.205 27)` | failed icon |
| `--field-edge` | `oklch(0.64 0.014 258)` | `oklch(0.54 0.012 258)` | **popup-local**: input and outline-button edge |
| `--radius` | `0.625rem` | same | controls 10px; panels use `calc(var(--radius) + 2px)` = 12px |

Not used here, so not declared: `--info*`, `*-muted` tinted grounds, `--destructive`/`--success` fills. There are no tinted status grounds and no filled status colours (the old red `#fde7e7` badge goes).

**Why `--field-edge` exists.** The app's `--input` is 1.39:1 (light) and 1.47:1 (dark) against the ground, below the 3:1 that WCAG 1.4.11 asks of a control's boundary. The popup has a real text input and outline buttons, so it uses its own edge. This is a popup-local token, not a change to the app.

`@media (prefers-contrast: more)`: mirror the app's block (`index.css:340-351`): `--border` light `oklch(0.7 0.012 258)` / dark `oklch(0.95 0.01 255 / 30%)`, `--muted-foreground` light `oklch(0.38 0.014 258)` / dark `oklch(0.83 0.01 255)`. `--field-edge` under more-contrast: reuse the same value as the overridden `--muted-foreground` (TC-8; not measured).

### 2.2 Fonts (bundled, not fetched)

The extension has no bundler (`apps/extension/package.json`: `build` is `tsc`), and `@fontsource-variable/*` is a dependency of `apps/web` only. So the font files are **copied into the repo as assets**, not imported.

| Face | File (copy from `apps/web/node_modules/@fontsource-variable/<pkg>/files/`) | Bytes | Weight axis | Role |
|---|---|---|---|---|
| Geist | `geist-latin-wght-normal.woff2` | 29,400 | 100 900 | all UI text |
| Geist | `geist-latin-ext-wght-normal.woff2` | 16,512 | 100 900 | lazy: only when a label or value needs Latin Extended (names like "Łukasz") |
| Bricolage Grotesque | `bricolage-grotesque-latin-opsz-normal.woff2` | 76,888 | 200 800 + opsz | the 20px title only |

Versions: both packages are `5.3.0`. The web app imports `@fontsource-variable/geist` and `@fontsource-variable/bricolage-grotesque/opsz.css` (`apps/web/src/app/main.tsx:3-4`), so the popup uses the same opsz file for the title. Other scripts (Cyrillic, Greek, Vietnamese) are not bundled; those glyphs fall back to the system stack (a deliberate size choice).

Destination `apps/extension/src/fonts/`, next to `popup.html` (the manifest's `default_popup` is `src/popup.html`; the page references its own folder, no `web_accessible_resources` needed).

`@font-face` (one block per file, copied from the fontsource CSS, with `font-display` changed):

```css
@font-face {
  font-family: "Geist Variable";
  font-style: normal;
  font-display: block;          /* required: no fallback-font flash in a 360px popup */
  font-weight: 100 900;
  src: url("fonts/geist-latin-wght-normal.woff2") format("woff2-variations");
  unicode-range: U+0000-00FF,U+0131,U+0152-0153,U+02BB-02BC,U+02C6,U+02DA,U+02DC,U+0304,U+0308,U+0329,U+2000-206F,U+20AC,U+2122,U+2191,U+2193,U+2212,U+2215,U+FEFF,U+FFFD;
}
/* + Geist latin-ext: copy its unicode-range from geist/index.css */
/* + "Bricolage Grotesque Variable", weight 200 800, latin-opsz file, same latin unicode-range */
```

Family names match the app (`--font-geist`, `--font-bricolage` at `index.css:64-65`):

```css
--font-sans: "Geist Variable", ui-sans-serif, system-ui, sans-serif;
--font-display: "Bricolage Grotesque Variable", "Geist Variable", ui-sans-serif, system-ui, sans-serif;
```

`body { font-family: var(--font-sans); font-feature-settings: "ss01", "cv11"; text-rendering: optimizeLegibility; -webkit-font-smoothing: antialiased }` (parity with `index.css:210-216`).

**Preload** in `popup.html` `<head>`, for the two above-the-fold latin files only (`crossorigin` is required on a font preload even for same-origin):

```html
<link rel="preload" href="fonts/geist-latin-wght-normal.woff2" as="font" type="font/woff2" crossorigin>
<link rel="preload" href="fonts/bricolage-grotesque-latin-opsz-normal.woff2" as="font" type="font/woff2" crossorigin>
<link rel="stylesheet" href="popup.css">
```

Whether the preload measurably removes the block period in an extension popup is **TC-3**; keep it either way (cheap, and the contact sheet in §7 will show first paint).

**Licences.** Both faces are SIL OFL 1.1 (`license` field of each package's `package.json`; the `LICENSE` file of each is the OFL text with its copyright line: "Copyright 2024 The Geist Project Authors (https://github.com/vercel/geist-font)" and "Copyright 2022 The Bricolage Grotesque Project Authors (https://github.com/ateliertriay/bricolage)"). Ship the two `LICENSE` files unmodified as `fonts/OFL-Geist.txt` and `fonts/OFL-Bricolage-Grotesque.txt`, and add a README line naming both faces, the version and the licence. Neither header declares a Reserved Font Name (only the standard definition at line 33 of each file); the files are redistributed as fontsource produced them, unmodified by us. A legal read on fontsource-subset redistribution is **TC-4**.

### 2.3 Type and space

Sizes are written in `rem` (root 16px) so browser font-size settings scale them; the px values are the 100% result.

| Role | Face | Size / leading | Weight | Notes |
|---|---|---|---|---|
| Title `h1` "Eve fill" | Bricolage | 20px / 1.2 | 600, `-0.02em` | `font-optical-sizing: auto`; `text-wrap: balance` |
| Section title `h2` | Geist | 15px / 1.4 | 600, `-0.01em` | "Review" |
| Body, values, status text | Geist | 14px / 1.5 | 400 | |
| Secondary, safety notes, note | Geist | 13px / 1.45 | 400 (note: 600) | notes use `--foreground`; helper text `--muted-foreground` |
| Row label, field label, badge, step counter, footer limits | Geist | **12.5px** | 500 | muted; this is the floor, nothing is smaller |

Counts ("Step 2 of 3", "Filled 4 of 5 fields") use `font-variant-numeric: tabular-nums`. A test (A1) fails on any computed font-size below 12.5px (0.78125rem).

Layout constants:

- Popup width: `body { width: min(360px, 100vw); min-width: 0 }`. Horizontal gutter **16px** on every block. 14px body. No horizontal scroll at 320px viewport (§7).
- Vertical rhythm: header padding 16px 16px 12px; between sections 16px with one hairline (`1px solid var(--border)`) between them. DESIGN.md says 28px between sections in the app; the popup tightens to 16px because Chrome caps a popup at 600px tall (TC-2, TC-12). Rows: 12px vertical padding, hairline between rows, **no outer border, no inner scroll**.
- Radius: controls 10px, status panel 12px, badge full.
- Elevation: none. The sticky bar separates with a hairline, not a shadow.
- `html { color-scheme: light dark; scroll-padding-bottom: 5rem }` so a focused control is never hidden under the sticky bar (WCAG 2.4.11; `5rem` covers a one-line bar, re-check at 200% text, TC-12).

### 2.4 Components

**Buttons** (`<button>`, never `<a>`): min-height 40px, padding 0 16px, radius 10px, 14px / 500, text may wrap (no fixed height, no `white-space: nowrap`).
- *Primary (filled)*: `background: var(--primary); color: var(--primary-foreground); border: 1px solid transparent`. Cobalt text contrast 5.31:1 light, 6.64:1 dark. The transparent edge keeps the box the same size as an outline button and gives forced-colours mode a border to recolour.
- *Outline*: `background: transparent; border: 1px solid var(--field-edge); color: var(--foreground)`; hover `background: var(--accent)`.
- **`#fill` has no style of its own.** It takes `.btn-primary` or `.btn-outline` from script and is never listed in the `.btn-outline` selector or its `:hover` (an id selector there outranks `.btn-primary` and turned the one filled button into an outline). D1 scans for it.
- `button { appearance: none }` is declared once on the base rule, as a defensive reset. It changes no rendering in the harness Chromium (§10).
- *Link button* `.btn-link` (the connection line's Change/Cancel): no box, no border, underlined, inherits size. *Reveal button* `.btn-reveal` (Show/Hide on a sensitive row): muted, underlined, 12.5px, under the value it reveals. Neither is ever filled.
- `[hidden] { display: none !important }`: a hidden panel stays hidden even where a rule gives it `display: flex` (D2).
- Press: `transform: scale(0.97)`, 75ms in, 150ms out, `cubic-bezier(0.25, 1, 0.5, 1)` (DESIGN.md Motion), declared under `prefers-reduced-motion: no-preference` only (see Reduced motion).
- Disabled (`:disabled` and `[aria-disabled="true"]`): `opacity: 0.5; cursor: default` (exempt from contrast, still readable).
- **One filled primary per view** (the view table in §3.2 names it). Everything else is outline.

**Focus** (every interactive element, including the input): `:focus-visible { outline: 2px solid var(--ring); outline-offset: 2px }`. Use `outline`, not `box-shadow`, so it survives Windows forced-colors mode. Never `outline: none` without this replacement. The ring is 5.47:1 / 6.48:1 on the ground.

**Input** `#origin`: min-height 40px, `border: 1px solid var(--field-edge)`, radius 10px, background `--background`, 14px, placeholder `--muted-foreground`. Label above it, 12.5px / 500 muted.

**Status panel** `#status`: flex, gap 12px, padding 12px, `background: var(--muted)`, radius 12px. **It is not a live region** (no `role`, no `aria-live`, nothing sets `aria-busy`): its text changes on every item, so announcements go through the separate `#announce` region (§3.2). Left a `1rem` inline SVG (`aria-hidden="true"`, `stroke: currentColor`, 1.5px, `flex: none`, `0.125rem` top nudge; sized in `rem` so it follows the font setting, D11), right the text in `--foreground`, and for a terminal run a muted `#status-sub` line (`${company} · ${roleTitle}`, 12.5px). **Tone is on the icon only; the text is never coloured.** Meaning is carried by the words, never by colour alone. While a run is active, `#progress-block` (`#progress-text` and a `<progress>`) sits under the panel (§3.2).

**Result rows** `#result-lines` sit **outside** the panel, under it, one `<li>` per thing: `<svg class="row-icon" aria-hidden="true">` (`1rem`, muted) and a `<span>` of text in `--foreground`, a hairline between rows, no coloured text. **A row icon must paint the same way the panel icon does**: the `<svg>` carries `fill="none" stroke="currentColor"` and the 1.5px round stroke (inline attributes or one `.row-icon` rule), because the sprite symbols draw nothing of their own and the SVG default is a solid black fill. The first shipped rewrite missed this; §10 has it as open and D6 must assert a computed `fill: none` on `.row-icon`.

| State | Icon | Icon colour |
|---|---|---|
| Idle hint, planning, filling, stopping, other tab | info-circle / spinner arc | `--muted-foreground` |
| Done, all clean | check-circle | `--success-text` |
| Done with notes (failed document, mismatch, unanswered) | alert-triangle | `--warning-text` |
| Stopped (the Candidate's own choice) | stop-circle | `--muted-foreground` |
| Failed, error (including interrupted, timeout, tab closed) | x-circle | `--destructive-text` |

Cobalt is **not** used for any status icon (DESIGN.md: cobalt is the primary action, focus and active navigation only). Spinner rotation `animation: spin 900ms linear infinite`; it is declared only under `prefers-reduced-motion: no-preference`, so under reduced motion it is a static arc.

**Review rows** (`#review-values li`): stacked, label over value, no box.
```
First name                      ← 12.5px / 500, --muted-foreground  (+ badge inline when sensitive)
Ada                             ← 14px, --foreground, overflow-wrap: anywhere, white-space: pre-wrap
────────────────────────────    ← hairline, 12px padding above and below, none after the last row
```
Values are shown in full: **no line clamp, no `max-height`, no `overflow`** on the list. The Candidate is approving each value; truncating one defeats the review. The popup scrolls as a page and the sticky bar stays reachable (fixture F5 in §7 proves it with an 800-character answer). Document rows use the same markup; the value is the existing sentence (§5).

**Sensitive badge** (`.sensitive`): quiet. 12.5px / 500, `--muted-foreground` on `--muted`, padding 0 8px, full radius, text **`sensitive` (lowercase, as it was before this epic; settled by the design review)**. No red, no icon; the word is the signal. 5.45:1 / 6.39:1. The value is masked with `maskedValue` and the row gets a native **Show / Hide** button (`aria-label` `Show value for ${label}` / `Hide value for ${label}`). The mask is `aria-hidden`; the real value is **not in the DOM until Show** is pressed; a re-render (Review again) puts the mask back.

**Review rows, in order:** values, then documents, then each unanswered field as a row whose value reads `No approved answer`. There is no separate unanswered paragraph (`#review-unanswered` is gone).

**Safety notes sit above the list**, between the review summary and the rows, in this order: the upload note (only when the plan has a document), then the page-can-read note. Both are 13px `--foreground`, no box, no icon, one hairline below the pair. Both strings are existing and unchanged (§5).

**Sticky apply bar** `#bar`: `position: sticky; bottom: 0; padding: 12px 16px calc(12px + env(safe-area-inset-bottom)); background: var(--background); border-top: 1px solid var(--border)`. It holds exactly one full-width button at a time: `#apply` (primary) in review, `#stop` (outline) while a run is active. It is `hidden` otherwise. `@media (max-height: 480px) { #bar { position: static } }`: at 200% browser zoom a 600px popup is about 300 CSS px tall and a sticky bar would take a third of it (TC-2).

**Reduced motion**: every `transition` and `animation` (spinner, button press scale, hover ground) is declared **inside** `@media (prefers-reduced-motion: no-preference)`, never outside it, so reduced motion is the default rendering (U11):
```css
@media (prefers-reduced-motion: no-preference) {
  button { transition: background-color 150ms cubic-bezier(0.25, 1, 0.5, 1), transform 150ms cubic-bezier(0.25, 1, 0.5, 1) }
  button:active { transform: scale(0.97); transition-duration: 75ms }
  .spinner { animation: spin 900ms linear infinite }
}
```
No `!important` reset is needed.

**Forced colours** (`@media (forced-colors: active)`, B9): `progress` border and its track border `ButtonText`, track `Canvas`, value `Highlight` with `forced-color-adjust: none` (also `::-moz-progress-bar`); disabled buttons (`:disabled`, `[aria-disabled="true"]`) take `opacity: 1` and `color: GrayText`, since the system already greys them. The focus ring stays an `outline` so it survives (§2.4 Focus).

**200% text.** Because sizes are in `rem` and nothing has a fixed height, setting the root font-size to 200% must not clip or overlap: labels and values wrap (`overflow-wrap: anywhere`), the status panel grows, buttons wrap their text, the stacked rows never need a second column.

### 2.5 Measured contrast

Measured 2026-11-14 with a standalone script (OKLCH to linear sRGB by Ottosson's matrices, channels clamped to gamut, WCAG 2.x relative luminance). Dark `--*-muted` and `--border` alpha were composited onto the stated ground. Hex is the rounded sRGB result for reference only; the tokens above are the source.

Text (needs 4.5:1):

| Pair | Light | Dark |
|---|---|---|
| `--foreground` on `--background` | 18.10 | 16.39 |
| `--muted-foreground` on `--background` (labels, helper, placeholder) | 6.00 | 7.37 |
| `--foreground` on `--muted` (status text) | 16.46 | 14.22 |
| `--muted-foreground` on `--muted` (badge) | 5.45 | 6.39 |
| `--primary-foreground` on `--primary` (filled button) | 5.31 | 6.64 |

Non-text (needs 3:1):

| Pair | Light | Dark |
|---|---|---|
| `--ring` on `--background` | 5.47 | 6.48 |
| `--field-edge` on `--background` (input, outline button) | 3.36 | 3.75 |
| `--success-text` icon on `--muted` | 4.62 | 6.47 |
| `--warning-text` icon on `--muted` | 5.62 | 8.70 |
| `--destructive-text` icon on `--muted` | 4.76 | 4.90 |
| `--muted-foreground` icon on `--muted` | 5.45 | 6.39 |

Findings to keep in mind:
- App `--input` on `--background`: **1.39 light / 1.47 dark. Fails 3:1.** Hence `--field-edge`.
- `--border` hairline on `--background`: 1.27 light / 1.23 dark. Decorative separators only, never a control edge and never the only cue (the labels carry the structure).
- Every pair above passes; the tightest text pair is the filled button at 5.31:1.

A1 recomputes this table from `popup.css` and fails under 4.5 (text) or 3 (non-text).

## 3. Structure and views

### 3.1 DOM order (top to bottom)

Ids kept: `origin`, `connect`, `fill`, `apply`, `review`, `review-summary`, `review-values`, `upload-note`, `status`, `connection`. Ids added: `bar`, `stop`, `page-note`, `progress-block`, `progress`, `progress-text`, `connection-text`, `change`, `address-block`, `actions`, `status-icon`, `status-text`, `status-sub`, `result-lines`, `limits`, `announce`. **Id removed: `review-unanswered`.** Existing tests select by these ids.

```
header           h1 "Eve fill"
                 p#connection   span#connection-text · button#change.btn-link (hidden until an address is saved)
section#address-block.connect   label[for=origin] · .row (input#origin + button#connect)
                                 ← open when not connected or while Change is on; collapsed when connected; hidden during a run
div#actions.actions             button#fill ("Review values" / "Review again")  ← hidden during a run
div#status       svg#status-icon + div.status-body (p#status-text, p#status-sub)  ← no role, no aria-live
ul#result-lines  li (svg.row-icon + span)…                                       ← OUTSIDE #status, under it; terminal runs only
div#progress-block   p#progress-text "2 of 7 done"  ·  progress#progress        ← active, stopping and other-tab runs; not live
section#review   h2 "Review" · p#review-summary · p#upload-note · p#page-note
                 ul#review-values (values, then documents, then unanswered rows)
footer           p.note · p#limits.limits                                       ← #limits hidden outside a decision (§3.2)
div#bar          button#apply | button#stop                                     ← sticky
p#announce.sr-only  role=status aria-live=polite                                ← the only live region; clipped, never display:none
```

**Connection line.** Not connected: `Not connected to Eve.` and the address block open, Connect filled. Connected: one line `Connected to ${origin} ·` followed by the **Change** button (`aria-label="Change Eve address"`); the address block is collapsed. Change toggles to **Cancel**, opens the block and moves focus to `#origin`; Connect or Cancel collapses it. While editing, Connect is the one filled primary and Review is outline. During active, stopping and other-tab runs the Change button, the address block and `.actions` are hidden (Review stays visible and disabled while planning). The old `Eve is connected.` panel is gone: the connection line already says it, and `#announce` says `Eve is connected.` for a screen reader.

`#upload-note` and `#page-note` sit above `#review-values` (today the page note sits under the button, `popup.html:121-123`).

### 3.2 View table (what shows, which button is the one filled primary)

`run` below is the stored `fillRun` for the active tab (§4.2). Statuses are `filling | stopping | done | stopped | failed`.

| View | `#fill` | `#apply` / `#stop` in the bar | Status panel | Filled primary |
|---|---|---|---|---|
| V0 Not connected | "Review values", disabled | bar hidden | panel hidden; `Not connected to Eve.` in the connection line, address block open | `#connect` |
| V1 Connected, idle | "Review values", enabled | hidden | empty (panel hidden); address block collapsed behind Change; limits shown | `#fill` |
| V2 Planning | disabled | hidden | "Reading this page and asking Eve…" spinner; limits hidden | none |
| V3 Review ready | "Review again", outline | `#apply` "Fill these values (n)" / "Fill these values and documents (n)" | `Check the list, then press "${the apply label}". Nothing has been filled yet.` (quotes the real label) | `#apply` |
| V4 Review empty | "Review again" | hidden | "Eve has no values for this form. Answer the outlined fields on the page." | none (`#fill` is outline here) |
| V5 Filling, before the first item | disabled | `#stop` "Stop" | "Filling the values you reviewed…"; counter `0 of ${total} done`, `<progress value=0 max=total>`; limits hidden | none |
| V6 Filling a value | disabled | `#stop` | `Filling: ${label}`; counter `${completed} of ${total} done`, `<progress value=completed max=total>` | none |
| V7 Filling a document | disabled | `#stop` | `Attaching: Resume` / `Attaching: Cover letter`; same counter and `<progress>` | none |
| V8 Stopping | disabled | `#stop`, label "Stopping…", `aria-disabled="true"` | "Stopping…" (counter and progress stay) | none |
| V9 Done, clean | "Review values" | hidden | headline `Filled ${n} of ${total}.`, sub line `${company} · ${roleTitle}`, no rows; check icon | `#fill` |
| V10 Done with notes | "Review values" | hidden | same headline plus ` 1 thing needs you.` / ` ${N} things need you.`; one row per thing under it (unanswered, mismatched, each failed document); alert icon on the panel | `#fill` |
| V11 Stopped | "Review values" | hidden | stopped headline, sub line, then the stopped rows (§5) | `#fill` |
| V12 Failed / error | "Review values" | hidden | the error sentence as the headline, sub line when Eve matched an application (§5, includes the interrupted, timeout, tab-closed and page-changed cases) | `#fill` |
| V13 Run in another tab | "Review values", disabled | `#stop` enabled, reads `Stop the other tab's fill` | `Filling ${company} · ${roleTitle} in another tab.` (empty parts dropped; both empty → `Filling your Eve application in another tab.`); `Stopping the fill in another tab…` once stopping; counter as V6 | none |

`#limits` (the long "what Eve will and will not do" paragraph) belongs to a decision: it shows in V0, V1, V3, V4 and a notice, and is hidden in V2, V5–V8, V9–V12 and V13. `.note` ("Review, then click the employer's Submit yourself.") shows everywhere.

The item line names the item in progress and nothing else; **the counter counts what is done** (`completed`), never the item in flight, so the text can no longer say "3 of 7" while the bar is at 2. U1 pins `Filling: First name`, `2 of 7 done` and `<progress value=2 max=7>`.

Rules:
- At most one filled button on screen in every view (the contact sheet and the checklist in §7 assert it for V0–V13).
- While a run is active, the Change button, the address block and `.actions` are hidden (there is no address to edit mid-run). This replaces the earlier "address block stays usable for text entry" rule.
- **The popup renders a run only if `run.tabId` equals the active tab's id.** A `filling`/`stopping` run on another tab shows V13 with Stop enabled (it sends `FILL_STOP`, which stops the run wherever it is). A terminal run for another tab stays hidden: the popup is idle (V1).
- **A `filling` run whose `updatedAt` is older than 60 s renders as interrupted (V12, interrupted copy) and the popup sends `FILL_STOP` once** to let the worker settle the record (§4.3).
- **Item label:** value labels are truncated to 40 characters followed by `…`; an empty label renders as `a field`. Labels come from the plan, never from the page after the fact (B2).
- **`<progress>`:** `<progress id="progress" value=completed max=total>`, 6px high, radius full, `appearance: none`; track `--muted`, fill `--muted-foreground` (measured 5.45:1 light / 6.39:1 dark, §2.5). It is not cobalt. It has an accessible name via `aria-labelledby="progress-text"`. `#progress-text` always reads `${completed} of ${total} done`, is updated for every item and is **not** a live region.

**Stop control.** `#stop` is a `<button>` labelled "Stop" with `aria-label="Stop filling"`.
1. **Focus moves to `#stop` when a run starts** (after the `FILL_APPLY` ack), and back to `#fill` when the run reaches a terminal state. Focus is never dropped to `<body>`.
2. **Arming window:** for 700 ms after `#stop` is shown it carries `aria-disabled="true"` (not the `disabled` attribute, so it keeps focus). A click or activation inside the window is ignored. This protects the Candidate's second click on the former Fill button.
3. Ignore `event.detail > 1` (a double click's second click) and a repeated `keydown` (`event.repeat`) on Enter or Space.
4. One accepted click sends exactly one `FILL_STOP`, changes the label to "Stopping…" and sets `aria-disabled="true"` (still focusable). A later click sends nothing.
5. `[aria-disabled="true"]` is styled like `:disabled` (opacity 0.5, `cursor: default`).

**Announcements.** One live region, `#announce` (`role="status" aria-live="polite"`, class `sr-only`: clipped, not `display:none`, which would silence it). The visible `#status` text updates on every render and is not a live region; nothing sets `aria-busy`. `#announce` is written only when its words change and: the first item of a run, every document step, every item where the item number is a multiple of 5, and each non-item status (planning, review, refusal, stopping, interrupted, other tab) and each terminal state, which go through at once. Item announcements are throttled to one per 2 s; a terminal state always lands. So seven fast items announce at most twice (U7).

## 4. Fill behaviour

### 4.1 Model

`FILL_PLAN` is unchanged in what it does (read the page, ask Eve, store the plan in `chrome.storage.session` under `fillPlan`, type nothing).

**The background steps the page one item at a time. The page sends no messages; there is no content-script-to-background route.** The background calls the injected page API (§4.8) through `chrome.scripting.executeScript`, once per call, in this order:

1. `begin()`: arm the page for a run (resets the per-run state the page keeps).
2. `fillValue(value)` once per approved value, in plan order.
3. For each approved document, in plan order: **download** the PDF through the Eve tab's bridge, **then** `attachFile(document)` with the result.
4. `finish()`: recompute the unanswered/required outlines and return the counts the summary needs.

**Values first.** This replaces today's order, which downloads every document and then fills everything in one page call (`background.ts:297-321`). Values go first so that Stop at any later point leaves them in place. A failed download is still recorded as a reason and never stops the next item (`background.ts:214-222`, mapping unchanged).

`total = approved values + approved documents`. `completed` counts items finished. A document item is finished when its attach call returns, or when its download failed and was recorded.

**Stop granularity.** Between items, plus a download in flight. A value that is already being set finishes and counts. Stop abandons a download in flight: the promise cannot be cancelled, so its answer is ignored; the bytes are discarded, `attachFile` is never called, and no write is made after the terminal write.

`FILL_APPLY` returns `{ok:true, runId}` immediately; the run continues in the worker.

### 4.2 Run state

Stored in `chrome.storage.session` under **`fillRun`**. The popup is a view of it.

```ts
type EveFillRunStatus = "filling" | "stopping" | "done" | "stopped" | "failed"

interface EveFillRun {
  id: string                    // crypto.randomUUID()
  status: EveFillRunStatus
  tabId: number                 // the employer tab
  url: string                   // the planned URL
  application: EveFillApplication
  total: number                 // values + documents
  completed: number
  current: { index: number; kind: "value" | EveDocumentKind; label: string } | null   // null once terminal; label comes from the plan
  summary: EveFillRunSummary | null   // set on done/stopped/failed with what had happened by then
  error: string | null          // one sentence, set on failed
  startedAt: number
  updatedAt: number             // Date.now(); written by every step and by the 20 s heartbeat
}

/** Same numbers as today's EveFillSummary, without the ok/application wrapper. */
interface EveFillRunSummary {
  fields: number; filled: number; documents: number; attached: number
  unanswered: number; mismatched: string[]; failures: EveDocumentFailure[]
}

type EveFillStartRequest = { type: "FILL_APPLY"; refs: string[] }   // existing; the response changes to { ok: true; runId: string } | { ok: false; error: string }
type EveFillStopRequest  = { type: "FILL_STOP" }                    // no runId
// EveExtensionRequest = FILL_PLAN | FILL_APPLY | FILL_STOP
```

Remove `EveFillSummary` (nothing returns it any more). `EveFillPlanSummary`, `EveStoredFillPlan` and the document types stay.

**`fillRun` never contains** a field value or any bytes. It carries a field label (`current.label`) and the planned URL, both from the reviewed plan. B2 pins that labels come from the plan; a fixture sentinel in a value or in file bytes must not appear in the serialised record.

### 4.3 Message table

`FILL_PLAN`, `FILL_APPLY` and `FILL_STOP` keep the existing sender guard (`background.ts:35`: same extension id, no `sender.tab`, `sender.url === POPUP_URL`); anything else is ignored (B12 covers `FILL_STOP`).

| Message | When the popup sends it | Background does | Response |
|---|---|---|---|
| `FILL_PLAN` | Review values / Review again | Refuse if a run is `filling` or `stopping`. Otherwise as today | `EveFillPlanSummary`, or `{ok:false, error:"A fill is already running."}` |
| `FILL_APPLY {refs}` | Fill these values… | Synchronously claim the start, **remove `fillPlan` at the start**, validate plan, tab URL and refs as today, write `fillRun{status:"filling"}`, start the stepper **without awaiting it** | `{ok:true, runId}` or `{ok:false, error}` |
| `FILL_STOP` | Stop; or once for a stale `filling` run (§3.2) | If a run is `filling`: write `stopping`. If already `stopping`: no-op. If a persisted `filling` run has no active loop in this worker: finalise it `failed` (interrupted). If there is no run: nothing | `{ok:true}` always. **Idempotent.** |

`FILL_APPLY` errors keep today's sentences: "No reviewed values were approved. Nothing was filled." and "The page changed. Review the values again." (`background.ts:282,292`). **Because the plan is removed at apply start, a second `FILL_APPLY` after a start gets "The review expired. Review the values again."** (B11); a second `FILL_APPLY` while the first claim is still being written gets "A fill is already running." (B4).

There is no `FILL_STATE` message: on open the popup reads `fillRun` from `chrome.storage.session` directly and subscribes to `onChanged`. Reconcile (§4.6) runs on worker start; to make it run, the popup opening alone is not relied on (see TC-6).

### 4.4 Run state machine

```
            FILL_APPLY ok
 (none) ───────────────────► filling ──all items done──► done
                              │   │
              FILL_STOP       │   ├─ tab URL changed ───────────────► failed (page changed)
                              │   ├─ executeScript throws ──────────► failed (tab closed)
                              │   ├─ 5 min cap ─────────────────────► failed (timeout)
                              ▼   └─ worker restarted / stale ──────► failed (interrupted)
                          stopping ──current item ends / download abandoned──► stopped
```

Before **every** item the stepper: (1) re-reads `fillRun` and, if it is `stopping`, finalises `stopped` and returns; (2) checks the tab still has the planned URL (`requestUrlOf(tab.url) === run.url`), else finalises `failed` with the page-changed copy, writes no further item and **does not call `finish()`** (B9).

A document item: `bridgeTab()` once per run (cached), then `download`. **When the download returns, check for `stopping` again before attaching.** If stopping: drop the result (a local variable; no byte is stored anywhere), do not call `attachFile`, and finalise `stopped` (B6). Stop while a download is pending ends the run **without waiting** for the download; when the download later resolves, nothing is written.

**Terminal write:** set `status`, `current: null`, `summary`, `error`, `updatedAt`; remove `fillPlan` if still present. Keep `fillRun` so a reopened popup shows the result. After a terminal write the stepper never writes again. The `finish()` call runs once on the normal path and on a user Stop that ends between items (B5); it does not run on `failed` from a page change (B9) or a tab close.

**Stop semantics, exact:** values already set and files already attached **stay on the page** (no undo, no clearing); nothing is submitted, ever; no further item runs; the in-flight download is abandoned; counts in the result are what had been done at that point.

**Timers.**
- **Heartbeat every 20 s** writes `updatedAt` while `filling` or `stopping` (B13).
- **5 min cap** from `startedAt`: the run is failed with the timeout copy (B13).
- A `filling` run whose `updatedAt` is older than 60 s is treated by the popup as interrupted (§3.2).

### 4.5 Double-click and race guards

1. **Popup**: the click handler sets a local `busy` flag and disables `#apply` (and `#fill`) **synchronously, before any `await`**, and returns early if `busy`. Two clicks in one tick send one `FILL_APPLY` (U8). `#stop` follows the arming and `event.detail`/repeat rules in §3.2 (U5, U6).
2. **Background**: `applyFill` sets a module-level `starting = true` as its first statement and returns `{ok:false, error:"A fill is already running."}` if it is already set or if the stored `fillRun` is `filling`/`stopping`. `starting` is cleared once the run record is written (or the call fails). Two same-tick `FILL_APPLY` create exactly one run, the second gets the refusal, and `fillValue` runs once per ref (B4).
3. **Run writes are serialised** through one promise chain in the worker, each write re-reading the record, refusing a different `id`, and never moving `stopping` back to `filling` nor writing after a terminal status.
4. **Popup treats an "already running" ack as a no-op**: it keeps rendering the live run and shows no error.

### 4.6 Worker restarts

On every worker start its top-level code runs a **reconcile** through the serialised queue: a persisted `filling` or `stopping` run with no active loop in this worker becomes `failed` with the interrupted copy, with `summary` counts as stored; `fillPlan` is removed. `done`, `stopped` and `failed` records survive a restart untouched (B8). The reconcile touches only the run `id` it read, so a `FILL_APPLY` that created a newer run in the meantime is never clobbered. `FILL_STOP` with a stale persisted `filling` run and no active loop does the same (B7).

Whether the worker stays alive across a long `executeScript` or download wait, and whether anything wakes a dead worker for the reconcile when only the popup opens, is **TC-6**. The 60 s stale rule in §3.2 and the popup's one `FILL_STOP` are the fallback that makes the Candidate's view correct either way.

### 4.7 Popup rendering

The popup's render is a pure function of `{ connected, run, review, planning, activeTabId }`.

- **Order on open:** register `chrome.storage.onChanged` **first** (`areaName === "session"` and `changes.fillRun` present), then read `storage.local` (`eveOrigin`), `storage.session` (`fillRun`) and the active tab's id (`chrome.tabs.query({active:true,currentWindow:true})`, `tab.id` only), then render. A stored `filling` run renders immediately with no message (U3).
- **Whose run:** §3.2 (active tab only; other-tab line; terminal runs for other tabs hidden).
- **Ordering:** keep the last rendered `{id, updatedAt}`; ignore an event with the same `id` and a smaller `updatedAt`.
- **Result lines (terminal states)** reuse today's builders (`popup.ts:212-222`) and every existing done-summary line, rendered as a short list under the headline. `documentFailureLine` (`popup.ts:104-110`) needs the document name for a failed ref after a reopen: see TC-13.
- The review (V3/V4) still lives only in the popup's memory; closing the popup discards it, as today. Reopening during a run shows the run (V5–V8).
- `FILL_APPLY` ack `{ok:false}` renders V12 with that sentence unless it is the "already running" case (§4.5.4).

### 4.8 Page API (`page.ts`)

`page.ts` gains the stepped API on `globalThis.__evePage`: `read()`, `begin()`, `fillValue(value)`, `attachFile(document)`, `finish()`. **`fill(payload)` stays**, implemented as `begin` + the steps + `finish`, so existing callers and tests keep working.

- `fillValue` with a ref that is not on the page returns `false` and touches nothing (P3).
- `finish()` after a partial fill outlines only required empty fields (P4).
- The steps never call `focus`, `scrollIntoView` or `blur` (P2). `.click()` is used only on a checkbox or radio (the two existing call sites, `page.ts:491` and `:503`).
- `begin(), fillValue, attachFile, finish` on the same fixture produce the same result as `fill` (P1).

`EvePageApi` in `types.d.ts` gains the four methods.

## 5. Copy

Existing strings are verified from `popup.ts` / `background.ts` and **must not change** unless listed under "Changed".

Unchanged (existing, verbatim):
- "Not connected to Eve." / "Chrome did not allow access to that address." / the two address errors (`popup.ts:65,75-76,83,88`). ("Connected to {origin}." and "Eve is connected." changed, see below.)
- Review: "Reading this page and asking Eve…", "Eve did not answer. Nothing was submitted.", "This page is not an Eve application. Nothing was filled.", "Matched {company} · {role}" / "Matched your Eve application", "; review each one.", "Nothing will be typed.", "Eve has no values for this form. Answer the outlined fields on the page." (The count phrases, the unanswered phrase and the "Check the list…" status changed, see below.)
- Rows: "will attach the prepared resume PDF" / "will attach the prepared cover letter PDF"
- Buttons: "Review values", "Review again", "Fill these values ({n})", "Fill these values and documents ({n})", "Connect"
- Safety notes: "Attaching a file can send it to the employer's site right away, before you submit." and "The employer's page and its scripts can read every value Eve types. Check each one before you fill."
- Footer: "Review, then click the employer's Submit yourself." and the `.limits` paragraph (`popup.html:127`)
- Failures (each is one result row): "{Resume|Cover letter} was not attached: sign in to Eve and try again." / "…: Eve has no prepared PDF for it." / "…: the file is too large." / "{name} was not attached. Attach it yourself."
- Background errors: every existing sentence in `background.ts` (`bridgeFailure`, "Connect Eve first.", "This page can't be filled.", "The review expired. Review the values again.", …), including "The fill stopped unexpectedly. Nothing was submitted." (`background.ts:51`) as the fallback for an unexpected throw.

Changed:
- **No `(s)` anywhere in the popup**: every count has a singular and a plural.
- Sensitive badge: **stays lowercase `sensitive`** (the earlier proposal to capitalise it was rejected).
- The result is no longer one joined sentence; it is a headline plus one row per thing under it. The three old done-summary lines ("Filled {n} of {m} fields.", "Attached {n} document(s).", "{n} required field(s) still need your answer…") are replaced by the headline and rows below.
- The connection line, the review summary, the review status and the unanswered rows are reworded as below.

New or changed (exact; `completed` is `run.completed`, `total` is `run.total`, `N` is the number of things that need the Candidate):

| Where | String |
|---|---|
| Section title | "Review" |
| Connection, saved address | `Connected to ${origin} ·` then a **Change** button (`aria-label` "Change Eve address"); while editing the button reads **Cancel**. Announced once on connect: "Eve is connected." |
| Show / Hide | button text `Show` / `Hide`; `aria-label` `Show value for ${label}` / `Hide value for ${label}` |
| Review summary | `Matched ${company} · ${role}. ` then `1 value will be typed` / `${n} values will be typed`, `1 document will be attached` / `${n} documents will be attached` (joined with " and ", then "; review each one."), or "Nothing will be typed."; when anything is unanswered, append " Fields with no approved answer are left empty and outlined on the page." |
| Review status | `Check the list, then press "${apply label}". Nothing has been filled yet.` (the label is the real button text, e.g. "Fill these values and documents (4)") |
| Unanswered row | the field's label, value `No approved answer` (rows come after values and documents) |
| Stop button | "Stop", `aria-label` "Stop filling" |
| Stopping | "Stopping…" |
| Before the first item | "Filling the values you reviewed…" |
| Counter | `${completed} of ${total} done` |
| Value item | `Filling: ${label}` (label truncated to 40 chars + `…`; empty label: `a field`) |
| Document item | `Attaching: Resume` / `Attaching: Cover letter` |
| Done headline | `Filled ${filled + attached} of ${total}.` plus, when `N > 0`, ` 1 thing needs you.` / ` ${N} things need you.` (`N` = unanswered + mismatched + failed documents). A clean run is `Filled 7 of 7.` |
| Done sub line | `${company} · ${roleTitle}` (empty parts dropped; none when both empty) |
| Done rows | `1 required field has no approved answer. It is outlined on the page.` / `${n} required fields have no approved answer. They are outlined on the page.`; `1 field did not keep the value Eve set. Check it.` / `${n} fields did not keep the value Eve set. Check them.`; one failure sentence per failed document (above) |
| Stopped | headline `Stopped after ${completed} of ${total}. Nothing was submitted.`, then a row `What was filled stays on the page.` |
| Stopped, completed = 0 | "Stopped before anything was filled. Nothing was submitted." (no rows) |
| Stopped, attached > 0 | add the row "Attached documents stay on the page; remove them there if you do not want them sent." |
| Another tab | `Filling ${company} · ${roleTitle} in another tab.` (empty parts dropped; both empty: `Filling your Eve application in another tab.`); `Stopping the fill in another tab…`; button `Stop the other tab's fill` (`aria-label` the same) |
| Refusal | "A fill is already running." |
| Page changed mid-run | `The page changed while filling. Stopped after ${n} of ${total}. Nothing was submitted.` (n = 0: the existing "The page changed while you reviewed. Nothing was filled; review again.") |
| Tab closed | "The tab was closed while filling. Nothing was submitted." |
| Interrupted | `Filling was interrupted after ${n} of ${total}. Nothing was submitted. Check the page, then fill again.` |
| Timeout | `The fill took too long and was stopped after ${n} of ${total}. Nothing was submitted.` |
| Kept as is | "Review, then click the employer's Submit yourself." |

Copy rules: sentences, no exclamation marks, say what happened to the Candidate's form and that nothing was submitted; do not say "AI", "magic" or "automatically"; the item line is the one place a page label appears in a status line, and it is the plan's label, truncated; a field value never appears there.

## 6. Tests

Run with `pnpm --filter @eve/extension test` and `typecheck`. New and changed tests keep today's style: stub `chrome`, `vi.resetModules()`, import the module under test. The background stub's `storage.session` map already stands in for session storage (`background.spec.ts:70-78`); the popup stub gains `storage.session.get`, `storage.onChanged.addListener` (capturing the listener so a test can fire it), `tabs.query`, and a `runtime.sendMessage` that answers `FILL_PLAN`, `FILL_APPLY` and `FILL_STOP`.

IDs B1–B14, P1–P4, U1–U11 and G1–G2 are the approved ones; do not renumber them. Anything added here beyond them is labelled **extra**.

### 6.1 Existing tests that change

| File | Test | Change |
|---|---|---|
| `popup.spec.ts` | all four (`:78,90,103,121`) | The stub's `FILL_APPLY` answers `{ok:true, runId}`; results arrive by firing the captured `onChanged` with a `fillRun`. `open()` also needs `storage.session`, `tabs.query` and `onChanged` stubs. Selectors stay (`#review-values li`, `#apply`, `#upload-note`, `#status`). "approves every reviewed ref" is unchanged in its `FILL_APPLY` payload assertion. The upload-note test also asserts it precedes `#review-values` in DOM order |
| `background.spec.ts` | "fills exactly the approved refs…" (`:275`), "downloads only the approved documents…" (`:342`), "reports a failed download…" (`:393`), "keeps filling… when the bridge throws" (`:429`), "signed_out" (`:466`), "too_large" (`:489`), "keeps the plan one-shot…" (`:510`) | `send()` for `FILL_APPLY` now resolves with the ack; add a helper `settled(stub)` that waits until the stored `fillRun.status` is terminal, then assert on the run record and the page calls. The page calls are now `begin`, one `fillValue` per value, then per document one download followed by one `attachFile`, then `finish`. The download-before-fill ordering assertion is reversed: values first, then each document as download-then-attach |
| `background.spec.ts` | "refuses to apply a plan that was never reviewed" (`:326`), "refuses to apply after the tab moved" (`:332`), "ignores a ref that was never in the plan" (`:317`), the two sender-guard tests (`:125,143`) | Unchanged in intent; sender-guard tests are extended to `FILL_STOP` (B12) |
| `page.spec.ts` | none | Existing `fill` tests unchanged (`fill` is kept); P1–P4 are additions |
| `review.spec.ts` | none | No change |

### 6.2 Background (B)

| ID | Asserts |
|---|---|
| B1 | `FILL_APPLY` acks at once with `{ok:true, runId}`; the run is `filling` with `total` = values + documents |
| B2 | The written state advances: `completed` and `current` per step; labels come from the plan, not from the page |
| B3 | Values before documents; each document's download is directly followed by its attach |
| B4 | Two same-tick `FILL_APPLY` create one run; the second gets "A fill is already running."; `fillValue` runs once per ref |
| B5 | Stop mid-fill: the run becomes `stopped`, no later `fillValue` runs, `finish` is called once, and the counts are in the summary |
| B6 | Stop mid-download: `stopped` without waiting; when the download gate is released `attachFile` is never called, the bytes are dropped, and nothing is written after the terminal state |
| B7 | `FILL_STOP` with no run returns `{ok:true}`; a stale persisted `filling` run with no active loop becomes `failed` (interrupted) |
| B8 | A fresh module with a persisted `filling` run marks it interrupted; a persisted `done` run survives the restart |
| B9 | URL change mid-run: `failed`, no further items, no `finish` |
| B10 | `executeScript` throws mid-run: `failed` with the tab-closed copy |
| B11 | The plan is removed at apply start; a second apply gets "The review expired. Review the values again." |
| B12 | `FILL_STOP` from a content-script sender or from another URL is ignored |
| B13 | The heartbeat writes `updatedAt`; the 5 min cap fails the run (timeout copy) |
| B14 | `manifest.json` `permissions` equals exactly `["activeTab","scripting","storage"]` |

### 6.3 Page (P) — additions to `page.spec.ts`

| ID | Asserts |
|---|---|
| P1 | `begin`, `fillValue`, `attachFile`, `finish` equal `fill` on the same fixture |
| P2 | The steps never call `focus`, `scrollIntoView` or `blur` |
| P3 | `fillValue` with a bad ref returns `false` and touches nothing |
| P4 | `finish` after a partial fill outlines only required empty fields |

### 6.4 Popup (U)

| ID | Asserts |
|---|---|
| U1 | `Filling: First name`, counter `2 of 7 done` and `<progress value=2 max=7>`, Stop visible |
| U2 | A document step reads `Attaching: Resume` (the counter keeps counting what is done) |
| U3 | Reopening with a stored `filling` run renders it with no message; `onChanged` updates it |
| U4 | `stopped`, `done` and `failed` each render their copy and hide Stop |
| U5 | A Stop click sends one `FILL_STOP`, shows "Stopping…" and sets `aria-disabled` |
| U6 | Stop is ignored before 700 ms, when `event.detail` is 2, and on a repeated Enter `keydown` |
| U7 | The announce throttle bounds `#announce` updates for 7 fast items (at most two); a terminal state is always announced |
| U8 | A double-click on apply sends one `FILL_APPLY` |
| U9 | Accessible names; `#announce` is the one live region and `#status` has neither `role` nor `aria-live`; focus moves to `#stop` and back to `#fill` |
| U10 | Other-tab behaviour (§3.2): a `filling` run on another tab shows the other-tab line, its counter and `Stop the other tab's fill`, enabled, and one `FILL_STOP` on click; a terminal run for another tab stays hidden; a `filling` run older than 60 s renders interrupted and sends `FILL_STOP` once |
| U11 | Every transition sits under `prefers-reduced-motion: no-preference` |

**Extra (not in the approved list):**

| ID | Asserts |
|---|---|
| A1 | **Asset and style contract** (reads files with `node:fs`): `popup.css` has an `@font-face` for each bundled file, every one `font-display: block`; `popup.html` has the two preload links with `crossorigin`; the three `.woff2` and both OFL files exist and are non-empty; each shared token equals the value in `apps/web/src/app/styles/index.css` (light and dark); the contrast table in §2.5 is recomputed from `popup.css` and passes (4.5 text, 3 non-text); no computed or declared font-size below 12.5px; `#review-values` has no `max-height` or `overflow`; a `:focus-visible` rule with `2px`; `#progress-text` is not inside a live region |
| A2 | DOM order: `#upload-note` and `#page-note` before `#review-values`, and unanswered rows after the value and document rows (there is no `#review-unanswered`); at most one filled primary (`.btn-primary`) visible in each of V0–V13; a sensitive row shows the masked value, a badge reading lowercase `sensitive`, a Show button, and no red token |

**Design-review checks (the rewrite).** Named `D1`–`D11`; `D1`, `D9` and one `D11` are static CSS scans in `assets.spec.ts`, the rest are in `popup.spec.ts`.

| ID | Asserts |
|---|---|
| D1 | `#fill` is not in the `.btn-outline` selector or its `:hover`, and carries no background, border or colour of its own |
| D2 | `[hidden]` is `display: none !important`; a connected idle popup has no visible status panel or progress block |
| D3 | The counter starts at `0 of N done` and follows what is finished, not what is in flight |
| D4 | Other-tab strings, with and without a matched application; `Stopping the fill in another tab…` |
| D5 | One connected line; Change opens the address block and focuses `#origin`, Cancel closes it; Change, the block and Review's actions hide during a run |
| D6 | Terminal runs draw a headline, a sub line and one row per thing that needs the Candidate, with `1 thing` / `N things` plurals, and a stopped run still draws its rows. **Add: each `.row-icon` paints (computed `fill: none`, a stroke), not just carries a `<use href>`** (open, §10) |
| D7 | Plurals instead of `(s)`; the review status quotes the real apply label; unanswered fields are `No approved answer` rows |
| D8 | `#limits` shows in idle, notice and review and hides in planning, active, other-tab, interrupted and terminal |
| D9 | A filled button keeps a transparent edge; the `forced-colors` block names the progress and the disabled state in system colours |
| D10 | A sensitive value is masked, absent from the DOM until Show, re-masked by a re-render, and Show/Hide have their `aria-label`s |
| D11 | Announcements go only through `#announce`; both status and row icons are sized in `rem` |

### 6.5 Guardrails (G)

**G1 spy test** (jsdom, loads `page.ts`): build a form with a submit button, a link, a text input, a checkbox, a radio and a file input; run the stepped sequence from P1. Spy on `HTMLFormElement.prototype.requestSubmit`, `HTMLFormElement.prototype.submit`, `HTMLInputElement.prototype.showPicker`, `window.open`, and a `submit` listener on the form; spy on `.click()` (`HTMLInputElement`, `HTMLButtonElement`, `HTMLAnchorElement`) and assert every call's `this` is a checkbox or radio, never a file or submit input. Assert none of the others fired and `location.href` is unchanged.

**G2 source scan** (reads every non-spec `src/*.ts`, `popup.html`, `popup.css`, `manifest.json` with `node:fs`): none of `requestSubmit`, `.submit(`, `showPicker`, `showOpenFilePicker`, `window.open`, `chrome.downloads`, `chrome.sidePanel`.

*Extra scans, kept from the earlier draft and not in the approved list:* `.click(` appears only in `page.ts`, exactly at the two checkbox/radio call sites (a third fails the test); no `/openai|anthropic|claude|gemini|llm|gpt-|completion|embedding/i` in any scanned file; no `XMLHttpRequest`, `WebSocket`, `sendBeacon`, `EventSource` anywhere and no network primitive other than `fetch` in `eve-bridge.ts`; no `host_permissions`, and `optional_host_permissions` exactly `["http://*/*","https://*/*"]`.

## 7. Acceptance

### 7.1 Contact sheet

Produce one contact sheet (a grid of captures, each labelled with fixture, width, scheme) and attach it to the PR. How states are seeded without the real extension runtime (a throwaway static harness that stubs `chrome` and loads the real `popup.html`/`popup.css`, versus loading the unpacked build and seeding `fillRun` from the service-worker console) is **TC-11**; Flash picks one and says which. The harness is not committed to `apps/extension`.

Matrix: **widths 320 and 360 × light and dark × the fixtures below** = 15 × 4 = 60 captures, plus the extra rows after.

| Fixture | State |
|---|---|
| F1 | V0 not connected |
| F2 | V1 connected, idle |
| F3 | V2 planning |
| F4 | V3 review: 3 values, 1 resume row, 1 unanswered (the reference fixture) |
| F5 | V3 with a very long label, a 90-character unbroken token, a long URL, a multi-line answer and an 800-character answer |
| F6 | V3 with sensitive rows (gender, salary, veteran) |
| F7 | V4 review empty |
| F8 | V6 filling a value, `Filling: First name`, `2 of 7 done` |
| F9 | V7 filling a document, `Attaching: Resume`, `5 of 7 done` |
| F10 | V8 stopping |
| F11 | V9 done, clean |
| F12 | V10 done with notes (one `not_available` failure, one mismatch, two unanswered) |
| F13 | V11 stopped, n > 0 and attached > 0 |
| F14 | V12 failed (interrupted) |
| F15 | V12 error ("No form fields found on this page.") |

Extra rows:
- **Other tab**: V13 once, 360 light and dark.
- **200% text**: F4, F8, F12 at 360 light and dark, with root font-size 200% *and* with browser zoom 200%.
- **Focus**: F4 with focus visible on each of `#origin`, `#connect`, `#fill`, `#apply`; F8 on `#stop`; light and dark, 360.
- **Reduced motion**: F8 and F9 with `prefers-reduced-motion: reduce` emulated. Evidence is a computed-style readout (`animation-name: none`, no `transition`, no `transform` on `:active`) next to the capture, since a still cannot show motion.
- **Forced colours** (Windows high contrast): F4 and F8 once, to prove the focus outline and edges survive.

### 7.2 Visual checklist (every item answered yes or no in the PR)

1. Fonts: Geist and Bricolage render (check the title glyphs against the app), no fallback flash on first paint, `font-display: block` in the delivered CSS.
2. Tokens: light and dark match `index.css`; dark follows the OS; the CSS has no hex or rgb colour literals.
3. 360px wide, 16px gutters, no horizontal scroll at 320px.
4. Body 14px, no text below 12.5px anywhere (including badge and progress text).
5. Title is Bricolage 20px; nothing else uses Bricolage.
6. Review is stacked rows: hairline between, **no outer box, no inner scroll**, values in full (F5 proves it).
7. Safety notes sit above the list, upload note only when a document is planned.
8. Sensitive badge is quiet (muted on muted, text lowercase `sensitive`), value masked and absent from the DOM until Show.
9. Status panel: icon plus text, tone on the icon only, text is never coloured, meaning is clear in greyscale. `<progress>` is neutral, not cobalt.
10. Exactly one filled cobalt primary per view (V0–V13), everything else outline; cobalt appears nowhere else but focus.
11. 2px focus ring on every control, visible on both grounds, never clipped by the panel or hidden under the sticky bar; `#stop` keeps its ring while `aria-disabled`.
12. Sticky bar: one button, hairline top, clears the home-indicator inset, becomes static under 480px tall.
13. Reduced motion: no spinner rotation, no press scale, no transitions (all of them live under `prefers-reduced-motion: no-preference`).
14. 200% text: nothing clipped or overlapping, buttons wrap, rows stay legible, the bar does not trap content.
15. Copy: every string is in §5; no value appears in a status line.

## 8. Merge criteria and who merges

Merge only when **all** hold:

1. `pnpm --filter @eve/extension typecheck`, `build` and `test` pass; the diff-scoped checks the repo's handoff step requires (last two commits on `feat/apply-anyway`: "check only what the diff affects before handoff") pass.
2. B1–B14, P1–P4, U1–U11, G1 and G2 exist and pass (A1 and A2 too); every test listed in §6.1 as changed is changed, none deleted to make the suite green.
3. G1 and G2 are green with no allow-list widened. In particular `permissions` is exactly `["activeTab","scripting","storage"]` and `.click(` call sites in `page.ts` are still the two checkbox/radio ones.
4. `git diff` touches only the files in §0's table, plus the evidence attachment. No `apps/web`, `apps/api` or `eve-bridge.ts` change.
5. The contact sheet and the checklist in §7 are attached, with the TC items from §9 each marked confirmed or carried as a stated default.
6. The PR description says plainly what was not verified. A TC item that turned out to be wrong is a finding to report, not something to paper over.

**The Sonnet lead merges.** Flash opens the PR from a branch off current `origin/main` and does not merge. Opus does design review and QA against §7 before the lead merges. Model roles follow the project memory ("Sonnet lead, Opus design/QA, Flash 4.1 implements").

## 9. To-confirm register

| ID | Item | Default if unconfirmed |
|---|---|---|
| TC-2 | Chrome's popup size cap (taken as 800×600 from general knowledge, not measured here) and how a 200% zoom behaves in a popup | Sticky bar becomes static under 480px tall |
| TC-3 | Whether `<link rel="preload">` removes the `font-display: block` wait in an extension popup | Keep the preload |
| TC-4 | Legal read of redistributing fontsource-subset OFL files | Ship the unmodified OFL texts and copyright lines as in §2.2 |
| TC-5 | `"minimum_chrome_version": "111"` in the manifest (OKLCH, `color-mix`; `storage.session` needs 102). Not tested against an older Chrome | Add it |
| TC-6 | MV3 worker survives a long awaited `executeScript`/download; something wakes a dead worker so reconcile runs when only the popup opens (there is no `FILL_STATE`) | §3.2's 60 s stale rule and the popup's one `FILL_STOP` cover it; confirm manually with a 20 s+ download. **Open: the user runs it after the rebuild.** |
| TC-7 | `chrome.storage.session` is readable from the popup by default and `onChanged` fires there for the `session` area | **Observed (2026-11-15, PR #155):** in a real Chromium with the unpacked extension loaded, `popup.html` opened as an extension page reads `storage.session`, re-renders from `onChanged` alone for the same tab, another tab and a terminal record, with no page errors. It was an ordinary tab, not the toolbar popup. |
| TC-8 | `--field-edge` value under `prefers-contrast: more` is not measured | Reuse the overridden `--muted-foreground` |
| TC-9 | Edge popup parity with Chrome (width, height, zoom, preload) | Test in Chrome; note Edge as untested |
| TC-10 | The design-spec "Status vocabulary" referenced by DESIGN.md rule 5 is not in this checkout; the icon mapping in §2.4 is drawn from DESIGN.md rule 5 and "status colours only when they carry meaning" | Use §2.4's mapping |
| TC-11 | How the contact sheet is produced and where evidence is stored (no repo convention found; `apps/e2e` uses Playwright 1.64.1 but is the web app's suite) | Throwaway harness, attached to the PR only |
| TC-12 | 16px between sections (the app uses 28px), `scroll-padding-bottom: 5rem` at 200% text | Confirm on F4/F5/F12 captures |
| TC-13 | The approved `fillRun` has no per-document record, but a reopened popup must say "Resume was not attached: …". Proposal: each `summary.failures` entry also carries `document: EveDocumentKind` (no value, no bytes) | Add `document` to `EveDocumentFailure` inside `summary`; confirm with the lead |
| TC-14 | Presentation details the approved extract does not give: the `<progress>` styling (§3.2), the V13 icon, and the A1/A2 test IDs. (The "Sensitive" capitalisation is settled: lowercase.) | Use this file's versions |

## 10. Rewrite log (PR #155, `42abaed6`) and what is still open

What the design-blocker rewrite changed against this brief, beyond the copy and DOM edits above: `#fill` leaves the `.btn-outline` selector (§2.4); `[hidden]` wins with `!important`; the counter counts what is done and the item line names only the item; announcements moved to `#announce`; other-tab Stop names whose fill it stops; the connection line with Change/Cancel; result rows outside the panel with a count of what needs the Candidate; plurals, not `(s)`; `#limits` belongs to decisions; a forced-colours block; Show/Hide on a sensitive value. `background.ts`, `page.ts` and the bridge are unchanged by it, and two subset tests (one approved ref of two, one approved document of two) were restored in `background.spec.ts`.

Open items (not decided here):

1. **Result-row icons paint as solid black** in the shipped rewrite (no `fill="none"`/stroke on `.row-icon`). The requirement is in §2.4; the fix is one rule plus a D6 assertion and a recapture. Blocks merge.
2. **`F4 #fill` focus capture shows no ring** (the harness never put keyboard focus on it). The sheet needs that one recaptured after a Tab/Shift+Tab, not a click.
3. **Deviation 5: Stop's 700 ms arming window (§3.2 Stop control, U6).** Left in place as approved behaviour. The design re-pass decides whether a Stop that is dimmed and inert for 0.7 s is acceptable, or whether the window should be shorter or removed. It is a one-constant change plus U6.
4. **`button { appearance: none }`** was added outside the blocker list on the stated ground that Chrome paints `ButtonFace` under a transparent outline button. It could not be reproduced in the harness Chromium (14 renders byte-identical with and without it), so it is recorded as a defensive reset, not as a fix.
5. **TC-6** (worker survival over a 20 s+ download) is not yet run; the user runs it after the rebuild. **TC-2** (the 800×600 popup cap) is still unverified. Real Chrome and Edge, Windows high contrast and a real OS font-scale change are unverified; zoom evidence is emulated geometry only.
6. **CI** did not run on #155: the GitHub Actions jobs failed to start on a billing limit, and the project owner granted an exception to merge without green CI. Local evidence only.
