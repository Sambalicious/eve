# EPIC-0003 design spec: Eve landing page (r1)

r1: folds in the Candidate-approved copy deck (new headline, 20-word subhead, section 6 contact line, C-LAND-STOPS-1 wording, three new IDs).

Inputs: `prd.md` (binding), `DESIGN.md` (binding), `copy-deck.md` (binding for strings), `inspiration.md`, `apps/web/src/app/styles/index.css`, EPIC-0002 `design-spec.r2.md` S14 (public Privacy layout), shipped copy in `apps/web/src/entities/*/model/*copy.ts`.

**Strings: `copy-deck.md` is the authoritative source.** The copy tables in section 3 mirror it for layout and claims mapping. If the two ever disagree, the copy deck wins and this spec is corrected.

Mode: Persuade, inside an Operate product's visual world. DESIGN.md wins wherever taste and the system disagree.

## 1. TL;DR

One public page at `/` (and `/about`), outside the app shell, built from DESIGN.md tokens only: white ground, cool mono neutrals, cobalt on the one primary button, focus and links. Seven sections separated by single hairline ledger rules, nothing boxed twice. A sticky public header holds the wordmark, a "How access works" text link and an outline "Sign in" button. The hero is centred and static (approved headline "Applies for you. Asks instead of guessing.", painted at full opacity as the LCP element), with the page's one filled "Sign in" button and a "How access works" link. Below it sits the hero product frame: a muted HTML and inline-SVG rendering of one Application with made-up data (Quillmoor, Senior Frontend Engineer, requisition QM-2047). It plays six scenes in 3,260 ms using only `transform` and `opacity`, then rests on its end state. Replay fades the content out over 150 ms, cancels every animation, and starts a fresh run. The sequence pauses on hover (fine pointers), on window blur, when the tab is hidden and when the frame leaves the viewport. Screen readers get a visually hidden text summary and no live announcements. Sections 3 to 6 reveal once (8 to 12px, 240 to 280ms, 50 to 60ms stagger) through CSS transitions toggled by one IntersectionObserver. Under reduced motion everything renders in its end state, Replay is hidden and reveals are off. No animation library: WAAPI plus CSS, about 2.5 KB of motion code. All copy has C-LAND IDs, comes from `copy-deck.md`, and maps to the claims table in section 3.3. Section 6 adds one `mailto:` contact line, omitted when no operator email is configured. Open items: the header link and outline header button resolve a conflict between the brief and AC 1.2 / 1.3; access claims depend on unshipped EPIC-0002 invites; the public Privacy layout this page shares is specified in EPIC-0002 but not built yet.

Decisions that differ from the brief, with the reason:

| Brief said | This spec does | Why |
|---|---|---|
| Header Sign in is "the one primary" | Header Sign in is **outline**; the hero and closing Sign in are the filled primary | PRD AC 1.3: "The header button is never filled." At the top of the page the header and hero buttons share the viewport, so only one can be filled. |
| Hero may animate `clip-path` | `transform` and `opacity` only | PRD AC 3.7 lists clip-path as forbidden. |
| "Map to a row in the PRD's claims table" | The claims table lives in this spec (3.3) | PRD AC 2.1 assigns the table to the design spec; the PRD has none. |
| "Pause on focus" | Pause on window blur; Replay focus does not pause | The frame is `aria-hidden` and contains nothing focusable. Pausing when Replay takes focus would freeze the replay the user just asked for. |

## 2. Page anatomy

### 2.1 Shared frame

| Item | Value | Source |
|---|---|---|
| Container | `max-width: 1120px; margin-inline: auto; padding-inline: 16px` (24px from `lg`) | DESIGN.md gutter and list width |
| Text column | `max-width: 760px` for every paragraph and heading block | DESIGN.md reading width, PRD AC 1.6 |
| Breakpoints | `md` 768px, `lg` 1024px (Tailwind defaults already in use) | |
| Ground | `--background` for the whole page, header included | DESIGN.md World |
| Ledger rule | `border-top: 1px solid var(--border)` on sections 3 to 6 and the footer. The rule spans the container width, not the viewport, so it lines up with content edges. The hero's bottom edge is the top rule of section 3. | DESIGN.md signature move, PRD AC 1.2 |
| Radius | 10px controls (`rounded-lg`), 12px panels (`rounded-xl`) | DESIGN.md |
| Elevation | None on content, the hero frame included | PRD AC 1.5 |

Vertical spacing for the public sections is larger than the app's 28px section gap, because this page is read once and top to bottom rather than scanned daily. The ledger rule, the 16px header-to-content rule inside small blocks and the type roles stay as DESIGN.md defines them. See proposal P2 in section 12.

### 2.2 Public header (shared with Privacy S14)

A new `PublicHeader` widget, used by this page and by the signed-out Privacy page when EPIC-0002 S14 is built (S14 specifies "logo header, 760px column, 'Sign in' link"; today `/privacy` still sits behind `RequireSession` in `routes.tsx`, so there is no built public layout to copy yet).

- `<header class="public-header">`, `position: sticky; top: 0; z-index: 10; height: calc(56px + env(safe-area-inset-top)); padding-top: env(safe-area-inset-top)`. 56px matches `--header-height: calc(var(--spacing) * 14)` and the existing `scroll-padding-top` rule in `index.css`.
- Background `color-mix(in oklch, var(--background) 80%, transparent)` with `backdrop-filter: blur(12px) saturate(1.5)`, the same recipe as `.app-header`. Solid `--background` under `prefers-reduced-transparency: reduce`.
- Bottom border transparent at the top of the page, fading to `--border` over the first 32px of scroll with the existing `header-edge` keyframes and `animation-timeline: scroll(root)`. Browsers without scroll timelines show the border at all times (current `.app-header` fallback).
- Inner row: the shared container, `display: flex; align-items: center; justify-content: space-between`.
  - Left: `Wordmark` (`shared/ui/logo.tsx`, cobalt mark plus "Eve" in Bricolage Grotesque 22px), wrapped in `<a href="/">`.
  - Right, gap 8px (16px from `md`): text link "How access works" (14px, 500, `--muted-foreground`, hover `--foreground`), then `Button variant="outline"` "Sign in" (`h-8`, `h-10` on coarse pointers).
- Below 360px wide the header link is hidden (`max-[359px]:hidden`); the identical hero link sits right below it. This keeps the header on one line at 320px and at 400% zoom (AC 6.7).

### 2.3 At 1280px (container 1120px, gutter 24px from a 1280 viewport leaves 80px margins)

```
y=0     ┌──────────────────────────────────────────────── 1120 ─┐
        │ (e) Eve                    How access works  [Sign in]│ header 56, sticky
y=56    └───────────────────────────────────────────────────────┘
        88
        │                 Applies for you.                   │  h1, centred, max 760
        │             Asks instead of guessing.              │  56/1.05, 2 lines = 118
        20
        │   Eve finds roles you can be hired for and writes   │  subhead, centred, max 620
        │   resumes from your record. At most five ...        │  18/1.5, 2 lines = 54
        32
        │            [■ Sign in ■]   How access works ↓       │  40 tall, gap 24
        16
        │              Access is by invite only.              │  13/1.45 muted = 19
        56
        │  ┌──────────────────── 960 ──────────────────────┐  │
        │  │ Example. Made-up company and role.            │  │  frame strip 36
        │  ├───────────────────────────────────────────────┤  │
        │  │ left 528                │ right 352           │  │  padding 24, gap 32
        │  │ posting, 5 rules, Match │ email, resume, status│  │  height ≈ 432
        │  └───────────────────────────────────────────────┘  │
        12
        │                                   Paused  ↺ Replay │  32, right edge of frame
        96
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━  ledger rule
        96
        How Eve works                                          h2 32/1.15
        40
        01      │ 02      │ 03      │ 04      │ 05             5 columns × 224
        title   │ title   │ title   │ title   │ title          hairline border-left
        sentence│ sentence│ sentence│ sentence│ sentence       between columns
        96
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
        96
        When Eve stops and asks                                h2
        12
        intro (max 640)                                        16/1.55 muted
        40
        ─ item   ─ item   ─ item                               3 × 352, gap 32
        ─ item   ─ item   ─ item                               hairline on top of each item
        ─ item   ─ item   ─ item
        32
        closing promise line (max 760)                         16/1.5, 500
        96
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
        96
        Limits you control   │ term 200  │ value                 split: 320 | 64 | 736
        intro (320 wide)     │───────────┼──────────             5 rows, hairline between
                             │ term      │ value                 rows, py 16
        96
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
        96
        How access works                                       h2, left aligned, max 760
        16
        invite / no sign-up / contact* / got an invite         16/1.55, 12 between
        24                                                     *omitted if no operator email
        data line with Privacy page link                       14/1.5 muted
        32
        [■ Sign in ■]                                          40 tall
        96
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
        32
        (e) Eve                                       Privacy  footer row
        40
        E  V  E   (outline, aria-hidden, 1120 × 336)           decorative, static
        0 (page ends at the SVG's bottom edge plus safe-area inset)
```

Hero frame columns at 1280: frame `max-width: 960px`, inner padding 24px, inner width 912px, grid `528px 32px 352px` (`grid-template-columns: minmax(0, 33fr) minmax(0, 22fr); column-gap: 32px`).

Section 3 at 1280: `grid-template-columns: repeat(5, minmax(0, 1fr))`. Each column has `padding-inline: 20px` and `border-left: 1px solid var(--border)`; the first column has `padding-left: 0; border-left: 0`. Inside a column: step number, 16px, title, 8px, sentence (inspired by Mora "Three steps" and Browserbase "Zero setup": ruled columns, small numbers, verb-first titles).

Section 4 at 1280: `grid-template-columns: repeat(3, minmax(0, 1fr)); column-gap: 32px`. Each item: `border-top: 1px solid var(--border); padding-block: 14px; display: flex; gap: 12px`, a 16px Lucide icon in `--muted-foreground`, then the text (mymind promises and Square "peace of mind": one quiet icon, one plain line).

Section 5 at 1280: `grid-template-columns: 320px minmax(0, 1fr); column-gap: 64px`. The `<dl>` rows use `grid-template-columns: 200px minmax(0, 1fr); column-gap: 24px; padding-block: 16px`, with `border-top` on every row except the first. The first row's top aligns with the h2's cap height (`margin-top: 6px` on the `dl`). This reuses the `Section layout="split"` idea at a wider left column.

Section 6 at 1280 sits left-aligned in the container with `max-width: 760px` (Dovetail "One last thing": a short data statement directly before the closing button). Paragraph order: C-LAND-ACCESS-1, ACCESS-2, ACCESS-CONTACT, ACCESS-3. The contact paragraph uses the same 16/1.55 style; its `mailto:` link is styled like the inline Privacy page link. The visible text is the address itself, so it needs no `aria-label`. It wraps with `overflow-wrap: anywhere` so a long address can't cause horizontal scroll at 320px. It is rendered only when the deploy config supplies an operator email; with none, the paragraph is absent from the DOM, not hidden, and the 12px paragraph gap closes. The hero note stays without a link, so the hero keeps one action and one jump.

### 2.4 At 768px (container 736px, gutter 16px)

| Block | Layout | Spacing |
|---|---|---|
| Header | Same as 1280, gap 16px | 56 |
| Hero | Centred, h1 44/1.08 (2 to 3 lines), subhead 17/1.5 max 600, buttons in one row | pt 64, h1 to subhead 16, subhead to buttons 28, buttons to note 12, note to frame 48, frame to Replay 12, pb 72 |
| Hero frame | Full container width 736, padding 20, grid `minmax(0, 7fr) minmax(0, 5fr)` gap 24 (about 396 and 276), still two columns | height ≈ 456 |
| Section 3 | Rows, not columns: each step is `grid-template-columns: 56px minmax(0, 1fr)`, number in the first column, title and sentence in the second. `border-top` between rows, `padding-block: 20px`. Five rows avoid the orphan a two-column grid would leave. | pt/pb 72, h2 to content 32 |
| Section 4 | 2 columns, gap 24 (356 each); the ninth item sits alone in the left column | pt/pb 72 |
| Section 5 | Stacked: h2 and intro, 32, then the `dl` with rows `180px minmax(0, 1fr)` | pt/pb 72 |
| Section 6 | Same as 1280 | pt/pb 72 |
| Footer | Same row; outline wordmark 736 × 221 | pt 24, row to SVG 32 |

### 2.5 At 360px (container 328px, gutter 16px)

| Block | Layout | Spacing |
|---|---|---|
| Header | Wordmark, link and outline button on one line (60 + 118 + 72 + 16 gaps fits 328). Button and link targets are 40 tall on coarse pointers. | 56 |
| Hero | Left-aligned text (centred long lines are hard to read on a phone). h1 36/1.1, 3 lines. Subhead 16/1.5. Primary "Sign in" full width, 44 tall. "How access works" link centred below it in a 44px tall hit area. | pt 40, h1 to subhead 16, subhead to button 24, button to link 4, link to note 4, note to frame 40, frame to Replay 12, pb 56 |
| Hero frame | One column, 328 wide, padding 16. Rules reduced from five to three (Location, Pay, Hours). Order: posting, rules, Match, resume block (fact above line), status, email slot at the bottom. Same six-scene story (AC 8.2). | height ≈ 648 |
| Section 3 | Rows; number above the title (number, 8, title, 6, sentence), `border-top` between rows, py 20 | pt/pb 56, h2 to content 24 |
| Section 4 | One column of items | pt/pb 56 |
| Section 5 | `dl` rows stack term above value (gap 4), py 14 | pt/pb 56 |
| Section 6 | Closing "Sign in" full width, 44 tall | pt/pb 56 |
| Footer | Row stays; outline wordmark 328 × 98 | pt 24, row to SVG 24 |

At 1280 × 800 the frame top lands at y = 499 (56 + 88 + 118 + 20 + 54 + 32 + 40 + 16 + 19 + 56). The r1 subhead is 2 lines at 1280 instead of 3, which moves the frame up 27px. The frame is about 432 tall, so 301px (70%) shows on load and the sequence starts without scrolling. The h1 stays 2 lines: `text-wrap: balance` breaks the 42-character headline after "Applies for you." At 768 the h1 is 2 lines and the subhead 2 lines. At 360 the h1 is 3 lines and the subhead 3 lines (about 41 characters a line at 16px in 328px), 2 lines fewer than r0. At 360 × 780 the frame top lands near y = 483 and the frame is about 648 tall, so about 46% shows; the sequence waits for a short scroll, which is the intended behaviour of AC 3.4. Section 3 is below the fold at all three widths.

Frame heights are content heights, not fixed heights. Every scene element is in normal flow from first paint, at its final size, with only `opacity` and `transform` changed. The box therefore has its final size before the sequence starts, and text-spacing overrides (AC 6.7) grow it instead of clipping it. Overlapping states (the two status badges) share one grid cell (`grid-area: 1 / 1`).

### 2.6 Type scale for this page

Faces and weights come from DESIGN.md. Sizes above the app's 30/36px page title are a marketing extension (proposal P2).

| Role | Face | 1280 | 768 | 360 | Weight / tracking |
|---|---|---|---|---|---|
| Hero h1 | Bricolage Grotesque | 56 / 1.05 | 44 / 1.08 | 36 / 1.1 | 600, -0.02em, `text-wrap: balance` |
| Hero subhead | Geist | 18 / 1.5 | 17 / 1.5 | 16 / 1.5 | 400, `--muted-foreground` |
| Section h2 | Bricolage Grotesque | 32 / 1.15 | 28 / 1.15 | 26 / 1.15 | 600, -0.02em |
| Step title (h3), limit term (`dt`) | Geist | 15 / 1.4 | 15 / 1.4 | 15 / 1.4 | 600, -0.01em (DESIGN section title) |
| Paragraphs | Geist | 16 / 1.55 | 16 / 1.55 | 16 / 1.55 | 400 |
| Step sentence, list items, `dd` | Geist | 14 / 1.5 | 14 / 1.5 | 14 / 1.5 | 400 (DESIGN body) |
| Step number | `ui-monospace` | 12.5 | 12.5 | 12.5 | 400, `--muted-foreground`, tabular |
| Notes, data line | Geist | 13 / 1.45 | 13 / 1.45 | 13 / 1.45 | 400, muted (DESIGN secondary) |
| Hero frame text | Geist | 13 / 1.45, labels 12.5 | same | same | as the app |

## 3. Copy

Strings come from `copy-deck.md`, the authoritative source; each C-LAND ID below maps to one `landing.*` key there. They use the app's own labels ("Blocked Application", "Confirmed Submission", "Activation Gate", "Unverified", "Strong core Match") so an invitee sees the same words after sign-in (AC 2.8). Straight quotes, no em dashes. Every product claim carries a claim ID (`K-*`) that maps to section 3.3.

### 3.1 Copy catalogue

| ID | Element | Copy | Claims |
|---|---|---|---|
| C-LAND-META-TITLE | `<title>`, `og:title`, `twitter:title` (52 characters) | Eve, the job assistant that asks instead of guessing | K-ASK |
| C-LAND-META-DESC | meta description, `og:description` (131 characters) | Eve finds roles you can be hired for, writes resumes from your own record and applies up to five times a day. Access is by invite. | K-ELIG, K-DOCS, K-CAP, K-INVITE |
| C-LAND-META-IMG | Text set in the 1200 × 630 social image | The Eve wordmark above "Applies for you. Asks instead of guessing." | K-SUBMIT, K-ASK |
| C-LAND-META-IMG-ALT | `og:image:alt`, `twitter:image:alt` | The Eve wordmark above the line "Applies for you. Asks instead of guessing." | K-SUBMIT, K-ASK |
| C-LAND-HOME-NAME | Header and footer wordmark link, `aria-label` | Eve, home | |
| C-LAND-SKIP | Skip link | Skip to content | |
| C-LAND-HDR-LINK | Header text link | How access works | |
| C-LAND-HDR-SIGNIN | Header outline button | Sign in | K-INVITE |
| C-LAND-HDR-DASH | Header outline button, `/about` with a session (AC 10.4) | Open dashboard | |
| C-LAND-H1 | Hero `h1` (approved, 42 characters) | Applies for you. Asks instead of guessing. | K-SUBMIT, K-ASK |
| C-LAND-SUB | Hero subhead (20 words, 106 characters) | Eve finds roles you can be hired for and writes resumes from your record. At most five applications a day. | K-ELIG, K-DOCS, K-CAP |
| C-LAND-CTA | Hero filled button | Sign in | K-INVITE |
| C-LAND-CTA-ACCESS | Hero text link to `#access` | How access works | |
| C-LAND-HERO-NOTE | Muted line under the buttons | Access is by invite only. There is no sign-up. | K-INVITE, K-NOSIGNUP |
| C-LAND-FRAME-LABEL | Strip at the top of the frame, always visible | Example. Made-up company and role. | |
| C-LAND-FRAME-SR | Visually hidden summary beside the frame | See 4.7. | K-DISC, K-ELIG, K-UNVER, K-MATCH, K-DOCS, K-CONFIRM, K-EMAIL |
| C-LAND-REPLAY | Ghost button under the frame, visible text | Replay | |
| C-LAND-REPLAY-NAME | Its accessible name (`aria-label`) | Replay animation | |
| C-LAND-PAUSED | Muted label left of Replay while paused by hover | Paused | |
| C-LAND-STEPS-TITLE | Section 3 `h2` | How Eve works | |
| C-LAND-STEP-1-T | Step 01 title | Find postings | K-DISC |
| C-LAND-STEP-1-B | Step 01 sentence | Eve reads employer job boards on Greenhouse, Lever and Ashby, remote job boards, and any link you paste. | K-DISC, K-PASTE |
| C-LAND-STEP-2-T | Step 02 title | Check Eligibility and Match | K-ELIG |
| C-LAND-STEP-2-B | Step 02 sentence | It checks each posting against your rules for location, sponsorship, pay, hours and industry, then against your Career Profile. Rules a posting doesn't address are marked Unverified. | K-ELIG, K-UNVER, K-MATCH |
| C-LAND-STEP-3-T | Step 03 title | Write Tailored Documents | K-DOCS |
| C-LAND-STEP-3-B | Step 03 sentence | It writes a resume and cover letter for each role from your Career Profile alone. It can reorder and rephrase your facts. It never invents skills, metrics, dates, titles or qualifications. | K-DOCS |
| C-LAND-STEP-4-T | Step 04 title | Apply | K-SUBMIT |
| C-LAND-STEP-4-B | Step 04 sentence | It fills in the form and submits it, at most five times a day. An Application counts as a Confirmed Submission only with evidence such as a confirmation page or an application ID. | K-SUBMIT, K-CAP, K-CONFIRM |
| C-LAND-STEP-5-T | Step 05 title | Report by email | K-EMAIL |
| C-LAND-STEP-5-B | Step 05 sentence | You get an email for every Confirmed Submission and every Blocked Application, with links to the exact documents and answers used. | K-EMAIL |
| C-LAND-STOPS-TITLE | Section 4 `h2` | When Eve stops and asks | K-ASK |
| C-LAND-STOPS-INTRO | Section 4 intro | Some answers belong to you. When Eve reaches one, it pauses that Application, marks it Blocked and emails you. It doesn't guess. | K-ASK, K-BLOCKED, K-EMAIL |
| C-LAND-STOPS-1 | Item, icon `MessageCircleQuestionMark` | A required question with no Approved Answer yet | K-BLOCKED |
| C-LAND-STOPS-2 | Item, icon `LogIn` | A login to an employer site | K-BLOCKED |
| C-LAND-STOPS-3 | Item, icon `MailCheck` | Email verification | K-BLOCKED |
| C-LAND-STOPS-4 | Item, icon `ShieldQuestionMark` | A CAPTCHA | K-BLOCKED |
| C-LAND-STOPS-5 | Item, icon `ClipboardList` | An assessment or test | K-BLOCKED |
| C-LAND-STOPS-6 | Item, icon `Signature` | A declaration you would have to sign | K-BLOCKED |
| C-LAND-STOPS-7 | Item, icon `IdCard` | A request for personal data, such as bank details or an ID number | K-BLOCKED |
| C-LAND-STOPS-8 | Item, icon `Building` | A second application at the same company | K-BLOCKED |
| C-LAND-STOPS-9 | Item, icon `FileExclamationPoint` | A form it can't finish | K-BLOCKED |
| C-LAND-STOPS-CLOSE | Line after the list (16px, 500) | Eve doesn't create accounts, solve CAPTCHAs, take assessments or sign declarations for you. | K-NEVER |
| C-LAND-LIMITS-TITLE | Section 5 `h2` | Limits you control | |
| C-LAND-LIMITS-INTRO | Section 5 intro (left column) | Nothing goes out on its own until you've checked Eve's work. | K-GATE |
| C-LAND-LIMIT-1-T | `dt` | Daily cap | K-CAP |
| C-LAND-LIMIT-1-B | `dd` | Up to five automatic Applications a day. It's a ceiling, not a target. | K-CAP |
| C-LAND-LIMIT-2-T | `dt` | Activation Gate | K-GATE |
| C-LAND-LIMIT-2-B | `dd` | You approve your Career Profile and five complete sample Applications before Eve sends anything by itself. | K-GATE |
| C-LAND-LIMIT-3-T | `dt` | Pause | K-PAUSE |
| C-LAND-LIMIT-3-B | `dd` | One switch stops all of your automation until you turn it back on. | K-PAUSE |
| C-LAND-LIMIT-4-T | `dt` | Cost ceiling | K-COST |
| C-LAND-LIMIT-4-B | `dd` | Running costs are capped at USD 50 a month. Paid automation pauses before that limit is crossed. | K-COST |
| C-LAND-LIMIT-5-T | `dt` | Outcomes | K-OUTCOME |
| C-LAND-LIMIT-5-B | `dd` | You record replies from employers yourself. Eve doesn't read your inbox. | K-OUTCOME |
| C-LAND-ACCESS-TITLE | Section 6 `h2`, `id="access-title"` | How access works | |
| C-LAND-ACCESS-1 | Paragraph | Eve is invite-only. The person who runs this installation invites people by their Google account email. | K-INVITE |
| C-LAND-ACCESS-2 | Paragraph | There's no sign-up form and no waitlist. Without an invite, sign-in won't let you in. | K-NOSIGNUP |
| C-LAND-ACCESS-CONTACT | Paragraph with inline `mailto:` link. Link text is `{operator_email}`, href `mailto:{operator_email}`, from deploy config, never hard-coded. If no operator email is configured, the whole paragraph is omitted. | No invite? You can email the person who runs Eve at {operator_email}. | K-INVITE |
| C-LAND-ACCESS-3 | Paragraph | Got an invite? Sign in with the Google account it was sent to. | K-INVITE |
| C-LAND-ACCESS-DATA | Muted line, link text "Privacy page" to `/privacy` | Eve sends career data to an AI provider only after you approve that provider and its terms. The Privacy page has the details. | K-AI |
| C-LAND-ACCESS-CTA | Closing filled button | Sign in | K-INVITE |
| C-LAND-FOOT-PRIVACY | Footer link | Privacy | |

Words that never appear anywhere on the page, including the frame and meta tags (AC 2.4, 2.5, 2.7): sign up (as an action), join, waitlist (except "no waitlist"), free, trial, pricing, plan, team, interview guaranteed, faster, save time, LinkedIn, Workday, browser extension, any count, percentage or testimonial outside the clearly labelled fictional frame.

### 3.2 Hero frame copy (fictional, labelled as an example)

| ID | Copy |
|---|---|
| C-LAND-F-ROLE | Senior Frontend Engineer |
| C-LAND-F-COMPANY | Quillmoor |
| C-LAND-F-META | Remote, EMEA · USD 4,800 to 6,200 a month · Found on Ashby |
| C-LAND-F-REQ | QM-2047 (mono) |
| C-LAND-F-ELIG-TITLE | Eligibility |
| C-LAND-F-RULES | Location "Met", Sponsorship "Not applicable", Pay "Met", Hours "Unverified", Industry "Met" (labels from `entities/job-posting/model/copy.ts`) |
| C-LAND-F-MATCH | Strong core Match |
| C-LAND-F-MATCH-LINE | 4 of 5 core responsibilities backed by a fact (80%). (format of C-MATCH-2) |
| C-LAND-F-FACT-LABEL | From your Career Profile |
| C-LAND-F-FACT | Led the move of a checkout app from Angular to React and cut the bundle from 1.4 MB to 610 KB. |
| C-LAND-F-LINE-LABEL | In the tailored resume |
| C-LAND-F-LINE | Led a checkout rebuild in React, cutting the bundle from 1.4 MB to 610 KB. Split into four chunks for the stagger: "Led a checkout rebuild" / "in React," / "cutting the bundle" / "from 1.4 MB to 610 KB." |
| C-LAND-F-STATUS-LABEL | Status |
| C-LAND-F-STATUS-1 | Prepared for you |
| C-LAND-F-STATUS-2 | Confirmed Submission |
| C-LAND-F-EVIDENCE | Confirmed by confirmation page |
| C-LAND-F-MAIL-FROM | Eve |
| C-LAND-F-MAIL-TIME | 10:42 |
| C-LAND-F-MAIL-SUBJECT | Applied: Senior Frontend Engineer at Quillmoor (QM-2047) (format of E1 in EPIC-0001 design-spec r4) |
| C-LAND-F-MAIL-PRE | Your Application was submitted and the employer's receipt is confirmed. |

The tailored line keeps both numbers and the employer-neutral facts of the profile fact; only the wording changes. That is the point of the scene: rephrase, never invent. The made-up person has no name on screen.

### 3.3 Claims table (AC 2.1)

Status is as of `main` at commit `14e50c4` (21 Oct 2026). "Shipped" means built and merged for the single owner Candidate. QA checks each row against the running app before release.

| Claim | Exact copy | Source | Shipped? |
|---|---|---|---|
| K-DISC | "employer job boards on Greenhouse, Lever and Ashby, remote job boards" | CONTEXT.md Job Source, Discovery; EPIC-0001 slice 3 (`apps/api/src/discovery/sources/ats-readers.ts`, `remote-boards.ts`) | Yes. No board is named (AC 2.6). |
| K-PASTE | "and any link you paste" | CONTEXT.md Discovery ("Pasted links are processed on demand"); `features/paste-job-link` | Yes |
| K-ELIG | "checks each posting against your rules for location, sponsorship, pay, hours and industry"; subhead "Eve finds roles you can be hired for" | CONTEXT.md Eligibility; EPIC-0002 Job Preferences make rules per Candidate | Yes for the owner. Per-Candidate rules are EPIC-0002 slice B, not shipped. |
| K-UNVER | "Rules a posting doesn't address are marked Unverified" | CONTEXT.md Unverified | Yes |
| K-MATCH | "then against your Career Profile"; frame "Strong core Match" | CONTEXT.md Match | Yes |
| K-DOCS | "from your Career Profile alone ... never invents skills, metrics, dates, titles or qualifications"; subhead "writes resumes from your record"; meta "writes resumes from your own record" | CONTEXT.md Scope and authority, Tailored Document; EPIC-0001 slice 4 | Yes |
| K-SUBMIT | "fills in the form and submits it"; "Applies for you" | CONTEXT.md Applications; EPIC-0001 slice 5 | Yes, owner only. QA to confirm Lever and Ashby forms submit, since the form agent is off by default and work answers fill only schema-matched Greenhouse fields (commit `a761182`). If they don't, keep the copy: unsubmittable forms become Blocked, which the page already says. |
| K-CAP | subhead "At most five applications a day"; "at most five times a day"; meta "up to five times a day"; "Daily cap ... a ceiling, not a target" | CONTEXT.md ("At most five automatic submissions per WAT calendar day. The cap is a ceiling, not a quota"); `DAILY_CAP = 5` | Yes |
| K-CONFIRM | "counts as a Confirmed Submission only with evidence such as a confirmation page or an application ID" | CONTEXT.md Confirmed Submission | Yes |
| K-EMAIL | "an email for every Confirmed Submission and every Blocked Application, with links to the exact documents and answers used" | CONTEXT.md Dashboard and email; EPIC-0001 slice 6 | Yes for the owner. Invitee emails are EPIC-0002 slice F, not shipped. |
| K-ASK | h1, social image and alt "Asks instead of guessing"; title "asks instead of guessing"; "When Eve stops and asks"; "It doesn't guess" | CONTEXT.md ("The assistant never guesses an answer, completes an assessment, or signs a declaration") | Yes |
| K-BLOCKED | The nine items in section 4 | CONTEXT.md Blocked Application (nine reasons), `blockedReasonLabel` | Yes |
| K-NEVER | "doesn't create accounts, solve CAPTCHAs, take assessments or sign declarations" | CONTEXT.md Scope and authority; login, CAPTCHA, assessment and declaration are Blocked reasons; PRD AC 2.4 | Yes |
| K-GATE | "five complete sample Applications before Eve sends anything by itself"; "Nothing goes out on its own until you've checked Eve's work" | CONTEXT.md Activation Gate | Yes for the owner. Per-Candidate gate is EPIC-0002 slice E. |
| K-PAUSE | "One switch stops all of your automation" | CONTEXT.md Data and cost; `features/toggle-global-pause`; EPIC-0002 D7 to D9 (per-Candidate pause) | Yes for the owner (global pause). Per-Candidate pause is EPIC-0002 slice D. |
| K-COST | "capped at USD 50 a month. Paid automation pauses before that limit is crossed" | CONTEXT.md ("Operating cost ceiling: USD 50 per month ... Paid automation pauses before the ceiling is crossed"); EPIC-0001 slice 7 (commit `26c498c`); EPIC-0002 D2 | Yes. The page calls it running costs, not the reader's costs. |
| K-OUTCOME | "You record replies from employers yourself. Eve doesn't read your inbox." | CONTEXT.md Outcome; Dashboard and email ("The MVP does not read Gmail") | Yes |
| K-AI | "sends career data to an AI provider only after you approve that provider and its terms" | CONTEXT.md Data and cost; `features/approve-ai-provider` | Yes |
| K-INVITE | "invite-only ... invites people by their Google account email"; "Sign in with the Google account it was sent to"; "No invite? You can email the person who runs Eve" | EPIC-0002 PRD r2 (invites, 14-day expiry, Google sign-in) | **No.** Today sign-in accepts one bound Google account (`apps/api/src/auth/sign-in-decision.ts`). Blocks production release under AC 2.2 until EPIC-0002 slice C ships. Build can proceed. |
| K-NOSIGNUP | "no sign-up form and no waitlist" | EPIC-0002 non-goals | True today and after EPIC-0002. |

Rows marked "owner only" are true for the person who runs the installation but not yet for an invitee. The page speaks to invitees ("you"), so the honest release point for every row is EPIC-0002 slices B to F. PRD Open question 5 is answered: build now, release after EPIC-0002 invite sign-in ships.

## 4. Hero product frame

Purpose (animate skill gate): explanation, on a page most visitors see once. That is the one place on this page with a delight and duration budget. Everything else on the page is still or nearly still. Reference: Jitter hero (product frame directly under a centred headline) and Intercom "Take tours for a spin" (a muted, simplified product UI instead of a screenshot). The frame copies the app's real status vocabulary so it previews what an invitee will see.

### 4.1 Visual treatment

- Panel: `border-radius: 12px; box-shadow: 0 0 0 1px var(--border)` (the inset panel's single hairline ring, DESIGN rule 6), `background: var(--background)`, `overflow: clip`. No drop shadow, no gradient, no tinted ground.
- Strip: 36px tall, `background: var(--muted)`, bottom hairline, `padding-inline: 16px`, holds C-LAND-FRAME-LABEL (12.5px, 500, `--muted-foreground`, 5.45:1 on `--muted`) on the left. On the right, three 6px circles in `--border`, decorative.
- Body: inner hairlines separate blocks (ledger rule inside the frame): posting, Eligibility, Match on the left; resume, status, email on the right.
- Badges: the existing `Badge` component with the EPIC-0001 status vocabulary: `success` with `CircleCheck` for "Met", "Strong core Match" and "Confirmed Submission"; `warning` with `CircleDashed` for "Unverified"; `outline` with `Minus` for "Not applicable"; `info` with `FileCheck` for "Prepared for you". Icon plus text always (AC 6.8).
- Fact and tailored line: the quote treatment from DESIGN.md (plain Geist, thin cobalt-tinted left rule `border-left: 2px solid color-mix(in oklch, var(--primary) 35%, transparent)`, `padding-left: 12px`, never italic). Between them a 16px down-arrow SVG in `--muted-foreground`.
- Email card: `border-radius: 10px; box-shadow: 0 0 0 1px var(--border); padding: 12px`. A 16px `Mail` icon, "Eve" (13px, 600) and "10:42" (12.5px muted, tabular) on the first line, subject (13px, 500, one line, `text-overflow: ellipsis`), preheader (12.5px muted, two lines max with `line-clamp: 2`). The email card is a floating object in the story but stays flat to obey "no shadow on content".

### 4.2 Structure

```html
<div class="hero-demo">                         <!-- grid, max-width 960, centred -->
  <p class="sr-only" id="hero-demo-summary">C-LAND-FRAME-SR</p>
  <div class="hf" aria-hidden="true" inert data-motion="end">   <!-- end | armed | playing | paused | rewinding -->
    <div class="hf-strip"><span>Example. Made-up company and role.</span><svg class="hf-dots"/></div>
    <div class="hf-body">                       <!-- the layer Replay fades -->
      <div class="hf-col">
        <div class="hf-block hf-posting" data-a="posting">
          <div class="hf-role">Senior Frontend Engineer</div>
          <div class="hf-company">Quillmoor <code class="hf-req">QM-2047</code></div>
          <div class="hf-meta">Remote, EMEA · USD 4,800 to 6,200 a month · Found on Ashby</div>
        </div>
        <div class="hf-block hf-elig">
          <div class="hf-label" data-a="elig-label">Eligibility</div>
          <ul class="hf-rules">
            <li class="hf-rule" data-a="rule" style="--i:0">
              <span>Location</span>
              <span class="badge success" data-a="rule-badge" style="--i:0"><svg/>Met</span>
            </li>
            <!-- Sponsorship: outline "Not applicable"; Pay: Met; Hours: warning "Unverified"; Industry: Met -->
            <!-- At < 768px only Location, Pay, Hours render (class hf-rule--wide on the other two: display none) -->
          </ul>
        </div>
        <div class="hf-block hf-match">
          <span class="badge success" data-a="match-badge"><svg/>Strong core Match</span>
          <p data-a="match-line">4 of 5 core responsibilities backed by a fact (80%).</p>
        </div>
      </div>
      <div class="hf-col">
        <div class="hf-block hf-resume">
          <div data-a="fact"><div class="hf-label">From your Career Profile</div><blockquote class="hf-quote">…</blockquote></div>
          <svg class="hf-arrow" data-a="arrow" width="16" height="16"/>
          <div class="hf-label" data-a="line-label">In the tailored resume</div>
          <p class="hf-quote">
            <span data-a="chunk" style="--i:0">Led a checkout rebuild</span>
            <span data-a="chunk" style="--i:1">in React,</span>
            <span data-a="chunk" style="--i:2">cutting the bundle</span>
            <span data-a="chunk" style="--i:3">from 1.4 MB to 610 KB.</span>
          </p>
        </div>
        <div class="hf-block hf-status" data-a="status-row">
          <div class="hf-label">Status</div>   <!-- C-LAND-F-STATUS-LABEL -->
          <div class="hf-badge-cell">           <!-- display:grid; both badges in grid-area 1 / 1 -->
            <span class="badge info" data-a="status-prev"><svg/>Prepared for you</span>
            <span class="badge success" data-a="status-next"><svg/>Confirmed Submission</span>
          </div>
          <p data-a="evidence">Confirmed by confirmation page</p>
        </div>
        <div class="hf-mail" data-a="mail">…</div>
      </div>
    </div>
  </div>
  <div class="hero-demo-controls">              <!-- flex, justify-end, gap 8, height 32 -->
    <span class="hf-paused" aria-hidden="true">Paused</span>
    <Button variant="ghost" size="sm" aria-label="Replay animation"><RotateCcw/>Replay</Button>
  </div>
</div>
```

Rules for the markup:

- The resting CSS of every element is its **end state**. Only `[data-a="status-prev"]` has `opacity: 0` at rest. With no JavaScript, a failed script, print, or reduced motion, the frame shows the finished story.
- The frame renders with `data-motion="armed"` so the first paint already shows the start state and the end state never flashes before the run. The armed styles apply only under `html.motion-ok`, a class set before first paint by a 3-line inline script in `index.html` when `matchMedia("(prefers-reduced-motion: no-preference)")` matches and `IntersectionObserver` and `Element.prototype.animate` exist. Without the class (no script, reduced motion, old browser) `armed` looks like `end`. The same class gates the scroll-reveal start state (section 5), which satisfies AC 4.4 whether the page is client-rendered or prerendered.

```css
html.motion-ok .hf[data-motion="armed"] [data-a] { opacity: 0; }
html.motion-ok .hf[data-motion="armed"] [data-a="status-prev"] { opacity: 1; }
```

- Chunks are inline `span`s with `display: inline-block` so they can take a transform. Spaces live inside the preceding chunk's trailing text node outside the span, so line breaking matches the static line.
- No element is focusable inside `.hf`; `inert` guarantees it.
- `data-a` names are the hooks for the timeline in 4.4. No classes are added or removed per scene.

### 4.3 Fictional sample data

Quillmoor is an invented name (checked to have no well-known tech employer by that name; QA re-checks before release). It describes nobody real and appears nowhere else in the product.

| Field | Value | Why it's plausible |
|---|---|---|
| Company | Quillmoor | Reads like a mid-size product company |
| Role | Senior Frontend Engineer | First in the default Role Preference |
| Requisition | QM-2047 | Shown in mono, like requisition IDs in the app |
| Location | Remote, EMEA | Location rule resolves to Met |
| Pay | USD 4,800 to 6,200 a month | Published range, maximum above any sensible floor, so Pay is Met |
| Hours | not stated | Shows Unverified, as the real product would (AC 3.2.2) |
| Application System | Ashby | One of the three supported |
| Match | 4 of 5 core responsibilities (80%) | Above the 70% strong threshold in CONTEXT.md |
| Career Profile fact | Led the move of a checkout app from Angular to React and cut the bundle from 1.4 MB to 610 KB. | Concrete, numeric, believable |
| Tailored line | Led a checkout rebuild in React, cutting the bundle from 1.4 MB to 610 KB. | Same facts and numbers, new wording |
| Evidence | Confirmation page | One of the three evidence kinds |
| Email | E1 subject format | Matches the real Confirmed Submission email |

The numbers inside the frame describe a made-up person and job, sit under the "Example" label, and are not claims about Eve's performance (AC 2.5 governs product metrics). See Open question 3.

### 4.4 Timeline

Trigger: the frame is at least half visible, `document.visibilityState === "visible"`, motion is allowed, and at least one frame has painted since mount (two nested `requestAnimationFrame` calls). t = 0 is the trigger. It plays once per page load.

"Half visible" uses IntersectionObserver with `threshold: [0, 0.25, 0.5, 0.75, 1]` and fires when `intersectionRatio >= 0.5` **or** `intersectionRect.height >= 0.5 * rootBounds.height`. The second test covers a phone in landscape, where the 648px frame can never be 50% inside a 304px tall viewport. At the moment the run is created, the armed CSS is dropped (`data-motion="playing"`) and the animations' backwards fill holds the start state, so nothing changes on screen in that frame.

Curves:

- `--ease-standard: cubic-bezier(0.25, 1, 0.5, 1)`. The DESIGN.md curve. Used for small fades and exits.
- `--ease-emphasized: cubic-bezier(0.23, 1, 0.32, 1)`. A stronger ease-out (the `animate` skill's UI curve), recorded here as AC 3.9 allows. Used for scene entrances of 240 to 380ms: it front-loads the travel, so a longer scene still reads as quick and spends its tail settling, not drifting.

All animations use `fill: "backwards"`, `composite: "replace"`, and animate only `opacity` and `transform`.

| # | Scene | Element (`data-a`) | Start (ms) | Duration (ms) | Easing | From → to | Stagger | Origin |
|---|---|---|---|---|---|---|---|---|
| 1 | Posting found | `posting` | 0 | 360 | emphasized | opacity 0 → 1; translateY(12px) → 0 | | |
| 2 | Eligibility | `elig-label` | 360 | 200 | standard | opacity 0 → 1 | | |
| 2 | | `rule` ×5 (×3 below 768px) | 420 | 240 | emphasized | opacity 0 → 1; translateY(6px) → 0 | 70ms (`--i`) | |
| 2 | | `rule-badge` ×5 | 480 | 200 | emphasized | opacity 0 → 1; scale(0.92) → 1 | 70ms | left center |
| 3 | Strong Match | `match-badge` | 1060 | 260 | emphasized | opacity 0 → 1; scale(0.94) → 1 | | left center |
| 3 | | `match-line` | 1120 | 240 | standard | opacity 0 → 1; translateY(4px) → 0 | | |
| 4 | Fact to resume line | `fact` | 1460 | 300 | emphasized | opacity 0 → 1; translateY(8px) → 0 | | |
| 4 | | `arrow` | 1640 | 200 | standard | opacity 0 → 1; translateY(-4px) → 0 | | |
| 4 | | `line-label` | 1700 | 200 | standard | opacity 0 → 1 | | |
| 4 | | `chunk` ×4 | 1760 | 260 | emphasized | opacity 0 → 1; translateY(6px) → 0 | 60ms | |
| 4 | | `status-row` | 2140 | 200 | standard | opacity 0 → 1 | | |
| 5 | Confirmed | `status-prev` | 2440 | 160 | standard | opacity 1 → 0; translateY(0) → translateY(-6px). The backwards fill holds it at opacity 1 from 2140, when its row fades in, until 2440. | | |
| 5 | | `status-next` | 2520 | 280 | emphasized | opacity 0 → 1; translateY(6px) scale(0.96) → none | | left center |
| 5 | | `evidence` | 2620 | 240 | standard | opacity 0 → 1; translateY(4px) → 0 | | |
| 6 | Email arrives | `mail` | 2880 | 380 | emphasized | opacity 0 → 1; translateY(16px) scale(0.97) → none | | bottom center |

**Total runtime: 3,260 ms** from trigger to end state, at every width. Below 768px the last rule badge lands at 820ms instead of 960ms, and the later scenes keep their start times.

Checks against the PRD: every element animates for 160 to 380ms (AC 3.8); staggers are 60 and 70ms; no scale starts below 0.92 (AC 3.10); the email sits at the bottom of the frame and rises from the bottom edge with a bottom-centre origin (AC 3.10); the end state lands 1,740ms inside the 5 s limit (AC 3.4). Gaps of 100 to 120ms between scenes give each one a beat to read.

Reading speed check: the whole frame holds about 60 words, and most visitors read the headline first, so the sequence is meant to be glanced at while it plays and read once it rests. That is why it ends fast and stays put rather than looping.

### 4.5 End state

The resting markup in 4.2: posting, five rules (three below 768px) with their badges, "Strong core Match" with its coverage line, the fact, the arrow, the tailored line, status "Confirmed Submission" with "Confirmed by confirmation page", and the email card. "Prepared for you" is at opacity 0 in the shared grid cell. Animations are removed on finish (`fill: "backwards"` leaves nothing applied), so the end state is plain CSS with no composited layers held.

### 4.6 Controls and interruption

State lives on `.hf[data-motion]`: `end` (default, resting), `armed` (waiting for the trigger, start state applied by the first animations' backwards fill), `playing`, `paused`, `rewinding`.

**Replay** (ghost `sm` button, `RotateCcw` icon, C-LAND-REPLAY, accessible name C-LAND-REPLAY-NAME). Shown whenever motion is allowed; hidden under reduced motion (AC 5.2 picks "hidden").

1. If `data-motion="rewinding"`, ignore the press. A second press during the 150ms fade does nothing, which prevents stacked runs.
2. Increment a run counter, so callbacks from older runs exit early.
3. Read the current opacity of `.hf-body` and animate it from that value to 0 over 150ms with `--ease-standard`. Running scene animations keep going under the fade, so nothing jumps.
4. In the fade's `finished` handler, in one synchronous block: cancel every animation in `.hf` (`hf.getAnimations({ subtree: true })`), cancel the fade, and create the scene animations again with the same table. The backwards fill puts every element in its start state in the same frame that `.hf-body` returns to opacity 1, so the end state never flashes.
5. The new run starts at t = 0 at once; Replay skips the trigger wait.
6. Pause reasons from hover are cleared on Replay; hidden-tab and off-screen reasons stay.

Pressing Replay at the end state works the same way: a 150ms fade out of the finished frame, then a fresh run.

**Pause.** Pause reasons are a set: `hover`, `blur`, `hidden`, `offscreen`. When the set is non-empty, call `pause()` on every animation in `.hf`; when it empties, call `play()`. Paused animations hold their exact frame and resume from it, so nothing plays unseen and nothing snaps (AC 3.6).

| Reason | Added on | Removed on |
|---|---|---|
| `hover` | `pointerenter` on `.hf`, only when `matchMedia("(hover: hover) and (pointer: fine)")` matches | `pointerleave` |
| `blur` | `window` `blur` (the window lost focus, for example to another app during a call) | `window` `focus` |
| `hidden` | `visibilitychange` to `hidden` | `visibilitychange` to `visible` |
| `offscreen` | the frame stops intersecting the viewport (`isIntersecting` false) | it intersects again |

While the `hover` reason is the only one active, C-LAND-PAUSED fades in beside Replay (opacity 0 → 1, 150ms, `--ease-standard`) so the frozen frame doesn't look broken. It fades out on resume. The label is `aria-hidden` because the frame itself is hidden from assistive tech.

Focus does not pause the frame: the frame holds nothing focusable, and pausing when Replay gains focus would freeze the replay the visitor asked for.

**Reduced motion turned on mid-run** (AC 5.5): a `change` listener on `matchMedia("(prefers-reduced-motion: reduce)")` calls `finish()` on every animation in `.hf`, sets `data-motion="end"` and hides Replay. Turning it off again shows Replay but does not replay on its own.

### 4.7 What screen readers get

- `.hf` is `aria-hidden="true"` and `inert`. The animation fires no live-region announcements, and no `aria-live` region exists on the page (AC 6.3).
- A visually hidden paragraph sits right before the frame, inside the hero section, in reading order after the hero buttons. Its text is C-LAND-FRAME-SR:

  > Example with a made-up company. Eve finds a Senior Frontend Engineer posting at Quillmoor on Ashby. Location, pay and industry are met, sponsorship doesn't apply to a remote role, and hours are Unverified because the posting doesn't say. The posting is a strong core Match. A line in the tailored resume rephrases a fact from the Career Profile and keeps the same numbers. The Application becomes a Confirmed Submission, backed by a confirmation page, and Eve sends an email: "Applied: Senior Frontend Engineer at Quillmoor".

- Replay is announced as "Replay animation, button". Pressing it announces nothing more, because nothing changes for a screen reader user.
- The How it works section repeats the same story in text, so the frame adds no information that exists only in motion.

## 5. Scroll reveals

Purpose: preventing a jarring change as sections arrive, at a tier seen once per visit. Kept small so the page reads as calm, not as a slideshow.

**What reveals**

| Section | Reveal items, in stagger order | Distance | Duration | Stagger | Last delay / finish |
|---|---|---|---|---|---|
| 3 How Eve works | `h2`, then the five steps | 12px | 280ms | 50ms | 250ms / 530ms |
| 4 When Eve stops and asks | `h2` with intro as one item, the nine-item grid as one item, the closing line | 10px | 260ms | 60ms | 120ms / 380ms |
| 5 Limits you control | the left column, then the `dl` as one item | 8px | 260ms | 60ms | 60ms / 320ms |
| 6 How access works | the text block as one item, the button | 8px | 240ms | 60ms | 60ms / 300ms |

Hairline rules, the hero, the header and the footer never reveal. A rule appearing late would break the ledger, and the hero is LCP. Every per-section stagger stays under the 400ms budget of AC 4.2. Individual list items in section 4 do not stagger: nine items at 40ms each would take 360ms of delay for no gain in clarity.

**Mechanics**

- One IntersectionObserver for the page: `threshold: 0.15`, `rootMargin: "0px 0px -8% 0px"`. Observe each section element. On the first intersection, set `data-revealed` on the section and `unobserve` it. It never resets, so scrolling up shows no change (AC 4.1).
- Start state, only under `html.motion-ok` and only on sections that have not been revealed:

```css
html.motion-ok [data-reveal]:not([data-revealed]) .reveal-item {
  opacity: 0;
  transform: translateY(var(--reveal-distance, 12px));
}
.reveal-item {
  transition:
    opacity var(--reveal-duration, 280ms) var(--ease-standard),
    transform var(--reveal-duration, 280ms) var(--ease-emphasized);
  transition-delay: calc(var(--i, 0) * var(--stagger-reveal));
}
```

  Opacity uses the gentler DESIGN curve so text never pops in before it has moved, and transform uses the stronger curve so the travel ends early.
- Transitions, not keyframes: a reveal interrupted by a fast scroll or a hash jump retargets from its current value instead of restarting.
- Items already in the viewport when the observer first reports (its initial callback, before any scroll) get `data-revealed` with `transition: none` for that one frame, so they show at once (AC 4.5).
- Hash and in-page links: on load with a hash, and on any click of a "How access works" link, mark the target section and every section above it `data-revealed` with transitions disabled for one frame before the browser scrolls. The visitor lands on finished content, and nothing above it reveals behind them on the way back up.
- `@media print`: `.reveal-item { opacity: 1 !important; transform: none !important; }`.
- Reveals never block interaction: items keep pointer events, and the closing "Sign in" button is clickable from its first frame.
- No CLS: the start state is a transform and opacity on elements that already hold their final box. Layout is identical before and after.

## 6. Micro-interactions

| Element | Interaction | Spec |
|---|---|---|
| Every button | Press | Existing `Button`: `motion-safe:active:scale-[0.97]`, 75ms in, 150ms out, `cubic-bezier(0.25, 1, 0.5, 1)`. No change. |
| Primary "Sign in" | Hover | Existing `hover:bg-primary/88`, colour only. Gate the hover colour behind `(hover: hover) and (pointer: fine)` on this page so a tap doesn't leave the button tinted. No lift, no shadow, no scale on hover. |
| Outline and ghost buttons | Hover | Existing `hover:bg-muted`, same hover gate. |
| Text links (header "How access works", hero "How access works", operator email link, Privacy link, footer "Privacy") | Hover | Colour `--muted-foreground` → `--foreground` (header and footer) or underline appears (inline Privacy and operator email links, `text-decoration-color` transparent → `currentColor`). `transition: color 150ms ease, text-decoration-color 150ms ease`. Applied only inside `@media (hover: hover) and (pointer: fine)`. |
| Hero "How access works" link | Arrow nudge | A 14px `ArrowDown` after the text moves `translateY(2px)` on hover, 150ms `ease`, same media gate. Signals an in-page jump. Removed under reduced motion. |
| In-page jump | Scroll | Uses the existing `html { scroll-behavior: smooth }` and its reduced-motion override, and `scroll-padding-top` already clears the sticky header. After the jump, focus moves to the section 6 `h2` (`tabindex="-1"`, `focus({ preventScroll: true })`). |
| Focus | Ring | Existing button ring (`focus-visible:border-ring ring-3 ring-ring/40`). For links on this page use `outline: 2px solid var(--ring); outline-offset: 2px; border-radius: 4px`. The 40% button halo measures 1.83:1 on white, so the solid 1px `border-ring` (5.47:1) carries the 3:1 requirement; links get a solid outline because they have no border. Focus rings appear instantly; they never animate. |
| Replay | Icon | `RotateCcw` rotates -180deg over 300ms `--ease-standard` on press, as feedback that a restart began. Transform only, removed under reduced motion (where Replay is hidden anyway). |
| Header border | Scroll | Existing `header-edge` scroll-timeline animation (DESIGN.md Motion). |

No hover effects on rows, steps, list items, the frame or the email card. They aren't interactive, and hover motion there would suggest they are.

## 7. Reduced motion, transparency and contrast

### 7.1 `prefers-reduced-motion: reduce`

`html.motion-ok` is never set, and a live `change` listener removes it if the preference turns on later (AC 5.5).

| Element | Static state |
|---|---|
| Hero text and buttons | Unchanged (they never animate) |
| Hero frame | End state from 4.5 on first paint: all rules and badges, Strong core Match, fact, arrow, tailored line, "Confirmed Submission" with evidence, email card. "Prepared for you" not visible. |
| Replay | Hidden (`hidden` attribute), not just visually hidden, so it's out of the tab order (AC 5.2) |
| "Paused" label | Never shown |
| Sections 3 to 6 | Visible on load, no reveal (AC 5.3) |
| Buttons | No scale on press (the existing `motion-safe:` prefix). Colour change on hover and press stays (AC 5.4). |
| Link hover | Colour and underline transitions stay (150ms, no movement). The arrow nudge goes. |
| Replay icon spin | Removed |
| In-page jump | Instant (`scroll-behavior: auto`, already in `index.css`) |
| Header border | Shown at all times (`animation: none; border-color: var(--border)`), because a scroll-linked change is motion |
| Theme change | Instant (existing behaviour) |

Kept: the 150ms colour and underline transitions on links and buttons. Nothing fades in or moves. The "Paused" label never shows because the frame doesn't play. The frame's 150ms crossfade replay option from AC 5.2 is not used.

### 7.2 `prefers-reduced-transparency: reduce`

The public header uses solid `--background` with no backdrop filter (same rule as `.app-header`). Nothing else on the page is translucent.

### 7.3 `prefers-contrast: more`

The existing `index.css` block raises `--border` to `oklch(0.7 0.012 258)` (2.67:1 on white), `--input` and `--muted-foreground` (10.0:1). On this page that thickens nothing but makes every ledger rule, the frame ring, the email card ring and the step column rules clearly visible. Add for this page: the frame strip drops its `--muted` fill for `--background` with a hairline, the quote rules become solid `--primary` instead of 35% cobalt, and the outline wordmark stroke in the footer uses `--muted-foreground`.

### 7.4 `forced-colors: active`

Badges keep their text and icons; the frame ring and hairlines use `CanvasText` via `border` (not `box-shadow`, which forced colours drop). Specify the frame ring as `outline: 1px solid transparent` in addition to the shadow so it survives forced colours.

## 8. Implementation guidance

### 8.1 Tools

| Need | Tool | Why |
|---|---|---|
| Hero timeline, Replay, pause and resume | WAAPI (`element.animate()`), one small module `widgets/landing-hero/model/hero-timeline.ts` that turns the table in 4.4 into keyframes | Runs off the main thread for transform and opacity, has `pause()`, `play()`, `cancel()`, `finish()` and `getAnimations()`, which cover every control in 4.6 without a library. CSS keyframes can't be paused per reason or restarted cleanly without class toggling and reflow tricks. |
| Scroll reveals | CSS transitions toggled by a `data-revealed` attribute from one IntersectionObserver | Transitions retarget on interruption; the observer is the only JS. |
| Header edge | Existing CSS scroll-driven animation | Already in `index.css`. |
| Press, hover, focus | Existing `Button` classes and plain CSS | Already shipped. |
| Icons | `lucide-react` (ISC licence, already a dependency, tree-shaken per icon) | No new dependency. |

**No animation library.** Motion (`motion.dev`, MIT) was considered and rejected: its smallest `animate()` entry still adds several KB for features this page doesn't use (springs, layout, gestures), and every scene here is a fixed curve. Rule 5 of the `animate` skill: cheapest tool that works.

Estimated route JavaScript: page components about 6 to 8 KB gzipped, timeline and observer module about 2.5 KB, the 14 Lucide icons about 4 KB. Roughly 14 KB of the 50 KB budget (AC 7.6). The Architect owns the measured number.

The timeline module exports a pure function `buildScenes(width: "narrow" | "wide"): Scene[]` built from the table, and a `createHeroPlayer(root: HTMLElement)` that owns the state machine in 4.6. Unit tests assert the table values (durations 150 to 400, staggers 30 to 80, only `opacity` and `transform` keys, total ≤ 5000). Keep the numbers in one `motion-tokens.ts` that mirrors the CSS tokens in 8.4, and add a test that reads `index.css` and checks the two agree, so CSS and WAAPI can't drift.

### 8.2 Performance rules

1. Animate `opacity` and `transform` only, everywhere on the page. No `width`, `height`, `top`, `left`, `margin`, `padding`, `box-shadow`, `filter`, `clip-path`, `stroke-dashoffset` or `background-position` in any keyframe or transition. Never `transition: all` (the shared `Button` already lists its properties).
2. `will-change: transform, opacity` is set on `.hf[data-motion="playing"] [data-a]` and nowhere else, so it exists only while the sequence plays (about 20 small layers) and is released at `end`. If a Chrome trace at 4× slowdown shows no 1px settle and no dropped frames without it, remove it; it's insurance, not a fix (`animation-performance` skill).
3. Never write animation values through React state or a CSS variable on a parent. The player touches DOM nodes from a ref, outside React renders. Stagger offsets are numbers in the keyframe options, not an inherited `--i` read by `transform`. (`--i` in the markup is read only by `transition-delay` for reveals, which costs one style recalculation per section, once.)
4. No `backdrop-filter` except the header's existing one; nothing animated sits under it at rest except the page scrolling.
5. The frame's DOM is in the initial render at final size, so neither the sequence nor Replay causes layout. CLS from the hero must measure 0.
6. Start the sequence only after LCP has painted (two `requestAnimationFrame`s after mount, and after `document.fonts.ready` resolves or 300ms, whichever comes first, so the frame doesn't animate under a font swap).
7. Do not call `preloadPages()` for signed-out visitors until after `load` plus `requestIdleCallback` (AC 7.5). The hero must not compete with dashboard chunks.

**Font loading.** Both faces are already self-hosted with `font-display: swap`.
- Preload exactly two files in the `/` HTML: `geist-latin-wght-normal.woff2` (29 KB) and `bricolage-grotesque-latin-opsz-normal.woff2` (77 KB), `<link rel="preload" as="font" type="font/woff2" crossorigin>`. The h1 is LCP and uses Bricolage, so its file must arrive with the HTML, not after the CSS.
- Add metric-matched fallback faces so the swap doesn't shift layout (AC 7.7): `@font-face { font-family: "Geist Fallback"; src: local("Arial"); size-adjust; ascent-override; descent-override; line-gap-override }` and the same for "Bricolage Fallback". Generate the four override values at build time from the font files with `@capsizecss/metrics` (MIT, dev dependency only, nothing shipped) or `fontaine` (MIT); do not hand-tune them. Put the fallback name second in `--font-geist` and `--font-bricolage`.
- `text-wrap: balance` on the h1 is already global; it means a swap can rebalance lines, so the fallback must match width, not just height.

**LCP.** The h1 and subhead are static HTML from first paint, never wrapped in a reveal, never `opacity: 0`, never waiting on the observer (AC 3.12). If the Architect prerenders `/`, the inline `motion-ok` script must run before the frame markup paints.

### 8.3 Interruption and lifecycle

- On unmount (route change to `/sign-in`), the player cancels all animations, disconnects observers and removes listeners.
- The player never stacks runs: the run counter in 4.6 and `cancel()` before re-create guarantee one set of animations per element.
- Resize across 768px mid-run: the player finishes the current run (`finish()`), then rebuilds with the other scene list for the next Replay. No mid-run reflow of the timeline.

### 8.4 Motion tokens to add to `index.css`

Add to `:root` (these are values, not themeable, so dark mode inherits them):

| Token | Value | Used by |
|---|---|---|
| `--ease-standard` | `cubic-bezier(0.25, 1, 0.5, 1)` | DESIGN.md curve: button press, link fades, reveal opacity, small frame fades, Replay fade-out |
| `--ease-emphasized` | `cubic-bezier(0.23, 1, 0.32, 1)` | Hero scene entrances, reveal transform (marketing extension, proposal P1) |
| `--duration-press-in` | `75ms` | Button press down |
| `--duration-fast` | `150ms` | Press release, hover colour, Replay fade-out, "Paused" label |
| `--duration-base` | `220ms` | Theme crossfade (existing value, named) |
| `--duration-reveal` | `280ms` | Scroll reveal default (sections override down to 240ms) |
| `--distance-reveal` | `12px` | Scroll reveal default (sections override to 8 or 10px) |
| `--stagger-reveal` | `60ms` | Scroll reveal default (section 3 uses 50ms) |
| `--stagger-hero` | `70ms` | Eligibility rows; the resume chunks use 60ms |

Expose them to Tailwind in `@theme inline` as `--ease-standard` and `--ease-emphasized` (giving `ease-standard` and `ease-emphasized` utilities). Then replace the literal `ease-[cubic-bezier(0.25,1,0.5,1)]` in `shared/ui/button.tsx` with `ease-standard` only if the Candidate approves P1; until then, leave shared components untouched and use the tokens on landing code only.

## 9. Accessibility

**Landmarks and order**

```
a.skip-link  "Skip to content" → #main
header.public-header           (banner)
  a[href="/"] Wordmark          accessible name "Eve, home" (C-LAND-HOME-NAME)
  nav[aria-label="Page"]        contains the header link and button
main#main[tabindex="-1"]
  section[aria-labelledby=hero-title]       h1#hero-title
  section[aria-labelledby=steps-title]      h2 "How Eve works"; steps are an <ol>, each step title an h3
  section[aria-labelledby=stops-title]      h2 "When Eve stops and asks"; items are a <ul>
  section[aria-labelledby=limits-title]     h2 "Limits you control"; <dl>
  section#access[aria-labelledby=access-title]  h2 "How access works"; paragraphs ACCESS-1, ACCESS-2, ACCESS-CONTACT (if configured), ACCESS-3
footer                          (contentinfo)
  a[href="/"] Wordmark, a[href="/privacy"] "Privacy", svg[aria-hidden] outline wordmark
```

One `h1`, then `h2` per section, `h3` only for step titles. No skipped levels (AC 6.2). The outline footer wordmark is decorative, `aria-hidden="true"`, `focusable="false"`, and has explicit `width`, `height` and `viewBox` so it reserves space (AC 1.7). It is Chronicle's oversized outline wordmark idea, drawn as a 1px `--border` stroke on the white ground, never filled.

**Skip link.** First focusable element. Visually hidden until focused, then shown at top-left inside the header's height: `position: absolute; top: 8px; left: 16px; z-index: 20`, styled as an outline button. Activating it focuses `main` (`tabindex="-1"`, no focus ring on `main` itself via `:focus:not(:focus-visible)`).

**Keyboard order** (matches visual order at every width): skip link, wordmark, header "How access works", header "Sign in", hero "Sign in", hero "How access works", Replay, operator email link (C-LAND-ACCESS-CONTACT, section 6; skipped when omitted), Privacy page link (section 6 data line), closing "Sign in", footer wordmark, footer "Privacy". Nothing in the frame, the steps or the lists is focusable. The sticky header is 56px and `scroll-padding-top` already keeps focused elements clear of it (AC 6.5, WCAG 2.4.11).

**Contrast**, measured from the OKLCH tokens (sRGB, WCAG 2.x formula):

| Pair | Light | Dark | Needs |
|---|---|---|---|
| Cobalt `--primary` text or link on `--background` | 5.47:1 | 6.48:1 | 4.5:1 |
| `--primary-foreground` on `--primary` (filled button) | 5.31:1 | 6.64:1 | 4.5:1 |
| `--foreground` on `--background` | 18.1:1 | 16.4:1 | 4.5:1 |
| `--muted-foreground` on `--background` | 6.00:1 | 7.37:1 | 4.5:1 |
| `--muted-foreground` on `--muted` (frame strip) | 5.45:1 | 6.39:1 | 4.5:1 |
| `--success-text` / `--warning-text` on white (frame badges) | 6.72:1 / 6.19:1 | token = base colour | 4.5:1 |
| Focus: solid `--ring` border or outline vs `--background` | 5.47:1 | 6.48:1 | 3:1 |
| Focus: 40% `--ring` halo alone | 1.83:1 | 2.01:1 | Decorative only; the solid ring carries 3:1 |
| `--border` hairline on `--background` | 1.27:1 | about 1.3:1 (9% white) | Decorative; no rule carries meaning. Under more contrast 2.67:1. |
| Cobalt link vs surrounding `--foreground` text | 3.31:1 | | Inline links also carry an underline, so colour isn't the only cue |

Hero frame text is real text, so it must pass too, but it sits inside `aria-hidden`. That hides it from screen readers, not from sighted low-vision users, so every frame string uses the tokens above and passes 4.5:1. The decorative strip dots are the only sub-3:1 frame element.

**Targets.** Buttons are 32px (`h-8`) on fine pointers and 40 to 44px on coarse (`pointer-coarse:` classes in `Button`). Text links get `padding-block: 10px` on coarse pointers so the hit area reaches 40px without changing layout (use `margin-block: -10px` to compensate).

**Other.** `lang="en"` is already on `<html>`. Link names are specific (AC 6.9): two links read "How access works" and both go to the same place, which is allowed. Reflow at 320px and 400% zoom is covered by the 360px layout plus the header link hiding below 360px. Text spacing overrides grow the frame and sections without clipping, because nothing uses fixed heights.

## 10. Review

Mistakes this page is likely to attract, and what to ship instead.

| Before | After | Why |
|---|---|---|
| `transition: all 300ms` on reveal items | `transition: opacity 280ms var(--ease-standard), transform 280ms var(--ease-emphasized)` | `all` picks up any property that changes later, including layout ones. Name the two. |
| Hero frame wrapped in a reveal, or headline faded in on load | Headline and subhead static at full opacity from first paint; the frame waits for its trigger | The headline is LCP (AC 3.12). Fading it in delays LCP and the first sentence anyone reads. |
| Scene entrances with `ease-in` or the default `ease` | `cubic-bezier(0.23, 1, 0.32, 1)` for entrances, `cubic-bezier(0.25, 1, 0.5, 1)` for fades | Ease-in starts slow exactly when the eye is watching. Built-in curves are too weak. |
| Badges popping from `scale(0)` | `scale(0.92)` with opacity 0, origin at the badge's left edge | Nothing real appears from nothing. The left origin matches where the badge text starts. |
| The email dropping in from the top, or scaling from the centre | `translateY(16px) scale(0.97)` to none, origin bottom centre | It sits at the bottom of the frame, so it arrives from the bottom edge (AC 3.10). |
| Typing the tailored resume line letter by letter | Four phrase chunks, 60ms apart | Letter-by-letter reads as a chatbot and takes seconds; phrases land in 440ms and stay readable. |
| Drawing the checkmarks with `stroke-dashoffset` | Badge fades and scales in whole | Stroke animation is forbidden by AC 3.7 and repaints every frame. |
| Animating `height` to grow the frame as scenes appear | Every element in flow at final size from first paint; only opacity and transform change | Growing the frame shifts the page (CLS) and re-lays-out everything below it. |
| Looping the hero forever | Plays once, rests on the end state, Replay on demand | A loop never lets the visitor read the end state, and WCAG 2.2.2 would then require a pause control. |
| Replay that just restarts keyframes with a class toggle | Fade the body out over 150ms, `cancel()` every animation, rebuild from the table, ignore presses while fading | Class toggles stack or snap. Cancel plus rebuild gives exactly one run per element. |
| Pausing with `animation-play-state` per element | `pause()` / `play()` on `getAnimations({ subtree: true })` from a set of reasons | One source of truth; hover leaving while the tab is hidden doesn't resume playback unseen. |
| Hover lift or shadow on the step columns or limit rows | No hover on anything that isn't a control | Movement on non-interactive content implies a click target that doesn't exist. |
| Ungated `:hover` colour on buttons and links | Hover styles inside `(hover: hover) and (pointer: fine)` | On touch, a tap leaves a sticky hover state. |
| Filled "Sign in" in the header | Outline header button; filled only in the hero and section 6 | AC 1.3 and DESIGN rule 1: one filled button in view at any scroll position. The hero and section 6 never share a viewport. |
| A soft drop shadow under the hero frame to make it pop | One hairline ring, `0 0 0 1px var(--border)`, and the muted strip | DESIGN.md: no elevation on content. The ring is the inset panel's own treatment. |
| Gradient or cobalt-tinted hero background | White ground; cobalt only on the primary button, links and focus | Cobalt has three jobs. A tinted hero turns it into decoration. |
| `will-change: transform` left on every frame element | Applied only under `data-motion="playing"` | Permanent layers hold GPU memory for a frame that's static 99% of the time. |
| Reveals that hide again on scroll up, or replay on every pass | `unobserve` after the first reveal | Content that disappears when you scroll back reads as broken. |
| Hidden reveal start state set in the stylesheet unconditionally | Start state only under `html.motion-ok`, set before first paint | With no JS, a failed chunk or print, content must be visible (AC 4.4). |
| Real-looking metrics in the frame without a label ("43 applications sent") | One made-up Application, the strip "Example. Made-up company and role." always visible, no counts | AC 2.5 forbids product metrics; an unlabelled number reads as a claim. |
| Counting "five" with an animated number ticker | Static "five" in text | A ticker is a metric in disguise and adds motion with no meaning. |
| Logos for Greenhouse, Lever and Ashby | Plain text | AC 2.5. |
| `aria-live` on the frame announcing each scene | Frame `aria-hidden` and `inert`; one hidden summary paragraph | Six announcements in three seconds bury the headline (AC 6.3). |
| Section padding that differs by eye at each breakpoint | 96 / 72 / 56 at 1280 / 768 / 360, from the table | A fixed rhythm is what makes the ledger read as one document. |

## 11. Open design questions

None block the build. Each has a default.

1. **Header "How access works" link.** The brief asks for it; AC 1.2 lists only the wordmark and Sign in for the header. The default keeps it: it jumps to the same section as the hero link and adds no page. It does repeat the hero link while the hero is in view, so drop it if the Candidate wants a sparser header. Product Manager to confirm the AC 1.2 reading.
2. **Brief vs. AC 1.3 on the header button.** The brief calls the header Sign in "the one primary". This spec follows AC 1.3 (header never filled). If the Candidate wants the header button filled, the hero's Sign in must become outline, which weakens the hero. Recommendation: keep AC 1.3.
3. **Numbers inside the fictional frame.** The made-up Career Profile fact contains "1.4 MB to 610 KB" and the posting a pay range and an 80% coverage line. They are fiction under an "Example" label, not product metrics, but a strict reading of AC 2.5 ("no metrics, counts") could flag them. Default: keep them, since showing that the tailored line keeps the same numbers is the point of scene 4. QA to confirm with the Candidate. PRD Open question 3 is answered (no real numbers from the owner's account), so no real figure appears anywhere on the page.
4. **Public header ownership.** EPIC-0002 S14 owns the signed-out Privacy layout but hasn't built it. This spec defines `PublicHeader` so both pages share it. If EPIC-0002 builds S14 first with a different header, this page adopts that one and the header link is the only addition.
5. **`/about` with a session.** The header button reads "Open dashboard" (outline). The hero's filled "Sign in" would then be wrong for a signed-in Candidate. Default: on `/about` with a session, the hero button reads "Open dashboard" and links to `/dashboard`, and the section 6 button does the same. Copy IDs C-LAND-HDR-DASH reused. Product Manager to confirm, since AC 10.4 mentions only the header button.

## 12. Proposed additions to DESIGN.md

Proposed, needs Candidate approval. DESIGN.md is not edited by this epic.

**P1. Marketing motion (proposed, needs Candidate approval).** Add under Motion:

- Public marketing pages may use a second, stronger ease-out, `--ease-emphasized: cubic-bezier(0.23, 1, 0.32, 1)`, for entrances of 240 to 380ms. In-app motion keeps `--ease-standard` at 150 to 220ms. Justification: the hero scenes are 240 to 380ms, longer than DESIGN's 220ms ceiling because each one carries a sentence of meaning; the stronger curve finishes most of the travel in the first third so those scenes still feel as quick as 200ms UI motion.
- One explanatory sequence per marketing page, at most 5 s, plays once, rests on its end state, with Replay. Justification: AC 3.4 and WCAG 2.2.2, and the "rare, first-time" tier of the `animate` skill, the only tier with a motion budget.
- Scroll reveals on marketing pages only: once, 8 to 12px, 240 to 280ms, 50 to 60ms stagger. The app never uses scroll reveals.
- Name the motion tokens in 8.4 in `index.css`, and use `ease-standard` in shared components instead of the literal curve.

**P2. Marketing type and rhythm (proposed, needs Candidate approval).** Add under Type and Space:

- Marketing display sizes: hero h1 56 / 44 / 36px and section h2 32 / 28 / 26px at 1280 / 768 / 360, Bricolage Grotesque 600, -0.02em. App page titles stay 30/36px.
- Marketing section rhythm: 96 / 72 / 56px above and below each ledger rule at 1280 / 768 / 360. App sections keep 28px.

**P3. Public header (proposed, needs Candidate approval).** Add under Composition rules: "Public pages (landing, signed-out Privacy) use the public header: wordmark left, at most one text link and one outline button right, sticky, translucent, with the same scroll-edge rule as the app header. Never a filled button in the header."

**P4. Example data label (proposed, needs Candidate approval).** Add under Composition rules: "Any rendering of product UI outside the app uses made-up data and carries a visible 'Example' label."
