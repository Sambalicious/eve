# EPIC-0016 · Eve fill popup: implementation brief

One artifact for Flash. It combines the visual system, the fill behaviour, the tests and the acceptance matrix for `apps/extension`. Written by the Sonnet lead (design sub-agent). Merged by the Sonnet lead (§8).

Base: branch `design/extension-popup-brief` is cut from `9cee42fd` (PR #154, `feat/extension-documents`), as instructed. `origin/main` has since moved to `d0cd8929`; `9cee42fd` is its ancestor, so the implementation branch should start from current `origin/main`, not from this brief's branch.

## 0. How to read this brief

- **Verified** means read from the repo at `9cee42fd` or measured by script on 2026-11-14. Source files are cited as `file:line`.
- **TC-n** marks something that could not be verified here. Each is listed in §9. Do not treat a TC item as settled; confirm it, or leave the stated default and say so in the PR.
- **DRAFT** marks a copy string or a test name I authored for this brief. The earlier "consolidated behaviour brief", its `B1–B14 / P1–P4 / U1–U11` numbering, its fixture list and its exact new copy strings are **not in the repo and not in this session's context** (`epics/active/EPIC-0016-*` did not exist at `9cee42fd`). I rebuilt them from the code and the request (TC-1). Every DRAFT string and ID needs one reconcile pass against the original; where the two differ, the original wins and this file is corrected in the same PR.

Meaning of the test prefixes used here: **B** = `background.spec.ts`, **P** = `page.spec.ts`, **U** = `popup.spec.ts` (and the asset contract). **G** = the new guardrail spec (§6.5).

### Files Flash may touch

| File | Change |
|---|---|
| `apps/extension/src/popup.html` | Markup restructure (§3) |
| `apps/extension/src/popup.css` | **New.** All styling; no inline `<style>` |
| `apps/extension/src/fonts/*` | **New.** Three `.woff2` and two OFL files (§2.2) |
| `apps/extension/src/popup.ts` | Render from run state; Stop; guards (§4) |
| `apps/extension/src/background.ts` | Stepped run, Stop, reconcile (§4) |
| `apps/extension/src/types.d.ts` | New run and message types (§4.2) |
| `apps/extension/src/review.ts` | No change expected |
| `apps/extension/src/page.ts` | **No product change expected.** P1–P4 pin the behaviour the stepper relies on |
| `apps/extension/manifest.json` | Only `minimum_chrome_version` if TC-5 confirms |
| `apps/extension/README.md` | Fill lifetime paragraph, fonts and licences |
| `apps/extension/src/*.spec.ts` | §6 |

Not touched: `apps/web`, `apps/api`, `eve-bridge.ts`, `origin.ts`, the permission list. `permissions` stays exactly `["activeTab","scripting","storage"]`.

## 1. What changes and why

1. **The popup is not the owner of a fill any more.** Today `FILL_APPLY` is one awaited message (`popup.ts:200`, `background.ts:275`). If the popup closes (it does when focus leaves it), the result is lost while the fill keeps running (README, "Connect and fill"). The background now drives the fill step by step and writes run state to `chrome.storage.session`; the popup only renders that state, on open and whenever it changes.
2. **The Candidate can stop a fill.** Stop abandons the in-flight download, keeps what is already filled and never submits.
3. **The popup is restyled** onto Eve's system (`DESIGN.md`): bundled Geist and Bricolage, the app's OKLCH tokens, hairline rows, one filled cobalt primary per view. Today it is system-ui with hard-coded hex colours (`popup.html:6-9`, `#6b6b6b`, `#fde7e7`) and a boxed, inner-scrolling list (`popup.html:62-69`).

Out of scope, on purpose: restoring a half-finished review after the popup closes (reopening shows idle; **Review again**), collapsing the address form when connected, any change to what is filled or when, any change to the bridge, a toolbar icon.

## 2. Visual system

### 2.1 Tokens

`popup.css` declares tokens on `:root` for light and re-declares them under `@media (prefers-color-scheme: dark)`. The extension has no theme toggle, so the OS decides (the app's `.dark` class is not used here). Values are copied from `apps/web/src/app/styles/index.css` (`:root` at lines 63-143, `.dark` at 145-193); **do not retune them**. U11 compares them to the app file so they cannot drift.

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

Counts ("Step 2 of 3", "Filled 4 of 5 fields") use `font-variant-numeric: tabular-nums`. A test (U11) fails on any computed font-size below 12.5px (0.78125rem).

Layout constants:

- Popup width: `body { width: min(360px, 100vw); min-width: 0 }`. Horizontal gutter **16px** on every block. 14px body. No horizontal scroll at 320px viewport (§7).
- Vertical rhythm: header padding 16px 16px 12px; between sections 16px with one hairline (`1px solid var(--border)`) between them. DESIGN.md says 28px between sections in the app; the popup tightens to 16px because Chrome caps a popup at 600px tall (TC-2, TC-12). Rows: 12px vertical padding, hairline between rows, **no outer border, no inner scroll**.
- Radius: controls 10px, status panel 12px, badge full.
- Elevation: none. The sticky bar separates with a hairline, not a shadow.
- `html { color-scheme: light dark; scroll-padding-bottom: 5rem }` so a focused control is never hidden under the sticky bar (WCAG 2.4.11; `5rem` covers a one-line bar, re-check at 200% text, TC-12).

### 2.4 Components

**Buttons** (`<button>`, never `<a>`): min-height 40px, padding 0 16px, radius 10px, 14px / 500, text may wrap (no fixed height, no `white-space: nowrap`).
- *Primary (filled)*: `background: var(--primary); color: var(--primary-foreground); border: 0`. Cobalt text contrast 5.31:1 light, 6.64:1 dark.
- *Outline*: `background: transparent; border: 1px solid var(--field-edge); color: var(--foreground)`; hover `background: var(--accent)`.
- Press: `transform: scale(0.97)`, 75ms in, 150ms out, `cubic-bezier(0.25, 1, 0.5, 1)` (DESIGN.md Motion).
- Disabled: `opacity: 0.5; cursor: default` (exempt from contrast, still readable).
- **One filled primary per view** (the view table in §3.2 names it). Everything else is outline.

**Focus** (every interactive element, including the input): `:focus-visible { outline: 2px solid var(--ring); outline-offset: 2px }`. Use `outline`, not `box-shadow`, so it survives Windows forced-colors mode. Never `outline: none` without this replacement. The ring is 5.47:1 / 6.48:1 on the ground.

**Input** `#origin`: min-height 40px, `border: 1px solid var(--field-edge)`, radius 10px, background `--background`, 14px, placeholder `--muted-foreground`. Label above it, 12.5px / 500 muted.

**Status panel** `#status` (`role="status" aria-live="polite"`): flex, gap 12px, padding 12px, `background: var(--muted)`, radius 12px. Left a 16px inline SVG (`aria-hidden="true"`, `stroke: currentColor`, 1.5px, `flex: none`, 2px top nudge), right the text in `--foreground`. **Tone is on the icon only; the text is never coloured.** Meaning is carried by the words, never by colour alone. `aria-busy="true"` while a run is in `running` or `stopping`.

| State | Icon | Icon colour |
|---|---|---|
| Idle hint, planning, running, stopping | info-circle / spinner arc | `--muted-foreground` |
| Done, all clean | check-circle | `--success-text` |
| Done with notes (failed document, mismatch, unanswered) | alert-triangle | `--warning-text` |
| Stopped (the Candidate's own choice) | stop-circle | `--muted-foreground` |
| Failed, error | x-circle | `--destructive-text` |

Cobalt is **not** used for any status icon (DESIGN.md: cobalt is the primary action, focus and active navigation only). Spinner rotation `animation: spin 900ms linear infinite`; under reduced motion it is a static arc.

**Review rows** (`#review-values li`): stacked, label over value, no box.
```
First name                      ← 12.5px / 500, --muted-foreground  (+ badge inline when sensitive)
Ada                             ← 14px, --foreground, overflow-wrap: anywhere, white-space: pre-wrap
────────────────────────────    ← hairline, 12px padding above and below, none after the last row
```
Values are shown in full: **no line clamp, no `max-height`, no `overflow`** on the list. The Candidate is approving each value; truncating one defeats the review. The popup scrolls as a page and the sticky bar stays reachable (fixture F5 in §7 proves it with an 800-character answer). Document rows use the same markup; the value is the existing sentence (§5).

**Sensitive badge** (`.sensitive`): quiet. 12.5px / 500, `--muted-foreground` on `--muted`, padding 0 8px, full radius, text "Sensitive" (DRAFT; was "sensitive"). The value is still masked with `maskedValue` as today. No red, no icon needed; the word is the signal. 5.45:1 / 6.39:1.

**Safety notes sit above the list**, between the review summary and the rows, in this order: the upload note (only when the plan has a document), then the page-can-read note. Both are 13px `--foreground`, no box, no icon, one hairline below the pair. Both strings are existing and unchanged (§5).

**Sticky apply bar** `#bar`: `position: sticky; bottom: 0; padding: 12px 16px calc(12px + env(safe-area-inset-bottom)); background: var(--background); border-top: 1px solid var(--border)`. It holds exactly one full-width button at a time: `#apply` (primary) in review, `#stop` (outline) while running. It is `hidden` otherwise. `@media (max-height: 480px) { #bar { position: static } }`: at 200% browser zoom a 600px popup is about 300 CSS px tall and a sticky bar would take a third of it (TC-2).

**Reduced motion**:
```css
@media (prefers-reduced-motion: reduce) {
  *, *::before, *::after { animation: none !important; transition: none !important; scroll-behavior: auto !important }
  button:active { transform: none }
}
```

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

U11 recomputes this table from `popup.css` and fails under 4.5 (text) or 3 (non-text).

## 3. Structure and views

### 3.1 DOM order (top to bottom)

Keep every existing id (`connection`, `origin`, `connect`, `fill`, `apply`, `review`, `review-summary`, `review-values`, `review-unanswered`, `upload-note`, `status`); add `bar`, `stop`, `page-note`. Existing tests select by these ids.

```
header           h1 "Eve fill"  ·  p#connection (13px muted)
section.connect  label[for=origin] · .row (input#origin + button#connect)        ← unchanged behaviour: always visible
div.actions      button#fill ("Review values" / "Review again")
div#status       icon + text (+ step counter, + result lines)                    ← role=status
section#review   h2 "Review" · p#review-summary · p#upload-note · p#page-note
                 ul#review-values · p#review-unanswered
footer           p.note · p.limits                                               ← strings unchanged
div#bar          button#apply | button#stop                                      ← sticky, last in the DOM
```

`#upload-note` and `#page-note` move above `#review-values` (today the page note sits under the button, `popup.html:121-123`).

### 3.2 View table (what shows, which button is the one filled primary)

| View | `#fill` | `#apply` / `#stop` in the bar | Status panel | Filled primary |
|---|---|---|---|---|
| V0 Not connected | "Review values", disabled | bar hidden | idle hint: existing "Not connected to Eve." stays in `#connection` | `#connect` |
| V1 Connected, idle | "Review values", enabled | hidden | empty (panel hidden) | `#fill` |
| V2 Planning | disabled | hidden | "Reading this page and asking Eve…" spinner | none |
| V3 Review ready | "Review again", outline | `#apply` "Fill these values (n)" / "Fill these values and documents (n)" | "Check the list, then press Fill these values. Nothing has been filled yet." | `#apply` |
| V4 Review empty | "Review again" | hidden | "Eve has no values for this form. Answer the outlined fields on the page." | none (`#fill` is outline here) |
| V5 Running values | disabled | `#stop` "Stop" | "Filling your values…" + "Step i of n" | none |
| V6 Running document | disabled | `#stop` | "Attaching your resume…" / "…cover letter…" + "Step i of n" | none |
| V7 Stopping | disabled | `#stop`, disabled | "Stopping after this step…" | none |
| V8 Done, clean | "Review values" | hidden | "Finished filling." + result lines | `#fill` |
| V9 Done with notes | "Review values" | hidden | same, warning icon | `#fill` |
| V10 Stopped | "Review values" | hidden | stopped sentence + counts so far | `#fill` |
| V11 Failed / error | "Review values" | hidden | the error sentence | `#fill` |

Rules: at most one filled button on screen in every view (U8 asserts it for V0 to V11). While a run is active, `#origin` and `#connect` stay usable only for text entry; Connect is outline and does not interrupt the run.

**Focus management.** The button the Candidate pressed is often replaced, so focus must be moved deliberately and never dropped to `<body>`: after a review renders, focus `#apply`; after Fill is pressed, focus `#stop`; after a terminal state, focus `#fill`; after Stop is pressed, keep focus on the (now disabled) `#stop`'s status panel by moving it to `#status` with `tabindex="-1"`. Status text changes are announced by `role="status"`; announce step changes, not every tick (one update per step).

## 4. Fill behaviour

### 4.1 Model

`FILL_PLAN` is unchanged in what it does (read the page, ask Eve, store the plan in `chrome.storage.session` under `fillPlan`, type nothing).

`FILL_APPLY` no longer returns a summary. It **starts a run** and returns an acknowledgement. The background then performs the run one step at a time and writes progress to `chrome.storage.session` under **`fillRun`**. The popup is a view of `fillRun`.

Steps, in order:
1. **values**: one page call `fill({ values, documents: [], unanswered })`. Skipped when the plan has no approved values.
2. **one step per approved document**, in plan order: download the PDF through the Eve tab's bridge, then attach it with a page call `fill({ values: [], documents: [doc], unanswered })`.

This changes today's order. Today every document is downloaded first, then everything is filled in one page call (`background.ts:297-321`). Values go first now so that Stop at any later point leaves them in place. A failed download is still recorded as a reason and never stops the next step (`background.ts:214-222`, unchanged mapping).

Stop granularity: between steps, plus a download that is in flight. The values step is local and fast and is not interruptible; Stop pressed during it takes effect when it ends.

`stepsTotal = (approved values > 0 ? 1 : 0) + approved documents`. The counter shows `stepsDone + 1` of `stepsTotal` while running.

### 4.2 Types (add to `types.d.ts`; no imports or exports, the file is ambient)

```ts
type EveFillRunStatus = "running" | "stopping" | "done" | "stopped" | "failed"

/** What the background is doing now. Never carries a value, a label or a byte. */
type EveFillRunStep = { kind: "values" } | { kind: "document"; ref: string; document: EveDocumentKind }

interface EveFillRun {
  runId: string                        // crypto.randomUUID()
  tabId: number                        // the employer tab; the popup renders it only when this is the active tab
  status: EveFillRunStatus
  application: EveFillApplication
  fields: number
  plannedDocuments: EveFillDocument[]  // so a reopened popup can name "Resume" / "Cover letter" in a failure line
  stepsTotal: number
  stepsDone: number
  current: EveFillRunStep | null       // null once terminal
  filled: number
  attached: number
  unanswered: number                   // from the last page call
  mismatched: string[]
  failures: EveDocumentFailure[]
  error: string | null                 // one sentence, set when status is "failed"
  updatedAt: number                    // Date.now(); popup ignores an older write for the same runId
}

type EveFillStartRequest = { type: "FILL_APPLY"; refs: string[] }      // existing, response changes
type EveFillStopRequest  = { type: "FILL_STOP"; runId: string }
type EveFillStateRequest = { type: "FILL_STATE" }
// EveExtensionRequest = FILL_PLAN | FILL_APPLY | FILL_STOP | FILL_STATE
```
Remove `EveFillSummary` (nothing returns it any more). `EveFillPlanSummary`, `EveStoredFillPlan` and the document types stay.

**`fillRun` never contains** a field value, a page label, a file name or any base64. B4 scans the serialised record for sentinels.

### 4.3 Message table

All four messages keep the existing sender guard (`background.ts:35`: same extension id, no `sender.tab`, `sender.url === POPUP_URL`); anything else is ignored.

| Message | When the popup sends it | Background does | Response |
|---|---|---|---|
| `FILL_PLAN` | Review values / Review again | Refuse if a run is `running` or `stopping`. Otherwise remove `fillPlan` **and `fillRun`**, then as today | `EveFillPlanSummary`, or `{ok:false, error:"A fill is already running."}` (DRAFT) |
| `FILL_APPLY {refs}` | Fill these values… | Synchronously claim the start (§4.5), validate plan, tab URL and refs exactly as today, write `fillRun{status:"running"}`, start the stepper **without awaiting it** | `{ok:true, runId}` or `{ok:false, error}` |
| `FILL_STOP {runId}` | Stop | If `runId` is the current run and `running`: write `stopping`. If already `stopping`: no-op. If the run is non-terminal but has no live stepper in this worker: finalise it `stopped` now | `{ok:true}`, or `{ok:false, error}` for an unknown or finished run |
| `FILL_STATE` | Once on popup open | Wakes the worker (its top-level reconcile runs, §4.6) | `{ok:true, run: EveFillRun \| null}` |

`FILL_APPLY` errors keep today's sentences: "The review expired. Review the values again.", "The page changed. Review the values again.", "No reviewed values were approved. Nothing was filled." (`background.ts:277,282,292`). New: "A fill is already running." (DRAFT).

### 4.4 Run state machine

```
            FILL_APPLY ok
 (none) ───────────────────► running ──all steps done──► done
                              │   │
              FILL_STOP       │   └─ tab URL changed / unexpected throw ─► failed
                              ▼
                          stopping ──current step ends / download abandoned──► stopped
 orphaned running|stopping (worker restarted) ─────────────────────────────► failed
```

Before **every** step the stepper: (1) re-reads `fillRun` and, if it is `stopping`, finalises `stopped` and returns; (2) checks the tab still has the planned URL (`requestUrlOf(tab.url) === plan.url`, as `background.ts:279-283`), else finalises `failed` with "The page changed while filling. What is already filled stays on the page. Nothing was submitted." (DRAFT) and removes `fillPlan`.

A document step: `bridgeTab()` once per run (cached), then `download`. **When the download returns, check for `stopping` again before attaching.** If stopping: drop the result (it is a local variable; no byte is stored anywhere) and finalise `stopped`. This is "abandon the in-flight download": the promise cannot be cancelled, its answer is ignored and never reaches the page. The Eve tab the bridge may have opened is left as it is today (not part of this change).

Terminal write: set `status`, `current: null`, `updatedAt`; remove `fillPlan` (a plan is one-shot, as `background.ts:326-327`); **keep `fillRun`** so a reopened popup shows the result. It is removed by the next `FILL_PLAN`.

**Stop semantics, exact:** values already typed and files already attached **stay on the page** (no undo, no clearing); nothing is submitted, ever; no further step runs; the in-flight download is abandoned; counts in the result are what had been done at that point.

### 4.5 Double-click and race guards

1. **Popup**: the click handler sets a local `busy` flag and disables `#apply` (and `#fill`) **synchronously, before any `await`**, and returns early if `busy`. Same for `#stop` (disabled on first press). Two clicks in one tick send one message.
2. **Background**: `applyFill` sets a module-level `starting = true` as its first statement and returns `{ok:false, error:"A fill is already running."}` if it is already set or if the stored `fillRun` is `running`/`stopping`. `starting` is cleared once the run record is written (or the call fails). Two `FILL_APPLY` messages dispatched back to back create exactly one run (B7).
3. **Run writes are serialised** through one promise chain in the worker (`queue = queue.then(...)`), each write re-reading the record, refusing a different `runId`, and never moving `stopping` back to `running`. This prevents a progress write from erasing a Stop that arrived during the await.
4. **Popup treats an "already running" ack as a no-op**: it keeps rendering the live run and shows no error.
5. After a terminal state the plan is gone, so a stray third `FILL_APPLY` gets "The review expired. Review the values again."

### 4.6 Worker restarts

An MV3 worker can be killed mid-run. On every worker start its top-level code runs a **reconcile** through the serialised queue: if a persisted `fillRun` is `running` or `stopping` and this worker has no live stepper for that `runId`, mark it `failed` with "The fill stopped unexpectedly. What is already filled stays on the page. Nothing was submitted." (DRAFT), remove `fillPlan`, and write it. It touches only the `runId` it read, so a `FILL_APPLY` that creates a newer run in the meantime is never clobbered (B13). No timers and no staleness threshold. Whether the worker is reliably alive across a long `executeScript`/download wait, and whether the popup's `FILL_STATE` wakes it, is **TC-6**.

### 4.7 Popup rendering

The popup's render is a pure function of `{ connected, run, review, planning }`.

- **Order on open:** register `chrome.storage.onChanged` **first** (`areaName === "session"` and `changes.fillRun` present), then read `storage.local` (`eveOrigin`), `storage.session` (`fillRun`) and the active tab's id (`chrome.tabs.query({active:true,currentWindow:true})`, `tab.id` only), render, then send `FILL_STATE` (its reconcile write, if any, arrives as one more `onChanged`).
- **Whose run:** render a run only if `run.tabId` equals the active tab's id; otherwise treat the popup as idle (V1).
- **Ordering:** keep the last rendered `{runId, updatedAt}`; ignore an event with the same `runId` and a smaller `updatedAt`.
- **Result lines (terminal states)** are built from the run record. Reuse today's builders (`popup.ts:212-222`), now rendered as a short list under the headline, and `documentFailureLine` (`popup.ts:104-110`) fed from `run.plannedDocuments` instead of the in-memory plan, so a reopened popup still says "Resume was not attached: …".
- The review (V3/V4) still lives only in the popup's memory; closing the popup discards it, as today. Reopening during a run shows the run (V5-V7).
- `FILL_APPLY` ack `{ok:false}` renders V11 with that sentence unless it is the "already running" case (§4.5.4).

## 5. Copy

Existing strings are verified from `popup.ts` / `background.ts` and **must not change** unless listed under "Changed". DRAFT strings are new and go through the §0 reconcile.

Unchanged (existing, verbatim):
- "Not connected to Eve." / "Connected to {origin}." / "Eve is connected." / "Chrome did not allow access to that address." / the two address errors (`popup.ts:65,75-76,83,88`)
- Review: "Reading this page and asking Eve…", "Eve did not answer. Nothing was submitted.", "This page is not an Eve application. Nothing was filled.", "Matched {company} · {role}" / "Matched your Eve application", "{n} value(s) will be typed", "{n} document(s) will be attached", "; review each one.", "Nothing will be typed.", "{n} field(s) Eve cannot answer; they are left empty and outlined on the page.", "Eve has no values for this form. Answer the outlined fields on the page.", "Check the list, then press Fill these values. Nothing has been filled yet."
- Rows: "will attach the prepared resume PDF" / "will attach the prepared cover letter PDF"
- Buttons: "Review values", "Review again", "Fill these values ({n})", "Fill these values and documents ({n})", "Connect"
- Safety notes: "Attaching a file can send it to the employer's site right away, before you submit." and "The employer's page and its scripts can read every value Eve types. Check each one before you fill."
- Footer: "Review, then click the employer's Submit yourself." and the `.limits` paragraph (`popup.html:127`)
- Results: "Filled {n} of {m} fields.", "Attached {n} document(s)." / "Attached {n} of {m} document(s); attach the rest yourself.", "{n} required field(s) still need your answer; they are outlined on the page.", "{n} field(s) did not keep the value Eve set. Check them."
- Failures: "{Resume|Cover letter} was not attached: sign in to Eve and try again." / "…: Eve has no prepared PDF for it." / "…: the file is too large." / "{name} was not attached. Attach it yourself."
- Background errors: every sentence in `background.ts` (`bridgeFailure`, "Connect Eve first.", "This page can't be filled.", …)

Changed:
- Sensitive badge: "sensitive" → "Sensitive" (DRAFT).
- The result is no longer one joined sentence; it is the lines above as a list under a headline.
- "The fill stopped unexpectedly. Nothing was submitted." (`background.ts:51`) is kept as the fallback for a thrown error inside the stepper; the orphan case uses the longer sentence below.

New (DRAFT):

| Where | String |
|---|---|
| Section title | "Review" |
| Running, values | "Filling your values…" |
| Running, resume / cover letter | "Attaching your resume…" / "Attaching your cover letter…" |
| Step counter | "Step {i} of {n}" |
| Stop button | "Stop" |
| Stopping | "Stopping after this step…" |
| Done headline | "Finished filling." |
| Stopped | "Stopped. What is already filled stays on the page. Nothing was submitted." |
| Failed, page moved | "The page changed while filling. What is already filled stays on the page. Nothing was submitted." |
| Failed, orphaned | "The fill stopped unexpectedly. What is already filled stays on the page. Nothing was submitted." |
| Refusal | "A fill is already running." |

Copy rules: sentences, no exclamation marks, say what happened to the Candidate's form and that nothing was submitted; do not say "AI", "magic" or "automatically"; never put a field value in a status line.

## 6. Tests

Run with `pnpm --filter @eve/extension test` and `typecheck`. New and changed tests keep today's style: stub `chrome`, `vi.resetModules()`, import the module under test. The background stub's `storage.session` map already stands in for session storage (`background.spec.ts:70-78`); the popup stub gains `storage.session.get`, `storage.onChanged.addListener` (capturing the listener so a test can fire it), `tabs.query`, and a `runtime.sendMessage` that answers all four messages.

### 6.1 Existing tests that change

| File | Test | Change |
|---|---|---|
| `popup.spec.ts` | all four (`:78,90,103,121`) | The stub's `FILL_APPLY` answers `{ok:true, runId}`; results arrive by firing the captured `onChanged` with a `fillRun`. `open()` also needs `storage.session`, `tabs.query` and `onChanged` stubs. Selectors stay (`#review-values li`, `#apply`, `#upload-note`, `#status`). "approves every reviewed ref" is unchanged in its `FILL_APPLY` payload assertion. "names a document that failed" now asserts the failure line from a `done` run whose `plannedDocuments` is the only source of the name. The upload-note test also asserts it precedes `#review-values` in DOM order |
| `background.spec.ts` | "fills exactly the approved refs…" (`:275`), "downloads only the approved documents…" (`:342`), "reports a failed download…" (`:393`), "keeps filling… when the bridge throws" (`:429`), "signed_out" (`:466`), "too_large" (`:489`), "keeps the plan one-shot…" (`:510`) | `send()` for `FILL_APPLY` now resolves with the ack; add a helper `settled(stub)` that waits until the stored `fillRun.status` is terminal, then assert on the run record and `fillCalls`. `fillCalls` is now one values call (with `documents: []`) followed by one call per document (`values: []`, one document). The download-before-fill ordering assertion is reversed: values call first, then download, then attach |
| `background.spec.ts` | "refuses to apply a plan that was never reviewed" (`:326`), "refuses to apply after the tab moved" (`:332`), "ignores a ref that was never in the plan" (`:317`), the two sender-guard tests (`:125,143`) | Unchanged in intent; sender-guard tests are extended to `FILL_STOP` and `FILL_STATE` (B14) |
| `page.spec.ts` | none | No change; P1–P4 are additions |
| `review.spec.ts` | none | No change |

### 6.2 Background (B)

| ID | Asserts |
|---|---|
| B1 | `FILL_APPLY` returns `{ok:true, runId}`; at ack time `fillRun` exists with `status:"running"`, `stepsTotal`, `stepsDone:0` |
| B2 | Step order: one values call (`documents: []`), then per document `download` then one page call (`values: []`, that one document), in plan order; no values call when no values are approved; `stepsTotal` matches |
| B3 | `stepsDone`, `current` and `updatedAt` advance per step; terminal `done` has `filled`, `attached`, `unanswered`, `mismatched`, `failures` equal to what today's `EveFillSummary` would have reported for the same fixture |
| B4 | The serialised `fillRun` contains none of the planned values, labels, file names or base64 (sentinel strings in the fixture) |
| B5 | `fillPlan` remains while running and is removed on `done`, `stopped` and `failed` |
| B6 | A second `FILL_APPLY` while `running` returns `{ok:false, error:"A fill is already running."}` and adds no page or bridge call |
| B7 | Two `FILL_APPLY` dispatched in the same tick (no await between) create exactly one run and one stepper |
| B8 | `FILL_STOP` while a download is pending: status goes `stopping` then `stopped`; when the download later resolves no attach call is made and its bytes appear nowhere in the page calls or in `fillRun`; values filled earlier are counted |
| B9 | `FILL_STOP` is idempotent when already `stopping`; a wrong `runId` and a finished run return `{ok:false}` |
| B10 | `FILL_STOP` immediately after the ack, before the first step: `stopped`, `filled: 0`, no page call |
| B11 | Tab URL changes between steps: `failed` with the page-moved sentence, counts so far kept, plan removed |
| B12 | A failed download is recorded with its reason (`signed_out`, `not_available`, `too_large`, `unattached`, mapping unchanged) and the next document step and the values still run |
| B13 | Reconcile: a persisted `running` run found at worker start becomes `failed` with the orphan sentence; `FILL_STATE` returns it; a run created by a concurrent `FILL_APPLY` is not clobbered |
| B14 | `FILL_STOP` and `FILL_STATE` from a content script or another URL are ignored (no response); `FILL_PLAN` while a run is active is refused; a `FILL_PLAN` after a terminal run removes `fillRun` |

### 6.3 Page (P) — additions to `page.spec.ts`, no product change expected

| ID | Asserts |
|---|---|
| P1 | `fill({values, documents: []})` then `fill({values: [], documents: [d]})` leaves the first call's values in place and attaches `d` |
| P2 | A values-only call attaches nothing and never touches a file input (click spy not called, `showPicker` not called) |
| P3 | A document-only call with empty `values` returns `filled: 0, attached: 1` and does not re-set or clear any value |
| P4 | Outlines and `unanswered` are recomputed per call and reflect the page at that call (required-empty outlined after the values step; cleared once answered) |

If any of these fail, that is the one place `page.ts` may change, and the change goes in the PR description.

### 6.4 Popup (U)

| ID | Asserts |
|---|---|
| U1 | Opening with a stored `running` run for the active tab renders V5 with no click: status text, "Step 1 of 2", `#stop` visible, `#apply` hidden, `#fill` disabled |
| U2 | Firing `onChanged` `running` → `done` re-renders to V8/V9 with the result list |
| U3 | `onChanged` for `area:"local"`, for another key, and for a run whose `tabId` is not the active tab does not change the view; an older `updatedAt` for the same `runId` is ignored |
| U4 | Fill click disables `#apply` synchronously and sends exactly one `FILL_APPLY` even on a double click in one tick; an "already running" ack shows no error |
| U5 | Stop click sends one `FILL_STOP{runId}`, disables `#stop`, shows "Stopping after this step…"; a second click sends nothing |
| U6 | Reopened `done` run with a `not_available` failure names "Resume" from `plannedDocuments` alone (no in-memory plan) |
| U7 | `stopped` renders the stopped sentence and the counts so far; `#fill` is enabled |
| U8 | DOM order: `#upload-note` and `#page-note` before `#review-values`; and across V0–V11 at most one filled primary (`.btn-primary`, or the class Flash chooses, defined once) is visible |
| U9 | A sensitive row shows the masked value and a badge with the text "Sensitive"; the badge class has no red token; the rest of the row text is unmasked-label |
| U10 | Focus lands on `#apply` after review, `#stop` after Fill, `#fill` after a terminal state, `#status` after Stop |
| U11 | **Asset and style contract** (reads files with `node:fs`; raw imports are already used by this spec): `popup.css` has an `@font-face` for each bundled file, every one `font-display: block`; `popup.html` has the two preload links with `crossorigin`; the three `.woff2` and both OFL files exist and are non-empty; each shared token equals the value in `apps/web/src/app/styles/index.css` (light and dark); the contrast table in §2.5 is recomputed from `popup.css` and passes; no computed or declared font-size below 12.5px; `#review-values` has no `max-height` or `overflow`; a `:focus-visible` rule with `2px`; a `prefers-reduced-motion` block |

### 6.5 Guardrails (G) — new `guardrails.spec.ts`

**G1 source scan** (reads every non-spec `src/*.ts`, `popup.html`, `popup.css`, `manifest.json` with `node:fs`):
- **No submit:** none of `requestSubmit`, `\.submit\(`, `form.submit`; `.click(` appears only in `page.ts` and exactly where it acts on a checkbox or radio (assert the count equals today's two call sites, `page.ts:491` and `:503`, so a third fails the test and forces a human look).
- **No file chooser:** none of `showPicker`, `showOpenFilePicker`, `\.click\(\)` on an `input[type=file]`; `<input type="file">` never appears in `popup.html`.
- **No AI:** none of `/openai|anthropic|claude|gemini|llm|gpt-|completion|embedding/i` in any scanned file, and no network primitive other than `fetch` in `eve-bridge.ts` (`XMLHttpRequest`, `WebSocket`, `sendBeacon`, `EventSource` forbidden everywhere).
- **Permissions:** `permissions` equals exactly `["activeTab","scripting","storage"]`; there is no `host_permissions`; `optional_host_permissions` is exactly `["http://*/*","https://*/*"]`.

**G2 spy test** (jsdom, loads `page.ts`): build a form with a submit button, a link, a text input, a checkbox, a radio and a file input; run the stepped sequence from P1 (values then one document) and spy on `HTMLFormElement.prototype.submit` and `.requestSubmit`, `HTMLAnchorElement.prototype.click`, `HTMLButtonElement.prototype.click`, `HTMLInputElement.prototype.click` (assert every call's `this` is a checkbox or radio, never a file or submit input), `HTMLInputElement.prototype.showPicker`, `window.open`, `globalThis.fetch`, and a `submit` listener on the form. Assert none fired and `location.href` is unchanged.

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
| F8 | V5 running values, step 1 of 3 |
| F9 | V6 running document, step 2 of 3 |
| F10 | V7 stopping |
| F11 | V8 done, clean |
| F12 | V9 done with notes (one `not_available` failure, one mismatch, two unanswered) |
| F13 | V10 stopped |
| F14 | V11 failed (orphan sentence) |
| F15 | V11 error ("No form fields found on this page.") |

Whether this list equals the earlier brief's fixture list is part of TC-1.

Extra rows:
- **200% text**: F4, F8, F12 at 360 light and dark, with root font-size 200% *and* with browser zoom 200%.
- **Focus**: F4 with focus visible on each of `#origin`, `#connect`, `#fill`, `#apply`; F8 on `#stop`; light and dark, 360.
- **Reduced motion**: F8 and F9 with `prefers-reduced-motion: reduce` emulated. Evidence is a computed-style readout (`animation-name: none`, no `transform` on `:active`) next to the capture, since a still cannot show motion.
- **Forced colours** (Windows high contrast): F4 and F8 once, to prove the focus outline and edges survive.

### 7.2 Visual checklist (every item answered yes or no in the PR)

1. Fonts: Geist and Bricolage render (check the title glyphs against the app), no fallback flash on first paint, `font-display: block` in the delivered CSS.
2. Tokens: light and dark match `index.css`; dark follows the OS; the CSS has no hex or rgb colour literals.
3. 360px wide, 16px gutters, no horizontal scroll at 320px.
4. Body 14px, no text below 12.5px anywhere (including badge and step counter).
5. Title is Bricolage 20px; nothing else uses Bricolage.
6. Review is stacked rows: hairline between, **no outer box, no inner scroll**, values in full (F5 proves it).
7. Safety notes sit above the list, upload note only when a document is planned.
8. Sensitive badge is quiet (muted on muted, text "Sensitive"), value still masked.
9. Status panel: icon plus text, tone on the icon only, text is never coloured, meaning is clear in greyscale.
10. Exactly one filled cobalt primary per view (V0–V11), everything else outline; cobalt appears nowhere else but focus.
11. 2px focus ring on every control, visible on both grounds, never clipped by the panel or hidden under the sticky bar.
12. Sticky bar: one button, hairline top, clears the home-indicator inset, becomes static under 480px tall.
13. Reduced motion: no spinner rotation, no press scale, no transitions.
14. 200% text: nothing clipped or overlapping, buttons wrap, rows stay legible, the bar does not trap content.
15. Copy: every string is in §5; no value appears in a status line.

## 8. Merge criteria and who merges

Merge only when **all** hold:

1. `pnpm --filter @eve/extension typecheck`, `build` and `test` pass; the diff-scoped checks the repo's handoff step requires (last two commits on `feat/apply-anyway`: "check only what the diff affects before handoff") pass.
2. B1–B14, P1–P4, U1–U11, G1 and G2 exist and pass; every test listed in §6.1 as changed is changed, none deleted to make the suite green.
3. G1 is green with no allow-list widened. In particular the permission list is unchanged and `.click(` call sites in `page.ts` are still the two checkbox/radio ones.
4. `git diff` touches only the files in §0's table, plus the evidence attachment. No `apps/web`, `apps/api` or `eve-bridge.ts` change.
5. The contact sheet and the checklist in §7 are attached, with the TC items from §9 each marked confirmed or carried as a stated default.
6. The §0 reconcile against the original consolidated brief is done and noted in the PR (which IDs, strings or fixtures differed, and what won).
7. The PR description says plainly what was not verified. A TC item that turned out to be wrong is a finding to report, not something to paper over.

**The Sonnet lead merges.** Flash opens the PR from a branch off current `origin/main` and does not merge. Opus does design review and QA against §7 before the lead merges. Model roles follow the project memory ("Sonnet lead, Opus design/QA, Flash 4.1 implements").

## 9. To-confirm register

| ID | Item | Default if unconfirmed |
|---|---|---|
| TC-1 | The original consolidated behaviour brief, its B/P/U numbering and meaning, its exact new copy strings and its fixture list are not available here. Everything marked DRAFT, and the B/P/U/G split and F1–F15 list, is my reconstruction | Use this file's versions, reconcile as in §8.6 |
| TC-2 | Chrome's popup size cap (taken as 800×600 from general knowledge, not measured here) and how a 200% zoom behaves in a popup | Sticky bar becomes static under 480px tall |
| TC-3 | Whether `<link rel="preload">` removes the `font-display: block` wait in an extension popup | Keep the preload |
| TC-4 | Legal read of redistributing fontsource-subset OFL files | Ship the unmodified OFL texts and copyright lines as in §2.2 |
| TC-5 | `"minimum_chrome_version": "111"` in the manifest (OKLCH, `color-mix`; `storage.session` needs 102). Not tested against an older Chrome | Add it |
| TC-6 | MV3 worker survives a long awaited `executeScript`/download; the popup's `FILL_STATE` wakes a dead worker so reconcile runs | Behaviour in §4.6 stands; confirm manually with a 20s+ download |
| TC-7 | `chrome.storage.session` is readable from the popup by default and `onChanged` fires there for the `session` area | Assumed; U1–U3 stub it, so confirm once in a real build |
| TC-8 | `--field-edge` value under `prefers-contrast: more` is not measured | Reuse the overridden `--muted-foreground` |
| TC-9 | Edge popup parity with Chrome (width, height, zoom, preload) | Test in Chrome; note Edge as untested |
| TC-10 | The design-spec "Status vocabulary" referenced by DESIGN.md rule 5 is not in this checkout; the icon mapping in §2.4 is drawn from DESIGN.md rule 5 and "status colours only when they carry meaning" | Use §2.4's mapping |
| TC-11 | How the contact sheet is produced and where evidence is stored (no repo convention found; `apps/e2e` uses Playwright 1.64.1 but is the web app's suite) | Throwaway harness, attached to the PR only |
| TC-12 | 16px between sections (the app uses 28px), `scroll-padding-bottom: 5rem` at 200% text | Confirm on F4/F5/F12 captures |
