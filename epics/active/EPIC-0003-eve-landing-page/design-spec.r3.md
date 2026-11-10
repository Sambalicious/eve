# EPIC-0003 design spec: Eve landing page (r3)

Inputs: `design-spec.r2.md` (base; every r2 decision stands unless this file changes it), `prd.r2.md`, `DESIGN.md`, `copy-deck.r2.md` (approved strings, reused by key), the built candidate at `cfaaf00` (`apps/web/src/app/styles/landing.css`, `apps/web/src/pages/landing/ui/*`, `apps/web/src/shared/ui/toast.tsx`, `apps/web/src/app/styles/index.css`), the design-review screenshots in `.runs/epic-0003/levers/design-review/` (`s1-1280-full.png`, `s1-1280-light-full.png`, `s2-1280-network.png` and the other `s2-*` states), and the last budget run (`orch-budget-c4.log`: landing route 28.2 KB of 50 KB, request chunk 4.6 KB of 15 KB, entry closure 173.3 KB of 245.1 KB, first load 343.2 KB of 400 KB).

## Revision basis

Candidate feedback (binding):

1. "There are no illustrations. The landing page looks too bland."
2. "Instead of inline errors, use toast errors with Sonner."
3. "I don't like the green and red. Use GitHub green and red."

The Candidate dismissed the scope question, so the orchestrator defaults apply:

- **Persuade extension, landing only.** Bigger display type, tinted section grounds, a second accent from the cobalt family, and an inline-SVG illustration system. Status: proposed, needs Candidate approval. The app stays in Operate mode.
- **Sonner, app-wide.** It replaces `shared/ui/toast.tsx` (Base UI toast). Dialog send and load failures become toasts. Field errors stay inline (WCAG 3.3.1). Success stays in place.
- **GitHub Primer success and danger colours, app-wide tokens.** Status: proposed DESIGN.md change, needs Candidate approval.

What the built page shows (from the screenshots). The hierarchy is correct and the copy is good, but the page is one grey-on-white column. Below the hero frame the only colour is the 13px status badges. Every section has the same weight, the same left-aligned h2 and the same hairline. Nothing marks the move from "how" to "stops" to "limits", so the four middle sections read as one long settings page. The 56px h1 is the only large type. In dark mode the frame and the sections blur into one surface. In the dialog (`s2-1280-network.png`), the error panel takes 68px between the note and the privacy notice and pushes the actions down. The fix for "bland" is to change composition and colour, not to add copy.

What does not change: every approved string, the hero frame and its 3,260 ms timeline, the reduced-motion rules, the dialog structure, focus management outside the error path, the honeypot, the claims table, and the one-filled-button rule (AC 1.3).

### UX flows

F1, F2, F6, F7 and F8 stand as written in r2. F2 changes in one place: step 4's skeleton is unchanged, and the success crossfade in step 7 is unchanged. F3 to F5 and the chunk-load path change as follows.

**F3. Most common failure: invalid email (unchanged pattern, new colour).**
1. Steps F2.1 to F2.5, with an email such as `name@gmail`.
2. On blur, the client trims the value. If it still fails AC 11.5, the field shows `landing.request.email_error_format` inline under the field, in `--destructive-text` (Primer danger), with `aria-invalid="true"`. No toast. A field error belongs next to the field (WCAG 3.3.1), and a toast would separate the message from what it describes.
3. On submit with any invalid field, nothing is sent, focus moves to the first invalid field, and no toast appears.
4. The error clears on the next valid input event.

**F4. Network failure or 5xx (r3: toast).**
1. F2.6 fails with no response, a 15 s timeout or a 5xx.
2. The form stays, with every typed value kept and the fields editable again. The submit button returns to `landing.request.submit`.
3. A Sonner error toast appears bottom centre (full width less 32px below 600px), above the scrim, rendered by the dialog's own toaster so it stays inside the modal's focus scope (see Interaction patterns, Toasts): `landing.request.error_network` with a "Try again" action (`landing.request.retry`).
4. "Try again" in the toast dismisses the toast and resubmits the same values. Focus moves to `landing.request.submit`, which shows the pending state.
5. The visitor can also press Send request again in the dialog. That dismisses the open send toast first (one toast id, `request-access-send`), so two error toasts never stack for one form.

**F5. Rate limited (r3: toast).**
1. A 429 from the per-IP limit shows a Sonner warning toast with `landing.request.error_rate_ip`. Values are kept. No action button, because retrying now fails again.
2. A 429 from the global daily cap shows a warning toast with `landing.request.error_rate_global`, also with no action.
3. Both persist until closed or until the dialog closes (see Interaction patterns, Toasts).

**F5b. Rejected (other 4xx, r3: toast).** An error toast with `landing.request.error_rejected`, with no action, persisting until closed. Values are kept so the visitor can copy their note before reloading.

**F5c. Chunk load failed (r3: toast).**
1. The visitor presses Request access, and the lazy import fails.
2. The dialog frame stays open, with the real header and the skeleton body frozen (no pulse), `aria-busy="false"`.
3. An error toast shows `landing.request.error_load` with a "Try again" action. Try again re-runs the full import closure (the F-QA-E3B-01 fix stands) and dismisses the toast. On success the form mounts in place and focus moves to Email.
4. Closing the dialog also dismisses the load toast.

**F9. Closing the dialog with an error toast showing (new).** Escape, Cancel, the close control or a backdrop click closes the dialog and dismisses every dialog-owned toast (`request-access-send`, `request-access-load`) in the same frame. A toast never outlives the form it is about. Focus returns to `landing.access.request_button` as in r2.

**F10. Signed-in app, any existing toast (app-wide, new).** Every existing call site (`toastActionFailed`, `toastSuccess`, `toastError`, the career-profile draft errors, sign-out failure) keeps its wording and its trigger. Only the renderer changes, from the Base UI toast to Sonner, with the same bottom-right position on desktop. **Superseded 2026-11-10: the app toaster is top right from 768px (EPIC-0013 D4).** The app's flows don't change.

### References

Mobbin searches run on 21 Oct 2026, r3:

1. "hero section with product UI frame and floating UI fragments around it" (sections)
2. "illustrated SaaS hero section with soft gradient background" (sections)
3. "how it works steps section with a spot illustration for each step" (sections)
4. "feature section with duotone line spot illustration beside a short list" (sections)
5. "tinted section background with large display heading on a SaaS landing page" (sections)
6. "error toast notification with retry action button" (web screens)
7. "toast notification in bottom corner saying something failed with an action button" (web screens)

The r2 references (dialog, hero, section 6) stand. New references for r3:

| Screen | Reference (Mobbin link) | Adopt | Reject |
|---|---|---|---|
| Hero composition | [Cake Equity, hero](https://mobbin.com/sites/sections/5c8d3951-0864-4fdd-976c-090d9adc5fee) | Small UI fragments placed around the product frame, overlapping its edge, each naming one capability; a pale cool-tinted field behind the hero, fading to white before the next section | Stock photos of people in circles, dotted connector lines from every fragment, a sparkle glyph, a filled header CTA beside the hero CTA |
| Hero composition | [Craft, hero](https://mobbin.com/sites/sections/81874e27-d807-48c6-8bf3-c2efd62b8c2f) | One fragment breaking out of the product frame's left edge, so the frame reads as live; a soft blurred colour field above the fold that stays behind the text | Warm pink and orange wash (DESIGN.md: no warm tints); a congratulation message in the fragment |
| Hero composition | [Luma, event concierge](https://mobbin.com/sites/sections/ce6b5a0d-d467-44c3-999a-8d7a06359d9f) | A card fragment and a round icon chip overlapping the main visual at different depths, which is what makes parallax worth having; a tinted band that runs behind the section and is cut at a slight angle | The stock photo; the orange accent |
| Hero ground | [Mixpanel, hero](https://mobbin.com/sites/sections/002b709f-07ed-40db-9167-03f5c2836a61) | A single-hue illustration field in the brand's own colour family (violet there, cobalt here); the outline secondary beside a filled primary | A full-bleed painted illustration that replaces the product UI; Eve's frame carries the proof and must stay |
| Steps | [Braintrust, How it works](https://mobbin.com/sites/sections/3269321e-bdad-48fc-a49b-c1126a3fed77) | A tinted ground per step visual, with an abstracted product fragment (a candidate card, a checklist) as the illustration rather than people; numbered step titles under each visual | Three equal cards with drop shadows (DESIGN.md: rows, not cards; no elevation on content); the centred filled CTA under the steps |
| Steps | [Wise, Order a card](https://mobbin.com/sites/sections/5913d254-146e-49b6-bc26-caaee21e868e) | A soft circular tint behind each spot illustration, which unifies five different drawings; the number sitting at the circle's edge | Figurative people, flags and multi-colour palettes; one short line per step (ours carry claims and must stay) |
| Steps | [Blue Apron, How It Works](https://mobbin.com/sites/sections/c5d415e9-e207-41bf-a3d4-52463474336e) | Line icons inside a pale disc, all drawn at one stroke weight, so a small drawing still reads at 64px | Arrows between steps (our columns already read left to right, and arrows break at 375 where the steps stack) |
| Steps, rejected | [Zipline, How It Works](https://mobbin.com/sites/sections/7b0ca7a7-caf2-42a6-b315-53b86c8cd190) | Nothing | Painted scenes with full-colour skies; each is a large raster image that would cost more than the whole route budget |
| Stops and limits | [Zendesk, Better results](https://mobbin.com/sites/sections/c91ed514-51bd-4476-8cb2-ec4d7449f78a) | A muted tinted section ground that changes the page's rhythm without boxing content; solid single-colour pictograms at one size | Centred three-column marketing claims; the dark teal (not our family) |
| Stops and limits | [incident.io, features](https://mobbin.com/sites/sections/0e8ee7bc-4aa3-4f1b-805f-89117f5d5d68) | A two-tone heading (first line in an accent, second in ink), the model for the Persuade display treatment; a product fragment with a status chip as the section's illustration | The orange accent; "Learn more" links on every row |
| Stops, rejected | [Superr, other cool stuff](https://mobbin.com/sites/sections/f9bd8e80-b2ff-4281-b7b3-94cdf0e32fd8) | Nothing | Hand-drawn doodles with handwritten captions: playful, and wrong for a tool that asks before it acts with someone's career data |
| Tinted section | [Clockwise, We think a lot about time](https://mobbin.com/sites/sections/ff439432-5975-41e1-a742-02370e3ad477) | A large display line set in a dark shade of the accent hue on a pale tint of the same hue, so contrast stays high without black text | The full-width bright green field (here it would read as a success state) |
| Tinted section | [Tines, Explore Tines 3B](https://mobbin.com/sites/sections/46a1a8c7-7e35-4ecb-a647-135defde1b44) | Illustration drawn in the brand hue with thin outlines and flat fills on a tint of the same hue (duotone), with no shading | Serif display face (DESIGN.md: no serif); multicolour pattern fills |
| Toast | [Square, required fields toast](https://mobbin.com/screens/2d04b11c-f3d4-4937-a056-1e1898bec97d) | The field keeps its own inline error while the toast carries the form-level message; icon plus text; a close control | A solid red toast at full saturation: ours is a neutral popover surface with a red icon and a red edge, so it never shouts louder than the dialog |
| Toast | [Google AI Studio, failed to create repository](https://mobbin.com/screens/bd6669d2-d3df-476e-b933-e44bb25e5259) | Error toast on a light surface with a red icon, one sentence, and a close control | "Please try again" in the toast text without an action; ours has a real Try again button |
| Toast | [TIDAL, page failed to load](https://mobbin.com/screens/548b60c5-b45d-4ca9-81db-17875594fcd5) | Bottom-centre position, with the action on the same row as the message | Inverted dark toast on a dark page with low-contrast text |
| Toast, rejected | [Uvodo, server error toast](https://mobbin.com/screens/0fc36669-7ed2-401f-95f4-69ef585eed99) | Nothing | Four lines of apology and "contact support" in a toast; over budget, and Eve has no support channel to point to |

Public products drawn from beyond Mobbin, from `inspiration.md`: Linear's changelog spot illustrations (single-hue, thin stroke, 1.5px), Stripe's docs spot icons (duotone, one tint plus one saturated stroke).

### Screen blueprints

#### S1. Landing page (`/`, and `/about` per F8)

Goal, primary action, disclosure and the one-filled-button rule are unchanged from r2. The reading order is unchanged except for the hero fragments (step 6a). Every illustration is `aria-hidden`, so the screen-reader order is identical to r2.

**What changes (Persuade extension; see Style decisions for tokens):**

1. **Hero ground.** A soft gradient field (`.hero-field`) sits behind the header-to-frame area: two radial gradients, cobalt and azure, on `--background`. It is CSS only, static, with no blur filter and no image.
2. **Display type.** The h1 grows from 56px to `clamp(40px, 5.2vw + 12px, 76px)` (40px at 375, 76px from about 1230px), leading 1.0, tracking -0.035em, Bricolage 650. The second line, "Asks instead of guessing.", is set in `--persuade-ink` (deep cobalt), and the first line in `--foreground`. That is the two-tone heading from the incident.io reference. The copy is unchanged; the split is the existing sentence boundary. Section h2s grow from 26px to `clamp(28px, 2.2vw + 14px, 44px)`, Bricolage 600, -0.025em.
3. **Hero fragments.** Four floating fragments around the product frame (Eligibility chip, Match badge, Confirmed stamp, envelope). They drift slowly after the frame's timeline ends and parallax on scroll. See Illustration system, I-HERO.
4. **Section grounds.** The page alternates grounds instead of repeating one white column with hairlines: hero field, then white (frame and Steps), then `--persuade-tint` full bleed (Stops), then white (Limits), then `--persuade-tint` with a faint echo of the hero field (Access), then white (footer). Where a ground changes, the ground change is the divider and the ledger hairline is dropped, so nothing is ruled twice. Hairlines stay inside lists (steps columns, stops rows, limits rows) and between the frame and Steps (both white).
5. **Spot illustrations.** One per step (I-STEP-1 to I-STEP-5), one for Stops (I-STOPS) and one for Limits (I-LIMITS).
6. **Stops icons.** The nine reason icons sit in 32px discs of `--persuade-tint-strong`, with the icon stroke in `--primary` (was 16px muted grey on white). The page's colour no longer stops at the frame.

- **Reading order** (r2 with r3 additions marked):
  1. `landing.skip.link`
  2. Header: wordmark, `landing.header.access_link`, `landing.header.sign_in`
  3. `landing.hero.headline` (two-tone), `landing.hero.subhead`
  4. `landing.hero.cta`, `landing.hero.access_link`
  5. `landing.hero.note`
  6. `landing.a11y.frame_summary`, then the frame and its strings, `landing.frame.paused`, `landing.frame.replay`
  6a. **r3**: hero fragments `landing.hero.fragment_eligibility`, `landing.hero.fragment_match`, `landing.hero.fragment_confirmed` and the envelope. All `aria-hidden`; visual only.
  7. `landing.steps.title`; per step: **I-STEP-N** (`aria-hidden`), `landing.steps.step_N_title`, `landing.steps.step_N_body`
  8. `landing.stops.title`, `landing.stops.intro`, **I-STOPS** (`aria-hidden`), nine `landing.stops.reason_*`, `landing.stops.close`
  9. `landing.limits.title`, `landing.limits.intro`, **I-LIMITS** (`aria-hidden`), five term and value pairs
  10. to 15. Section 6 and footer, unchanged from r2.

- **Wireframe, 375** (container 343, gutter 16):

```
┌─────────────────── 375 ───────────────────┐
│ (e) Eve      How access works  [Sign in]   │ header 56, sticky, translucent
│░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░│ ░ = hero field (cobalt + azure radials)
│░ 40                                       ░│
│░ Applies for you.                         ░│ h1 40/1.0, ink
│░ Asks instead of                          ░│ h1 line 2 in --persuade-ink
│░ guessing.                                ░│
│░ 16                                       ░│
│░ subhead 16/1.5 muted, 3 lines            ░│
│░ 24                                       ░│
│░ [■■■■■■■■■■■■ Sign in ■■■■■■■■■■■■■]     ░│ filled, full width, 44
│░          How access works ↓              ░│
│░     Access is by invite only. …          ░│
│░ 48                          ┌──┐         ░│
│░                    [Match]  │✉ │         ░│ I-HERO <768: Match badge + envelope only,
│░ ┌───────────────────────────└──┘───────┐ ░│ floating over the frame strip, never over the body
│  │ Example. Made-up company and role.   │  │ field fades to --background behind the frame
│  ├──────────────────────────────────────┤  │
│  │ frame body (r2, unchanged)           │  │
│  └──────────────────────────────────────┘  │
│                         Paused  ↺ Replay   │
│ 56                                         │
├────────────────────────────────────────────┤ ledger rule (frame → Steps, both white)
│ How Eve works                              │ h2 28
│ 24                                         │
│ ┌────┐ 01                                  │ I-STEP-1, 56×56, top-aligned with the number
│ │ ◎  │ Find postings                       │ grid: 56 | 16 | 1fr
│ └────┘ sentence …                          │
│ ─────────────────────────────────────────  │
│ ┌────┐ 02 … (×5)                           │
│ 64                                         │
│▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓│ ▓ = --persuade-tint, full bleed; no hairline
│▓ 56                                       ▓│
│▓ When Eve stops and asks                  ▓│ h2 28
│▓ intro                                    ▓│
│▓ 24                                       ▓│
│▓ ┌──────────── I-STOPS 240×172 ─────┐     ▓│ left-aligned, max 240 wide
│▓ └──────────────────────────────────┘     ▓│
│▓ 24                                       ▓│
│▓ (◉) item   (×9, one column, 32px disc)   ▓│ rows with hairline (--border on tint)
│▓ closing line                             ▓│
│▓ 56                                       ▓│
│────────────────────────────────────────────│ ground change back to white
│ 56                                         │
│ Limits you control · intro                 │
│ ┌──────── I-LIMITS 240×180 ────────┐       │
│ └──────────────────────────────────┘       │
│ term / value stacked (×5)                  │
│ 56                                         │
│▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓│ tint + faint field echo
│▓ How access works … (r2 section 6)        ▓│
│▓ [■■■■■■■■■■■■ Sign in ■■■■■■■■■■■■■]     ▓│
│────────────────────────────────────────────│
│ (e) Eve                          Privacy   │ footer, white, outline EVE
└────────────────────────────────────────────┘
```

- **Wireframe, 1280** (container 1120, gutter 24):

```
┌──────────────────────────── 1120 ─────────────────────────────┐
│ (e) Eve                            How access works  [Sign in] │ 56
└────────────────────────────────────────────────────────────────┘
░░░░░░░░░░░░░░░░░░░░░░░░ hero field, 0 → ~900px ░░░░░░░░░░░░░░░░░░░░░
  96
                     Applies for you.                         h1 76/1.0, centred, ink
                 Asks instead of guessing.                    line 2 --persuade-ink
  24
     subhead 18/1.5, max 620, centred
  32
               [■ Sign in ■]    How access works ↓
  16
           Access is by invite only. There is no sign-up.
  72                                              ┌────┐
                                                  │ ✉  │ envelope 72×56, right 40, top -40
     ┌──────────────────────── 960 ────────────────┴────┴──┐
 ┌───┴──────────┐ Example. Made-up company and role.        │
 │ Eligibility ✓│ (chip, left -56, top 72)                  │
 └───┬──────────┘──────────────┬───────────────────────────┤
     │ posting, rules, Match    │ resume, status, email   ┌─┴───────────┐
     │                          │                         │ Strong Match│ (badge, right -48, top 168)
 ┌───┴────────────┐             │                         └─┬───────────┘
 │ ✓ Confirmed    │ (stamp, left -40, bottom 96, rotate -6°)│
 └───┬────────────┘─────────────┴───────────────────────────┘
                                              Paused  ↺ Replay
  96
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━  ledger rule
  How Eve works                                              h2 44
  40
   ┌──────┐     ┌──────┐     ┌──────┐     ┌──────┐     ┌──────┐
   │I-S-1 │     │I-S-2 │     │I-S-3 │     │I-S-4 │     │I-S-5 │   96×96 each, top of column
   └──────┘     └──────┘     └──────┘     └──────┘     └──────┘
   01 │         02 │         03 │         04 │         05          ruled columns (r2)
   title        title        title        title        title
   sentence     sentence     sentence     sentence     sentence
  96
▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓ --persuade-tint, full bleed ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓
  96
  When Eve stops and asks              h2 44     ┌───────────────────────┐
  intro (max 620)                                 │  I-STOPS 320×228       │  right column
                                                  └───────────────────────┘  text 640 | 64 | 416
  40
  (◉) item       (◉) item       (◉) item        3 × 3 grid (r2), 32px discs
  (◉) item       (◉) item       (◉) item
  (◉) item       (◉) item       (◉) item
  closing line
  96
────────────────────────────────── ground change ──────────────────────────────────
  96
  Limits you control  │ term │ value          split 320 | 64 | 736 (r2)
  intro               │ …    │ …
  ┌──────────────┐    │      │
  │ I-LIMITS     │    │      │                  320×240 under the intro, left column
  │ 320×240      │    │      │
  └──────────────┘    │      │
  96
▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓ tint + field echo (one azure radial, bottom right) ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓
  How access works (r2 section 6, unchanged)
  [■ Sign in ■]
  96
────────────────────────────────────────────────────────────────────────────────────
  (e) Eve                                                 Privacy
  E   V   E   (outline, aria-hidden)
```

Section padding grows from r2's 56/96 to 56/96 inside tinted sections plus the tint's own 96px top and bottom at 1280 (64 at 768, 56 at 375). The page is about 15% taller at 1280. Every section still fits its reveal thresholds.

#### S2. Request access dialog

Goal, primary action, header, body, fields, success, honeypot and motion are unchanged from r2. Changes:

- **The alert panel slot (r2 reading order item 5) is removed.** Network, rate-limit, rejected and load errors render as Sonner toasts from a dialog-owned toaster (see Interaction patterns, Toasts). The body no longer grows by 68px after a failed send, so the actions never move under the visitor's pointer.
- **Field errors stay inline** under each field (WCAG 3.3.1, 3.3.3), in `--destructive-text` (Primer danger), with the field border in `--destructive`.
- **Success stays in place** (r2 crossfade, same height, focus to Close). No success toast.
- **Chunk-failed state.** The frame keeps its real header. The skeleton body stops pulsing and a load-error toast appears with Try again. No alert panel renders in the body.

- **Reading order** (form state, r3): 1 header, 2 `landing.request.intro`, 3 email field and inline error, 4 note field, hint or counter, inline error, 5 `landing.request.privacy_notice` and link, 6 actions, 7 honeypot (hidden), 8 dialog toaster region (`app.toast.region_label`), last in DOM, holding at most one send toast.

- **Wireframe, 375, network error** (panel top-anchored; the toast sits below the panel, never over it):

```
┌──────────────── 343 ────────────────┐
│ Request access                  [×] │
├─────────────────────────────────────┤
│ request.intro                       │
│ Email                               │
│ [ name@example.com                ] │
│ Note (optional)                     │
│ [                                 ] │
│ note.hint                           │
│ privacy notice … Privacy ↗          │
│ [■■■■■■■■ Send request ■■■■■■■■■]   │ focus stays here
│ [          Cancel           ]       │
└─────────────────────────────────────┘
          (panel max-height shrinks by the toast reserve; body scrolls)
┌─────────────────────────────────────┐ toast: full width - 32, bottom 16 + safe area
│▌ⓧ Couldn't send your request. What  │ ▌ = 3px left edge in --destructive
│▌  you typed is still here.          │ icon CircleAlert in --destructive-text
│▌                 [Try again]   [×]  │ action outline sm; close ghost icon-sm
└─────────────────────────────────────┘
```

- **Wireframe, 1280, network error** (panel centred; the toast is bottom centre, 356 wide):

```
                ┌──────────────────── 440 ────────────────────┐
                │ Request access                          [×] │
                ├─────────────────────────────────────────────┤
                │ … fields, privacy notice …                  │
                │                      Cancel  [■ Send request]│
                └─────────────────────────────────────────────┘

                     ┌───────────────── 356 ──────────────┐
                     │▌ⓧ Couldn't send your request. What │ bottom 24
                     │▌  you typed is still here.         │
                     │▌               [Try again]   [×]   │
                     └────────────────────────────────────┘
```

- **Wireframe, rate limit** (same position; warning tone; no action):

```
                     ┌────────────────────────────────────┐
                     │▌◷ Too many requests from this      │ ▌ --warning; Clock in --warning-text
                     │▌  network. Try again later.   [×]  │ persists until closed or dialog closes
                     └────────────────────────────────────┘
```

### Illustration system

Status: part of the Persuade extension, proposed, needs Candidate approval.

**Rules for every illustration**

- Inline SVG in JSX, in the landing route chunk. No `<img>`, no stock photos, no raster, no web fonts inside SVG, no third-party request, no SMIL.
- **Cobalt duotone.** Exactly three paint roles, all CSS custom properties, so dark mode and forced colours swap them with no second asset:
  - `--illo-fill`: pale ground shapes (light `oklch(0.955 0.022 262)`, dark `oklch(0.27 0.06 262)`).
  - `--illo-fill-2`: mid fills, a second depth (light `oklch(0.93 0.04 262)`, dark `oklch(0.32 0.08 262)`).
  - `--illo-stroke`: outlines and key marks (`var(--primary)`: cobalt).
  - `--illo-accent`: at most one small mark per drawing (`var(--persuade-accent)`: azure).
  - `--illo-paper`: card faces (`var(--popover)`).
  Status colours never appear inside an illustration, except the hero fragments, which copy real app badges (see I-HERO). A green tick in a decorative drawing would read as a real status.
- Stroke 1.5 in viewBox units, `stroke-linecap="round"`, `stroke-linejoin="round"`, `vector-effect="non-scaling-stroke"` so the line stays 1.5px at every size. Corner radius 6 on cards, 3 on chips. No gradients, filters or shadows inside the SVG.
- Geometry only: cards, chips, lines, circles, simple glyphs drawn from Lucide's grid (24-unit icons scaled into the composition). No people, no faces, no hands.
- Every decorative illustration has `aria-hidden="true"` and `focusable="false"` and no `<title>`. They add no fact the copy doesn't already state, so alt text would only repeat the adjacent heading (WCAG 1.1.1 decorative).
- Under `forced-colors: active`, the fills become `Canvas` and the strokes `CanvasText` (`forced-color-adjust: auto` on the SVG, plus `fill: Canvas; stroke: CanvasText` overrides). Shapes stay legible as outlines.
- Under `prefers-contrast: more`, `--illo-fill-2` darkens to `oklch(0.88 0.06 262)` in light, so shapes keep their edges.
- Each SVG has `width="100%" height="auto"` and an explicit `viewBox`. The wrapper reserves `aspect-ratio`, so nothing shifts layout (CLS stays under 0.05).
- Hand-optimised paths: integer or one-decimal coordinates, no editor metadata, no `id` collisions (prefix `illo-<name>-`). Target 0.6 to 1.4 KB gzipped each.

#### I-HERO. Hero composition

Two layers behind and around the existing product frame. The frame is unchanged.

**Layer 1: gradient field (`.hero-field`), CSS only.**
- A `::before` on the hero wrapper, `position: absolute; inset: -56px 0 auto 0; height: min(980px, 120%)`, `z-index: -1`, `pointer-events: none`.
- `background:`
  - `radial-gradient(60% 50% at 18% 22%, oklch(from var(--primary) l c h / 0.14), transparent 70%),`
  - `radial-gradient(50% 45% at 85% 30%, oklch(from var(--persuade-accent) l c h / 0.12), transparent 70%),`
  - `linear-gradient(to bottom, var(--persuade-tint) 0%, var(--background) 92%)`.
  Fallback for browsers without relative colour syntax: precomputed values in `--hero-field-a` and `--hero-field-b`.
- Dark: the same shape, with alphas 0.22 and 0.16 over `--background`, so the field reads as deep cobalt, not grey.
- Static. It never animates, so it costs no paint after LCP. No `filter: blur()`.
- Contrast: h1 ink on the field's strongest point measures 15.7:1. `--persuade-ink` on it measures 7.0:1. Muted subhead stays at 5.5:1 or more, because the field peaks behind empty space at the left and right, not behind the centred text column. QA measures at the subhead's left edge.
- `prefers-reduced-transparency: reduce` and `forced-colors: active`: the field is removed and the hero is `--background`.

**Layer 2: four floating fragments (`.hero-fragments`).** Each is a small inline SVG plus real text from new copy slots, positioned absolutely relative to the frame wrapper, all `aria-hidden="true"`. They copy the app's real badge vocabulary, so they may use status colour, at badge weight only.

| Fragment | Slot | viewBox | Shapes | Colours | Size 375 / 768 / 1280 | Position at 1280 (relative to frame) |
|---|---|---|---|---|---|---|
| F1 Eligibility chip | `landing.hero.fragment_eligibility` | `0 0 168 44` | Rounded rect r=10 (paper, 1px `--border` ring, `shadow-overlay`), 16px `CircleCheck` at x=14 in `--success-text`, text label at x=38 | paper, `--border`, `--success-text`, `--foreground` | hidden / hidden / 168×44 | left -56, top 72, rotate -2° |
| F2 Match badge | `landing.hero.fragment_match` | `0 0 176 44` | Same chip; a 3-bar meter glyph (bars 4×8, 4×12, 4×16) in `--illo-stroke`; text | paper, `--border`, `--primary`, `--foreground` | 132×34 / 156×40 / 176×44 | right -48, top 168, rotate 2°; at 375: top -18, left 16 |
| F3 Confirmed stamp | `landing.hero.fragment_confirmed` | `0 0 184 56` | Rounded rect r=12 with a 1.5 dashed inner border (dash 4 3) in `--success`, 18px `BadgeCheck` in `--success-text`, text in `--success-text` 600 | `--success-muted` fill, `--success`, `--success-text` | hidden / 160×48 / 184×56 | left -40, bottom 96, rotate -6° |
| F4 Envelope | none (pure glyph) | `0 0 72 56` | Envelope body rect 64×44 r=6 (paper, stroke `--illo-stroke`), flap polyline, a 10px azure dot at top right (unread) | paper, `--illo-stroke`, `--illo-accent` | 48×38 / 60×46 / 72×56 | right 40, top -40; at 375: top -22, right 16 |

The chips use the real `Badge` styling (12.5px Geist 500, 10px radius), not SVG text: the label is HTML inside the chip so it scales with text zoom, and the SVG supplies only the icon and the shape. Text budget per fragment: 3 words.

Below 768 only F2 and F4 show, floating across the frame's top strip and never over its body, so the frame's readable content is never covered. At 768 F3 joins. At 1024 and up all four show.

**Motion (I-HERO).**
- **Entrance.** The fragments are hidden until the frame's timeline reaches the matching scene, then appear once, so they echo the story instead of competing with it: F1 at 900 ms (after scene 2), F2 at 1,380 ms (scene 3), F3 at 2,800 ms (scene 5), F4 at 3,260 ms (scene 6). Each: opacity 0 → 1, `translateY(8px) scale(0.96)` → none, 320 ms, `--ease-emphasized`, origin at the edge nearest the frame. Replay re-runs the entrance with the frame. They are in the same `html.motion-ok` gate and start state as the frame (r1 4.2), so without JS or motion they render at rest, visible.
- **Idle drift.** After its entrance, each fragment floats on a CSS keyframe loop: `translate3d(0, -Npx, 0)` and back, `ease-in-out`, `animation-direction: alternate`, infinite. F1 6 px over 7 s, F2 5 px over 8.5 s, F3 4 px over 6 s (plus `rotate` ±0.6°), F4 8 px over 9.5 s, with negative delays (-1.2 s, -3.4 s, -0.6 s, -5 s) so they never move in step. Transform only. Amplitudes stay in 4 to 8 px and periods in 6 to 10 s (brief).
- **Parallax.** Scroll-linked, transform only, on a wrapper around each fragment (so drift and parallax compose without fighting over `transform`). Depth factors: F1 -0.06, F2 -0.10, F3 -0.04, F4 -0.12 of the hero's scroll progress, clamped to ±24 px. Implementation: `animation-timeline: view()` with `@supports (animation-timeline: view())`. Without support, one `requestAnimationFrame`-throttled passive scroll listener writes a single `--hero-scroll` custom property on the hero wrapper, scoped to it (not `:root`, so no page-wide style recalculation), and only while the hero intersects the viewport.
- **Paused off-screen.** One IntersectionObserver on the hero (`threshold: 0`) toggles `data-hero-visible`. When false: `animation-play-state: paused` on every drift loop, and the scroll listener detaches. Also paused when `document.hidden`, reusing the frame's pause-reason set (`hidden`, `offscreen`). Not paused on hover: the drift is ambient and doesn't carry information.
- **Reduced motion.** No entrance, no drift, no parallax; fragments render at rest. Turning reduced motion on mid-drift snaps them to rest in the next frame (the media query removes the animation).
- **Performance.** `will-change: transform` only on the drift wrappers while `data-hero-visible` is true. Four layers at most. No `filter` and no `backdrop-filter` on fragments. The fragments' `shadow-overlay` is a static box-shadow on a layer that only translates, so it doesn't repaint.

#### I-STEP-1 to I-STEP-5. How it works spot illustrations

Shared frame for all five: `viewBox="0 0 96 96"`, a background disc `circle cx=48 cy=48 r=44` in `--illo-fill`, then the motif. Size: 56×56 at 375 (left of the text, grid `56px 16px 1fr`), 72×72 at 768 (above the title, in two-column rows), 96×96 at 1280 (top of each ruled column, 24px above the step number). `aria-hidden="true"`. Each sits inside its step's reveal item, so it reveals with the step (r1 section 3 timing, no extra motion).

| ID | Step | Motif and shapes | Colours |
|---|---|---|---|
| I-STEP-1 | Find postings | Three stacked posting cards (rect 44×12 r=3 at y=28, 44, 60, x=20), the middle one offset +6 px and in `--illo-paper` with a stroke; a magnifier (circle r=10 at 68,40, handle line to 78,50) overlapping the middle card | cards `--illo-fill-2`, middle card paper and `--illo-stroke`, magnifier `--illo-stroke`, lens fill `--illo-accent` at 20% |
| I-STEP-2 | Check Eligibility and Match | A card (rect 52×60 r=6 at 22,18, paper, stroke) with three rule rows (short lines at y=34, 48, 62), each led by a 6px circle; the first two circles carry a tick path, the third a dash; a meter of three rising bars at the card's bottom right | card paper and `--illo-stroke`, rows `--illo-fill-2`, ticks `--illo-stroke`, top bar `--illo-accent` |
| I-STEP-3 | Write Tailored Documents | Two overlapping sheets: back sheet (rect 40×52 at 18,24, `--illo-fill-2`) with three lines; front sheet (rect 40×52 at 38,20, paper, stroke) with four lines, the second line in `--illo-accent`; a curved arrow (path from the back sheet's line to the front sheet's highlighted line) | sheets `--illo-fill-2` and paper, stroke `--illo-stroke`, highlight `--illo-accent` |
| I-STEP-4 | Apply | A form card (rect 52×58 at 22,20, paper, stroke) with two field bars and a filled button bar (rect 24×8 r=3 at 30,64 in `--illo-stroke`); a dashed-border circular stamp (r=14 at 70,66, dash 3 3) overlapping the bottom right with a tick inside | card paper, fields `--illo-fill-2`, button and stamp `--illo-stroke`, tick `--illo-accent` |
| I-STEP-5 | Report by email | An open envelope (body rect 56×38 at 20,40, flap polyline) with a letter sheet rising out of it (rect 40×30 at 28,24, paper) carrying two lines and a 5×5 badge square; a small "1" counter dot (r=7 at 74,30) in azure | envelope `--illo-fill-2` and `--illo-stroke`, letter paper, counter `--illo-accent`, numeral `--illo-paper` |

The motifs show the step's object (posting, rules, document, form, email), never a person doing it, matching Braintrust's product-fragment approach rather than Wise's figures.

#### I-STOPS. When Eve stops and asks

- `viewBox="0 0 320 228"`. Size: 240×171 at 375, 280×200 at 768, 320×228 at 1280 (right column, top-aligned with the h2). `aria-hidden="true"`.
- Composition: a horizontal track line (y=150, x 16 to 304) in `--illo-fill-2`, 4 px thick, round caps. Along it, three step dots (r=6) at x=48, 112, 176 in `--illo-stroke`, filled, with a thin line connecting them in `--illo-stroke`: the run so far. At x=232 a larger octagon (r=22, the stop shape, stroke 1.5 `--illo-stroke`, fill `--illo-paper`) with a pause glyph (two 4×14 bars) inside. Past it the track continues dashed (dash 6 6) in `--illo-fill-2`: work not done. Above the octagon, a speech card (rect 132×64 r=8 at 172,34, paper, stroke `--illo-stroke`) with a tail pointing down to the octagon, containing a question-mark glyph (Lucide `CircleHelp`, 20 px, at 186,50) and two text bars (`--illo-fill-2`, 72×6 and 52×6). A small envelope glyph (20×14) at the card's top right in `--illo-accent`: "it emails you".
- Background: a soft blob (`ellipse cx=200 cy=120 rx=124 ry=92`) in `--illo-fill`. On the tinted section ground `--illo-fill` becomes `--illo-paper` at 70%, so the blob still separates from the tint.
- Meaning carried: it stops, it asks, it emails. The section's copy already states all three, so it stays decorative.

#### I-LIMITS. Limits you control

- `viewBox="0 0 320 240"`. Size: 240×180 at 375, 280×210 at 768, 320×240 at 1280 (left column, under `landing.limits.intro`, 32px gap). `aria-hidden="true"`.
- Composition: a control panel card (rect 248×176 r=12 at 36,32, paper, stroke `--illo-stroke`) with three rows:
  - Row 1 at y=64: a label bar (64×6) and a 5-segment cap meter (five 16×10 r=3 rects); three filled in `--illo-stroke`, two in `--illo-fill-2`. Reads as "at most five".
  - Row 2 at y=112: a label bar and a toggle switch (track 40×22 r=11 in `--illo-stroke`, knob circle r=8 at the right in paper). Reads as "pause switch".
  - Row 3 at y=160: a label bar and a gauge (semicircle arc r=22, background arc in `--illo-fill-2`, value arc to 60% in `--illo-stroke`, needle line, a cap tick at 100% in `--illo-accent`). Reads as "cost ceiling".
  - A shield glyph (Lucide `ShieldCheck`, scaled to 40 px) overlapping the card's top right corner at 252,20, in a 48px disc of `--illo-fill`.
- Background: a rect blob (r=24) offset +12, +12 behind the card in `--illo-fill`.

#### Budget impact

Measured baseline (`orch-budget-c4.log`): landing route 28,854 B gzipped of 51,200 B.

| Item | Estimate (gzipped) | Counts against |
|---|---|---|
| I-HERO fragments (4 SVGs, chip markup, slot strings) | 2.4 KB | landing route |
| I-HERO drift, parallax and pause logic (one hook, IntersectionObserver plus rAF fallback) | 1.0 KB | landing route |
| I-STEP-1 to 5 (shared disc, five motifs) | 4.2 KB | landing route |
| I-STOPS | 1.4 KB | landing route |
| I-LIMITS | 1.4 KB | landing route |
| `Illustration` wrapper component (aria-hidden, aspect-ratio, sizing) | 0.3 KB | landing route |
| **Landing route total** | **≈ 10.7 KB → about 39.5 KB of 50 KB** | |
| Hero field, tints, fragment keyframes, display type CSS | ≈ 1.6 KB | global CSS (`landing.css` is global: first-load total, 343.2 → about 344.8 KB of 400 KB) |
| Sonner in the entry closure, replacing `@base-ui/react/toast` (see Interaction patterns) | net ≈ +3 to +5 KB (Sonner ≈ 9 to 10 KB gzipped with its injected CSS; removing the Base UI toast and its 227-line wrapper saves ≈ 5 KB) | entry closure: 173.3 → about 178 KB of 245.1 KB; first load about 350 KB of 400 KB |

The 50 KB route budget holds with about 10 KB of headroom. No cap change is requested. Rule for the frontend: if the measured landing route exceeds 46 KB (90%), split I-STOPS and I-LIMITS into a second lazy chunk imported by the reveal observer when section 4 nears the viewport (`rootMargin: 600px`), with the wrapper's `aspect-ratio` reserving space so nothing shifts. The hero fragments and steps stay in the route chunk because they appear in or near the first viewport.

Performance gate unchanged: LCP under 2.5 s on the Lighthouse mobile profile (the h1 remains the LCP element; the field is a CSS background and the SVGs aren't candidates larger than the h1 at 375), CLS under 0.05, no long task over 50 ms added after LCP, 60 fps while the fragments drift.

### Screen and component inventory

r2 rows stand except where listed. New or changed rows:

| Screen/Component | Purpose | Key elements | Notes |
|---|---|---|---|
| Hero (changed) | Headline, one filled action, now with colour and depth | Gradient field, two-tone h1 (76px max), subhead, Sign in, jump link, note | h1 is still the LCP element and never animates. Field is CSS, static. |
| `HeroFragments` (new) | Echo the frame's story as it plays; make the hero feel alive | F1 Eligibility chip, F2 Match badge, F3 Confirmed stamp, F4 envelope | `aria-hidden`. Visible set by breakpoint (2 / 3 / 4). Entrance tied to frame scenes; drift and parallax paused off-screen and under reduced motion. |
| `Illustration` (new, landing-only) | One wrapper for every spot SVG | `aria-hidden`, `focusable="false"`, `aspect-ratio`, size per breakpoint | Lives in `pages/landing/ui/illustrations/`. Not exported to `shared/ui` until Persuade is approved. |
| I-STEP-1 to 5 (new) | One spot per step | 96-unit disc plus motif | In each step's reveal item. |
| I-STOPS (new) | Show "stops, asks, emails" at a glance | Track, stop octagon, question card, envelope | Right column at 1280, above the list below 1024. |
| I-LIMITS (new) | Show cap, pause and ceiling as controls | Panel with meter, toggle, gauge, shield | Left column under the intro at 1280; above the `dl` below 1024. |
| Steps section (changed) | Five-step story | Spot illustration per step, number, h3, sentence | White ground; 44px h2 at 1280. |
| Stops section (changed) | Nine Blocked reasons | `--persuade-tint` ground full bleed, I-STOPS, icons in 32px cobalt discs | No hairline above (ground change divides). |
| Limits section (changed) | Five controls | White ground, I-LIMITS, `dl` | |
| Access section (changed) | Invite-only, request path, sign-in | `--persuade-tint` ground with one faint azure radial | Content and order unchanged from r2. |
| S2 `RequestAccessDialog` (changed) | Collect email and note | r2 structure, minus the alert panel slot | States: loading-chunk, idle, submitting, field error, send error (toast), success. |
| S2 dialog toaster (new) | Show send and load failures inside the modal | A second Sonner `<Toaster id="request-access">` rendered inside the dialog popup's portal container | Bottom centre. Owned by the dialog: dismissed on close. Max 1 visible. See Toasts. |
| S2 chunk-failed state (changed) | Lazy import failed | Real header, frozen skeleton body, load-error toast with Try again | No alert panel in the body. |
| App `Toaster` (changed, app-wide) | All app toasts | Sonner `<Toaster>` at the app root replacing `shared/ui/toast.tsx` | Bottom right from 600px, bottom centre below. Same call sites through a new `shared/ui/toast.tsx` facade (`toast.error`, `toast.success`, `toast.warning`, `toast.info`, `toast.dismiss`) so feature code changes its imports only. See Toasts. |

### Feedback matrix

Tone and weight vocabulary from DESIGN.md and the designer status rules. r3 changes the pattern column for every server, network and load outcome, and the colours of every success and destructive row (Primer tokens).

| Event | Pattern | Tone | Weight | Icon | Copy slot ID | Recovery action |
|---|---|---|---|---|---|---|
| Hero or header jump link pressed | Scroll and focus move | Neutral | Plain | none | `landing.access.title` receives focus | n/a |
| Request access pressed, chunk ready | Dialog opens, focus to email | Neutral | n/a | none | `landing.request.title` | n/a |
| Request access pressed, chunk still loading | Dialog frame with skeleton body | Neutral | Outline (in progress) | none | `landing.request.title` | Waits; Escape still closes |
| Chunk import fails | **Toast** (dialog toaster), persistent; skeleton freezes | Destructive | Strong | `CircleAlert` | `landing.request.error_load` | Toast action `landing.request.retry` re-imports the full closure; toast dismissed on retry or dialog close |
| Email empty on blur | Nothing | | | | | |
| Email empty on submit | Inline field error, focus to field; **no toast** | Destructive | Strong | `CircleAlert` 14px | `landing.request.email_error_required` | Type an email; clears on next valid input |
| Email invalid on blur or submit | Inline field error; no toast | Destructive | Strong | `CircleAlert` 14px | `landing.request.email_error_format` | Fix the value |
| Email over 254 characters | Inline field error; no toast | Destructive | Strong | `CircleAlert` 14px | `landing.request.email_error_too_long` | Shorten |
| Note reaches 400 characters | Counter appears | Neutral | Plain | none | `landing.request.note_counter` | n/a |
| Note over 500 characters | Counter in `--destructive-text`; inline field error on submit; no toast | Destructive | Strong | `CircleAlert` 14px | `landing.request.note_counter_over`, `landing.request.note_error_too_long` | Shorten |
| Send pressed, all valid | Button spinner and progressive label; fields `readonly`; any open send toast is dismissed | Neutral | Outline (in progress) | `ButtonSpinner` | `landing.request.submit_pending` | n/a |
| 2xx accepted (real or fake) | Form crossfades to success block in place; focus to Close; **no toast** | Success | Plain (settled) | `CircleCheck` 20px in `--success-text` | `landing.request.success_heading`, `_body`, `_close` | Close, Escape, close control |
| 400 with field codes | Inline field errors from the codes; focus to first invalid field; no toast | Destructive | Strong | `CircleAlert` 14px | matching `landing.request.*_error_*` | Fix and resend |
| 429 per-IP | **Toast**, persistent; values kept; no action | Warning | Strong | `Clock` | `landing.request.error_rate_ip` | Close; come back later |
| 429 global daily cap | **Toast**, persistent; values kept; no action | Warning | Strong | `Clock` | `landing.request.error_rate_global` | Come back tomorrow |
| Network failure, timeout or 5xx | **Toast**, persistent; values kept | Destructive | Strong | `WifiOff` (no response or timeout), `CircleAlert` (5xx) | `landing.request.error_network` | Toast action `landing.request.retry` resends the same values; pressing Send request also works |
| Other 4xx | **Toast**, persistent; values kept; no action | Destructive | Strong | `CircleAlert` | `landing.request.error_rejected` | Close; reload |
| Escape, Cancel, close control, backdrop | Dialog exits; every dialog toast dismissed; focus to `landing.access.request_button` | Neutral | n/a | none | none | n/a |
| Dialog closed while submitting | Dialog exits; request continues; outcome not shown (no toast after close) | Neutral | n/a | none | none | Reopening shows a fresh form |
| Hero frame finishes, fragments appear | Decorative (no message) | n/a | n/a | n/a | fragment slots, `aria-hidden` | n/a |
| App: action failed (`toastActionFailed`, `toastError`, draft errors, sign-out failure) | **Toast** (app toaster), 8 s, pauses on hover and focus | Destructive | Strong | `CircleAlert` | existing app strings (C-ERR-2 and siblings), unchanged | Existing per call site |
| App: success acknowledgement (`toastSuccess`, e.g. "Saved.") | Toast (app toaster), 4 s | Success | Plain | `CircleCheck` in `--success-text` | existing app strings, unchanged | n/a |

Why toasts for send failures, against r2: the Candidate asked for them, and with the dialog-owned toaster the r2 objection (a toast outside the inert boundary) no longer applies. The toast renders inside the modal's portal, so its action is reachable and focusable while the page behind stays inert. What keeps it safe: the toasts persist (no timer on a failure the visitor must act on), they carry the only recovery action, and they're dismissed with the dialog so they never point at a form that's gone. Why fields stay inline: WCAG 3.3.1 requires the error to identify the field, and a toast at the bottom of the screen can't. Why success stays in place: the visitor is looking at the dialog, and a toast would leave an empty form behind it.

### Status map

| Status | Weight | Tone | Icon | Why this weight |
|---|---|---|---|---|
| Field error (email, note) | Strong (`--destructive-text`, input border `--destructive`, `aria-invalid`) | Destructive | `CircleAlert` | Must act before anything is sent; stays next to the field. |
| Note counter, under 500 | Plain | Neutral (muted, tabular) | none | Secondary fact. |
| Note counter, over 500 | Strong | Destructive (`--destructive-text`) | none (the field error carries the icon) | One icon per message. |
| Submitting | Outline | Neutral | `ButtonSpinner` | In progress, nothing to act on. |
| Sent | Plain (settled) | Success (`--success-text` icon only, text in foreground) | `CircleCheck` | Settled and low-stakes; a green panel would over-celebrate. |
| Send failed (network, 5xx) | Strong | Destructive toast: popover surface, 3px left edge in `--destructive`, icon in `--destructive-text`, text in foreground | `WifiOff` / `CircleAlert` | Failed send needs a recovery action and must not time out. |
| Rejected (other 4xx) | Strong | Destructive toast, persistent, no action | `CircleAlert` | Retrying won't help; stays until read. |
| Rate limited (IP, global) | Strong | Warning toast: left edge `--warning`, icon `--warning-text` | `Clock` | The visitor must change plans; nothing broke, so not red. |
| Chunk load failed | Strong | Destructive toast with Try again | `CircleAlert` | The form can't appear without an action. |
| Chunk loading | Outline | Neutral | none (skeleton) | Brief; a spinner would flash. |
| Hero frame badges | As r1 4.1, recoloured by the Primer tokens | As r1 | As r1 | Copy the app's real vocabulary. |
| Hero fragments F1, F3 | Badge weight, decorative | Success (`--success-text`, `--success-muted`) | `CircleCheck`, `BadgeCheck` | They repeat states the frame shows; `aria-hidden`, so they never act as status. |
| Hero fragment F2 | Badge weight, decorative | Neutral with cobalt meter | meter glyph | Match is not a success state in the app; it stays cobalt, not green. |
| App toasts (error, success, warning, info) | As above | Destructive, success, warning, info | `CircleAlert`, `CircleCheck`, `TriangleAlert`, `Info` | One visual language for toasts everywhere. |

The r2 landing-local warning alert class and proposal P5 are retired: no alert panel remains in the dialog.

### Copy slots

Keys follow `screen.element.state` and are the copy-deck keys. Every r2 slot stands with its approved string, except the changes below. New slots carry intent and budget only; the Copywriter writes them. Budget legend as r2 (H heading, B body, L label, A accessible name only).

**Changed slots (pattern change only; the approved strings stay unless noted)**

| ID | Change | Intent check | Gherkin ID |
|---|---|---|---|
| `landing.request.error_network` | Renders in a toast, not an alert panel. Approved string "Couldn't send your request. What you typed is still here." stays. | Still true: the form stays behind the toast with values kept. Budget tightens to fit a toast: at most 2 lines at 324px (the 375 toast's text column). The approved string fits in 2. | request-access.feature (network scenarios; Gherkin r2 must change "alert panel" to "toast") |
| `landing.request.error_rate_ip` | Toast. String unchanged. | 2 lines at 324px. Fits. | request-access.feature |
| `landing.request.error_rate_global` | Toast. String unchanged. | 2 lines at 324px. Fits. | request-access.feature |
| `landing.request.error_rejected` | Toast. String unchanged. | At most 3 lines at 324px. Copywriter checks the approved string fits; if not, shorten within intent. | request-access.feature |
| `landing.request.error_load` | Toast. String unchanged. | 2 lines at 324px. | request-access.feature |
| `landing.request.retry` | Now the toast's action button label. String "Try again" unchanged. | L (2 words). | request-access.feature |

**New slots**

| ID | Screen/Component | Situation | Condition | Intent (what the string must convey) | Budget | Gherkin ID |
|---|---|---|---|---|---|---|
| `landing.hero.fragment_eligibility` | Hero fragment F1 chip label | Hero, after frame scene 2 | Viewport ≥ 1024px; `aria-hidden` | Names the Eligibility outcome the frame just showed, using the app's real vocabulary ("Eligibility" plus the Met state or a short equivalent). No new claim; must trace to K-ELIG. | L, at most 3 words, ≤ 20 characters | none yet (hero-frame.feature r2) |
| `landing.hero.fragment_match` | Hero fragment F2 chip label | Hero, after frame scene 3 | All widths; `aria-hidden` | Echoes the frame's Match badge. Should reuse `landing.frame.match_badge` ("Strong core Match") or a shorter form of it, since it repeats the same fictional fact. K-MATCH. | L, at most 3 words, ≤ 18 characters | none yet |
| `landing.hero.fragment_confirmed` | Hero fragment F3 stamp label | Hero, after frame scene 5 | Viewport ≥ 768px; `aria-hidden` | Echoes Confirmed Submission. Should reuse `landing.frame.status_confirmed` or its first word. K-CONFIRM: must not suggest Eve confirms anything the frame doesn't. | L, at most 2 words, ≤ 20 characters | none yet |
| `landing.request.toast_region_label` | Dialog toaster `containerAriaLabel` | Dialog open | Always (even with no toast) | Names the region where send problems appear, so a screen-reader user who lists landmarks knows what it is. Not "Notifications" (there's one region inside a form). | A, at most 3 words | none yet |
| `app.toast.region_label` | App toaster `containerAriaLabel` | Every page with the app toaster | Always | Names the app's notification region. Replaces Sonner's default "Notifications" so the string lives in the copy system and can be translated. | A, at most 2 words | none (app-wide; EPIC-0001 shell Gherkin r-next) |
| `app.toast.close_label` | Close button name on every toast (app and dialog) | Toast visible | Always | Names the action for screen readers. Replaces the hardcoded "Close toast" in `shared/ui/toast.tsx`, which reads as jargon. Should name what closes, such as a message. | A, at most 3 words | none |

Retired in r3: none of the dialog strings. The r2 alert panel had no strings of its own beyond the error slots, which move to the toast unchanged. The r2 proposal P5 (warning alert panel) is withdrawn.

Slot count r3: 3 hero fragment slots, 1 dialog toaster slot, 2 app toast slots. 6 new in total.

### Interaction patterns

**Loading, empty, destructive confirmations, real-time updates.** Unchanged from r2.

#### Toasts (Sonner, app-wide)

Status: proposed app-wide change, needs Candidate approval (Approval needed, item c). The landing dialog depends on it.

**Library and wiring.**
- Add `sonner` to `apps/web`. Rewrite `apps/web/src/shared/ui/toast.tsx` as a thin facade over Sonner and remove the `@base-ui/react/toast` code. Keep the module path, so call sites change at most their method names: `toast.add({ type: "error", title })` becomes `toast.error(title)`, and the helpers in `shared/lib/action-failed.ts` keep their signatures.
- **Headless rendering** (ask-sonner "ladder" step 4). Every toast renders through `toast.custom()` with one `EveToast` component, so the design-system look doesn't depend on `!important` overrides of Sonner's injected styles. Sonner still owns stacking, positioning, timers, swipe and the live region.
- **Two toasters.**
  - App toaster: `<Toaster />` at the app root in `app/app.tsx`, where `<Toaster>` (Base UI) sits today, outside every dialog and transform. It is no longer a provider wrapping children.
  - Dialog toaster: `<Toaster id="request-access" />` rendered **inside** the request dialog's popup element, as its last child, so it sits inside Base UI's focus trap and outside the inert page. Dialog toasts pass `toasterId: "request-access"`.
- **Containing block.** Sonner positions with `position: fixed`. A `transform` on an ancestor would trap it inside the panel. The dialog popup must therefore have `transform: none` at rest. Replace the r2/F-QA-E3-01 `translate(-50%, -50%)` centring with grid centring: a fixed full-viewport wrapper (`display: grid; place-items: center`, top-anchored below 640px per r2) around the popup. The enter and exit transitions keep their `scale()` only during `data-starting-style` and `data-ending-style`. A toast raised during the 200 ms entrance (a fast chunk failure) waits for `transitionend` before it shows. QA checks the toast sits at the viewport's bottom centre at 375 and 1280, not inside the panel.

**Position.**
| Toaster | ≥ 600px | < 600px |
|---|---|---|
| App | `top-right` from 768px (`bottom-right` before 2026-11-10, EPIC-0013 D4), `offset: 24px` | `bottom-center`, `mobileOffset: { bottom: "calc(16px + env(safe-area-inset-bottom))", left: "16px", right: "16px" }` |
| Dialog | `bottom-center`, `offset: 24px` | `bottom-center`, same mobile offset |

Bottom centre for the dialog keeps the toast in the eye line under a centred panel. Below 640px the panel is top-anchored, so its `max-height` becomes `calc(100dvh - 32px - var(--dialog-toast-reserve))`, where `--dialog-toast-reserve` is 0, or the toast's height plus 16px while a dialog toast shows. The toast never covers Send request. The body scrolls instead.

**Size and anatomy (`EveToast`).**
- Width 356px from 600px; full width less 32px below. Min height 52px. Padding 12px 12px 12px 14px. Grid: `icon 16px | 10px | text 1fr | 8px | action | 4px | close`. The action wraps under the text when the row can't fit 2 lines of text plus the action at 324px.
- Surface `--popover`, text `--popover-foreground` 14/1.45, ring `1px var(--border)`, `shadow-overlay`, radius 12 (DESIGN rule 7, panels).
- Tone edge: a 3px inset bar on the leading edge (`box-shadow: inset 3px 0 0 var(--tone)`), with `--tone` from the type: error `--destructive`, warning `--warning`, success `--success`, info `--info`. The icon uses the matching `--*-text` token. Text stays in foreground. The toast is never filled with status colour (Square reference rejected): it must not out-shout the dialog it sits over.
- Action: `Button variant="outline" size="sm"` (32px, 40px on coarse pointers). Close: `Button variant="ghost" size="icon-sm"` with `XIcon` and `app.toast.close_label`, a 40×40 hit area on coarse pointers. `closeButton` is on for every toast, because persistent toasts need an obvious way out and swipe isn't discoverable with a mouse.
- `visibleToasts`: app 3, dialog 1. `gap: 8`. `expand: false` (stacked; expands on hover or focus).

**Duration and close behaviour.**
| Toast | Duration | Closes on |
|---|---|---|
| Dialog: network, rejected, rate limit, load error | `Infinity` (persistent) | Close button, swipe down, its action, a new Send, or the dialog closing (`toast.dismiss` for both dialog ids in the dialog's `onOpenChange(false)`) |
| App: error with an action | `Infinity` | Close, swipe, action |
| App: error without an action | 8,000 ms | Timer, close, swipe |
| App: success, info | 4,000 ms | Timer, close, swipe |
| App: warning | 6,000 ms | Timer, close, swipe |

Timers pause while the pointer is over the toaster (Sonner default), while focus is inside it (set via `onFocus`/`onBlur` on `EveToast` calling Sonner's pause if the default doesn't cover focus; QA checks Tab into a toast holds it open), and while the document is hidden. One dialog toast id per kind: `request-access-send` (network, rate, rejected) and `request-access-load`. Raising a send toast with the same id replaces the old one, so toasts never stack for one form.

**Announcements and focus.**
- Sonner's `<section>` is `aria-live="polite"` and labelled by `containerAriaLabel` (`app.toast.region_label` for the app toaster, `landing.request.toast_region_label` for the dialog's). Errors use polite, not assertive: the visitor just pressed Send and is waiting, so polite arrives in the same moment without interrupting the button's state announcement.
- The r2 visually hidden status region inside the dialog now carries **success only**. Error text lives once, in the toast. It is not mirrored, which avoids a double announcement. `landing.request.error_*` strings are never in two live regions.
- Focus does not move to the toast. On a send failure focus stays on Send request (r2 rule). Keyboard path to the toast: Send request → Cancel → dialog close control → toast action → toast close (DOM order inside the popup). Sonner's `hotkey` (Alt+T) stays on the app toaster. The dialog toaster sets `hotkey={[]}`, because it's already in the dialog's tab order, and two toasters listening for one hotkey would fight.
- When the visitor activates the toast's Try again: the toast dismisses, focus moves to Send request (which shows pending), and the outcome follows the matrix.
- When a toast closes while it has focus (close button, or dismissed by its action), focus moves to Send request in the dialog, or to `document.body`'s last focused element for the app toaster (Sonner restores focus to the previously focused element; QA verifies).

**Motion.** Sonner's own enter and exit (slide from the bottom, about 400 ms) are kept for the app toaster: they are transform and opacity only, interruptible, and a toast is occasional. For the dialog toaster, enter shortens to 200 ms with `--ease-standard` and exit to 150 ms (matches the dialog), through `EveToast`'s own transition on Sonner's `data-mounted` / `data-removed` attributes. Swipe-to-dismiss uses Sonner's momentum (velocity over 0.11 dismisses), down only for bottom positions. Under `prefers-reduced-motion: reduce`, toasts appear and disappear with no transform, opacity only over 100 ms (Sonner disables its transitions under reduced motion; `EveToast` adds `motion-reduce:transition-none` on any transform as a guard).

**Theme and dark mode.** Pass the resolved theme from the app's theme provider: `<Toaster theme={resolvedTheme} />` (ask-sonner: the default `light` does not follow the OS). Because `EveToast` uses tokens, it follows the theme even if Sonner's theme prop lags, but the prop must still be set so Sonner's container styles match. Dark: `--popover` ground, `--border` ring at 9% white, Primer dark tokens for the edge and icon. `forced-colors: active`: a real `border: 1px solid CanvasText` and the tone bar becomes a 3px `border-left` in `Highlight`, so the tone survives as a shape.

**Stacking.** App toaster `z-index: 60`; dialog toaster `z-index` above the popup (`z-index: 1` within the popup's stacking context, since it's a descendant). The app toaster sits below the scrim while a dialog is open (scrim `z-50` in the shared dialog → app toaster `z-40` while `body[data-dialog-open]`), so an app toast can't float over the scrim with a close button the inert page can't reach. Nothing on the landing page raises an app toast. In the app, any toast raised while a modal is open shows after the modal closes; a feature that needs feedback inside a modal uses that modal's own toaster, as the request dialog does.

#### Motion, r3 landing additions

Purpose (emil-design-eng): the landing page is seen once or rarely by each visitor, so it may carry more delight than the app. Every new movement is ambient or echoes the frame's story. None blocks reading, none is required to understand anything, and all of it disappears under reduced motion.

| Element | Event | Properties | Duration | Easing | Notes |
|---|---|---|---|---|---|
| Hero fragments F1 to F4 | Entrance at frame scenes 2, 3, 5, 6 | opacity 0 → 1; `translateY(8px) scale(0.96)` → none | 320ms | `--ease-emphasized` | Origin at the edge nearest the frame. Re-runs on Replay. |
| Hero fragments | Idle drift | `translate3d(0, -4…-8px, 0)` alternate, F3 also `rotate ±0.6°` | 6 to 9.5 s per half cycle | `ease-in-out` | Infinite; paused off-screen and when hidden. Out of phase via negative delays. |
| Hero fragment wrappers | Scroll | `translate3d(0, factor × progress, 0)`, clamped ±24px | scroll-linked | linear | `animation-timeline: view()`, rAF fallback scoped to the hero. |
| Spot illustrations | Section reveal | inherit their step or section reveal item | r1 section timings | r1 | No independent motion. |
| Stops icon discs | none | | | | Static. |
| Hero field, tints | none | | | | Static grounds. |
| Toasts | See Toasts | | | | |

Rejected: drawing the spot illustrations' strokes on scroll (`stroke-dashoffset`). It costs a paint per frame per path, delays the content it sits beside, and adds nothing on a second visit. Rejected: a hover tilt on the fragments: they're `aria-hidden` decorations, and hover affordance would suggest they're interactive.

Reduced motion: no entrance (fragments at rest, visible), no drift, no parallax. Tints and field still show (they're not motion). `prefers-reduced-transparency`: the field is removed; tints stay (they're opaque).

Motion tokens (r1 8.4 and r2) stand. r3 adds: `--duration-fragment-in: 320ms`, `--drift-amplitude-1..4: 6px 5px 4px 8px`, `--drift-period-1..4: 7s 8.5s 6s 9.5s`, `--duration-toast-in: 200ms`, `--duration-toast-out: 150ms`, mirrored in `tokens.ts` and covered by `motion-tokens.test.ts`.

### Style decisions

**Per DESIGN.md**, with two proposed extensions below. Neither is in force until the Candidate approves it. Until then the frontend may build them behind the landing scope (Persuade) and the token file (Primer), but the release gate treats both as unapproved.

#### P6. Landing "Persuade" extension (proposed, needs Candidate approval)

Proposed DESIGN.md text, a new section after "Composition rules":

> **Persuade surfaces (public marketing pages only).** The landing page and future public marketing pages may use a Persuade layer on top of the Operate system. The app shell, every signed-in page, dialogs and the Privacy page stay Operate. Persuade adds only what is listed here: display type, tinted section grounds, a second accent from the cobalt family, and cobalt-duotone spot illustrations. It never changes components, controls, focus or status colours, and it keeps one filled button per view.

Tokens (landing scope: defined on `.landing-root`, not `:root`, so nothing leaks into the app):

| Token | Light | Dark | Use | Contrast check |
|---|---|---|---|---|
| `--persuade-accent` (second accent, azure, cobalt family) | `oklch(0.62 0.15 245)` (#168dd9) | `oklch(0.75 0.11 240)` (#68b7ed) | Illustration accent marks, the hero field's second radial. **Never text, never a control.** | Non-text: 3.6:1 on white, 8.7:1 on dark ground (≥ 3:1 for graphics, 1.4.11) |
| `--persuade-ink` | `oklch(0.44 0.17 265)` (#2347ae) | `oklch(0.80 0.09 245)` (#8cc4f4) | Line 2 of the h1 only | 8.1:1 on white, 7.5:1 on `--persuade-tint`, 7.0:1 on the hero field peak; 10.3:1 on dark ground, 9.8:1 on dark tint |
| `--persuade-tint` | `oklch(0.972 0.014 262)` | `oklch(0.20 0.02 262)` | Stops and Access section grounds; hero field base | Foreground 16.7:1 (light), 15.7:1 (dark); muted-foreground 5.5:1 (light), 7.0:1 (dark); cobalt link 5.0:1 (light), 6.2:1 (dark) |
| `--persuade-tint-strong` | `oklch(0.93 0.04 262)` | `oklch(0.27 0.06 262)` | 32px discs behind the Stops icons | Cobalt icon on it: 4.4:1 light, 5.2:1 dark (≥ 3:1 graphics) |
| `--illo-fill` | `oklch(0.955 0.022 262)` | `oklch(0.27 0.06 262)` | Illustration grounds | decorative |
| `--illo-fill-2` | `oklch(0.93 0.04 262)` | `oklch(0.32 0.08 262)` | Illustration mid fills | decorative |
| `--illo-stroke` | `var(--primary)` | `var(--primary)` | Illustration lines | 4.4:1 on `--illo-fill-2` (light) |
| `--illo-accent` | `var(--persuade-accent)` | same | One mark per drawing | |
| `--illo-paper` | `var(--popover)` | same | Card faces in drawings | |

Cobalt rule (DESIGN.md: cobalt only on the primary action, focus and active nav). Persuade relaxes it on the landing page only, for illustration strokes, Stops icon discs and the h1's second line. No cobalt text link or control is added. Azure never appears on an interactive element, so it can't be mistaken for a link.

Display type (landing only):

| Role | Face | Size | Leading | Weight | Tracking |
|---|---|---|---|---|---|
| Display (h1) | Bricolage Grotesque | `clamp(40px, 5.2vw + 12px, 76px)` | 1.0 | 650 | -0.035em |
| Section display (h2) | Bricolage Grotesque | `clamp(28px, 2.2vw + 14px, 44px)` | 1.08 | 600 | -0.025em |
| Step title (h3) | Geist | 16px (was 15) | 1.35 | 600 | -0.01em |

Bricolage is already self-hosted and preloaded, so no font request is added. The 650 weight is inside the variable font's range.

Rhythm: section padding 56 / 64 / 96 px at 375 / 768 / 1280 inside each ground; ground changes replace the hairline at those boundaries (ledger rule kept within lists and between same-ground neighbours).

#### P7. GitHub Primer success and danger colours, app-wide (proposed DESIGN.md change, needs Candidate approval)

Replaces the current status green (hue 158) and red (hue 25) in `apps/web/src/app/styles/index.css` for `:root` and `.dark`. Warning and info are unchanged. Values are the Primer hexes from the brief converted to OKLCH; contrast was computed (WCAG 2.x relative luminance) against Eve's own grounds: white `--background`/`--popover` (light), `--muted` `oklch(0.967 0.004 255)` (light), dark `--background` `oklch(0.175 0.008 260)` and dark `--popover` `oklch(0.215 0.009 260)`.

**Light**

| Token | Primer source | Value | Use | Contrast |
|---|---|---|---|---|
| `--success-text` | success.fg #1a7f37 | `oklch(0.524 0.140 148.0)` | Success icons and text, field-valid marks, badge text | 5.08:1 on white; 4.62:1 on `--muted`; 4.56:1 on `--success-muted` |
| `--success` | success.emphasis #1f883d | `oklch(0.552 0.145 148.2)` | Filled success surfaces, toast edge, Confirmed stamp border, badge dot | White text on it 4.52:1 (AA, just); as a graphic 4.52:1 on white |
| `--success-foreground` | fg.onEmphasis #ffffff | `oklch(1 0 0)` | Text on `--success` | 4.52:1 |
| `--success-muted` (new) | success.subtle #dafbe1 | `oklch(0.957 0.049 151.6)` | Success badge ground (replaces the 12% mix) | `--success-text` on it 4.56:1 |
| `--destructive-text` | danger.fg #d1242f | `oklch(0.557 0.206 24.6)` | Field errors, error icons, counter over limit | 5.24:1 on white; 4.77:1 on `--muted`; 4.57:1 on `--destructive-muted` |
| `--destructive` | danger.emphasis #cf222e | `oklch(0.552 0.205 24.5)` | Destructive buttons, invalid field border, toast edge | White text on it 5.36:1; as a border 5.36:1 on white (≥ 3:1) |
| `--destructive-foreground` | fg.onEmphasis #ffffff | `oklch(1 0 0)` | Text on `--destructive` | 5.36:1 |
| `--destructive-muted` (new) | danger.subtle #ffebe9 | `oklch(0.955 0.022 24.4)` | Destructive badge ground | `--destructive-text` on it 4.57:1 |

**Dark**

| Token | Primer source | Value | Use | Contrast |
|---|---|---|---|---|
| `--success-text` | success.fg dark #3fb950 | `oklch(0.695 0.181 145.6)` | As light | 7.47:1 on dark background; 6.90:1 on dark popover; 6.48:1 on dark muted |
| `--success` | success.emphasis dark #238636 | `oklch(0.546 0.147 146.3)` | Filled surfaces, edges | White text on it 4.63:1; as a graphic 4.10:1 on dark background, 3.78:1 on dark popover (≥ 3:1) |
| `--success-foreground` | fg.onEmphasis #ffffff | `oklch(1 0 0)` | Text on `--success` | 4.63:1. Changes from today's dark ink: dark ink on #238636 is only 4.06:1. |
| `--success-muted` (new) | `--success` at 15% over the surface | `color-mix(in srgb, var(--success) 15%, var(--popover))` | Badge ground | `--success-text` on it 6.5:1 |
| `--destructive-text` | danger.fg dark #f85149 | `oklch(0.665 0.205 27.0)` | As light | 5.66:1 on dark background; 5.23:1 on dark popover; 4.91:1 on dark muted |
| `--destructive` | danger.emphasis dark #da3633 | `oklch(0.586 0.201 26.8)` | Buttons, invalid borders, toast edge | White text on it 4.61:1; as a border 4.12:1 on dark background, 3.80:1 on dark popover |
| `--destructive-foreground` | fg.onEmphasis #ffffff | `oklch(1 0 0)` | Text on `--destructive` | 4.61:1 |
| `--destructive-muted` (new) | `--destructive` at 15% over the surface | `color-mix(in srgb, var(--destructive) 15%, var(--popover))` | Badge ground | `--destructive-text` on it 5.05:1 |

Notes:

1. **Dark `--*-text` stops aliasing the base token.** Today `.dark` sets `--success-text: var(--success)` and `--destructive-text: var(--destructive)`. Primer splits fg (text) from emphasis (fills) in dark too, so the two tokens get separate values above. Dark `--success` used as text would fail AA (4.10:1 on background, 3.78:1 on popover), and dark `--destructive` too (4.12:1, 3.80:1). Text must always use `--*-text`.
2. **DESIGN.md's "5.3:1 or more" line changes.** Light `--success-text` measures 5.08:1 on white and 4.62:1 on `--muted`, both above AA 4.5:1 but below the 5.3:1 the current sentence promises. Proposed DESIGN.md wording: "Success and destructive use GitHub Primer's success and danger colours. Every `--*-text` shade measures at least 4.5:1 (AA) on every surface it is used on; filled `--success` and `--destructive` carry white text at 4.5:1 or more."
3. **White on light `--success` (#1f883d) is 4.52:1.** That passes AA for normal text with almost no margin. Rule: text on a filled success surface is at least 14px and 500 weight, and nothing smaller sits on it. Eve has no filled success button today; the rule protects future use.
4. **Hue shift.** Green moves from hue 158 (teal-leaning) to 146 to 148 (pure green), and red from 25 to 24.5 to 27. Both read as GitHub's at a glance, which is what the Candidate asked for. The cool-mono world still holds: status colour appears only when it carries meaning (DESIGN.md World).
5. **Scope.** App-wide: every `Badge`, `Alert variant="destructive"`, `Button variant="destructive"`, field error, toast and the hero frame's badges pick up the change through tokens. No component code changes. The token test (`motion-tokens.test.ts` sibling for colour, if present) and any snapshot that inlines colour values need updating.
6. **Not changed:** `--warning*`, `--info*`, cobalt, neutrals, `--ring`.

### Claims table (AC 2.1)

r2 stands. The hero fragments add no claim: F1 traces to K-ELIG, F2 to K-MATCH and F3 to K-CONFIRM, the same rows as the frame strings they repeat. The illustrations make no claim; they are decorative and `aria-hidden`. I-LIMITS's 5-segment meter matches K-CAP ("at most five a day"), and its gauge carries no number, so it doesn't restate the USD 50 ceiling.

### Worst-case data

r2 rows stand (email, note, honeypot, dialog title, privacy notice, small viewports, zoom). The "Alert panel" row is replaced, and new rows are added:

| Component | Long text | Empty | Huge count | Missing field | Behaviour |
|---|---|---|---|---|---|
| Dialog toast | Longest error slot (`error_rejected`), a 30% longer translation, 200% text zoom, 320px viewport | n/a | Several failures in a row | n/a | Text wraps to at most 3 lines at 324px; beyond 3, the toast grows (no truncation of an error, no ellipsis). The action drops under the text when the row can't hold it. Repeated failures replace the toast by id (`request-access-send`), so the count stays 1. The panel's `max-height` shrinks by the toast's height plus 16px so Send request stays visible above it. |
| App toast stack | 4+ errors in quick succession | n/a | 10 toasts | n/a | `visibleToasts: 3`; older ones stack behind and expand on hover or focus. Persistent errors never auto-drop; the 4th waits in Sonner's queue. |
| Toast at 400% zoom on 1280 | All content | | | | Behaves as the 320px layout: full width less 32px, bottom centre. |
| Toast with RTL text later | | | | | `dir` passed from the document (`<Toaster dir={document.dir}>`); the tone bar moves to the inline-start edge (`inset-inline-start`). |
| Hero h1, display size | Longer translation, 200% zoom, 320px | n/a | n/a | n/a | `clamp()` floor of 40px at 320px fits "Applies for you." on one line at 288px content width; line 2 wraps to 2 lines. `text-wrap: balance`. `overflow-wrap: anywhere` as the last guard for long compound words in translation. |
| Hero fragments | Longer translation of fragment labels | Label empty (slot missing) | n/a | n/a | Chip width is `max-content` up to 200px, then the label truncates with an ellipsis (decorative, `aria-hidden`, so truncation hides nothing anyone relies on). An empty label hides the fragment, not just the text. Fragments never cover the frame's text: their positions are offsets outside the frame body or over the strip only; at 768 to 1023px F1 is hidden if the viewport is under 900px wide. |
| Hero fragments, text spacing override (1.4.12) | | | | | Chips grow; their absolute positions are relative to the frame edges, so growth extends away from the frame. |
| Spot illustrations | n/a | SVG fails to render (very old browser) | n/a | n/a | The wrapper keeps its `aspect-ratio` box empty; text beside it is unaffected. |
| Spot illustrations, 200% zoom | | | | | They scale with their column (percent width), capped at their 1280 size; at 375 they stay 56px so the step text keeps its width. |
| Tinted grounds, forced colours | | | | | Tints are backgrounds, removed by forced colours; the ledger hairline is restored at ground boundaries under `forced-colors: active` so sections stay separated. |
| Stops icon discs | Longest reason text at 320px | | | | Disc is `flex-shrink: 0`, 32px; text wraps beside it, aligned to the disc's top + 6px. |

### Accessibility requirements

r2 stands, with these changes:

**Illustrations.** Every spot illustration and hero fragment is `aria-hidden="true"` with `focusable="false"` on SVGs, no `<title>`, no `role="img"`. The screen-reader reading order is identical to r2. Fragments are not focusable and receive no pointer events (`pointer-events: none`), so they can't intercept a click on the frame's Replay or the hero buttons.

**Motion.** Fragments' drift is ambient and runs longer than 5 seconds, so WCAG 2.2.2 (Pause, Stop, Hide) applies. Reduced motion and the off-screen pause don't satisfy 2.2.2 alone, because a visitor without the OS setting who stays on the hero still sees endless motion. Binding mechanism: **drift stops by itself after 60 seconds of continuous play.** The fragments ease to rest over 600 ms and stay there; the next time the hero re-enters the viewport, drift runs for another 60 seconds. Hover or focus anywhere in the hero frame wrapper also pauses drift on fine pointers, as the frame's existing pause set does. No new control is added.

**Toasts.**
- Live region: Sonner's polite region, labelled by `app.toast.region_label` or `landing.request.toast_region_label`. Each toast's text is announced once.
- Error text appears in one live region only (the toast); the dialog's status region carries success only.
- Persistent error toasts have no timer, so 2.2.1 (Timing Adjustable) is met for anything the visitor must act on. Timed app toasts pause on hover, on focus and when the page is hidden; their content is never the only place a required action lives (2.2.1 exception: they are notifications, not controls). App error toasts that carry an action are persistent.
- Keyboard: inside the dialog the toast's action and close are in the tab order after the dialog's close control; Escape in the dialog closes the dialog (and its toasts), not just the toast. Outside dialogs, Alt+T focuses the app toaster (Sonner default), Tab moves through toasts, Escape on a focused toast dismisses it.
- Targets: action 32px tall on fine pointers, 40px on coarse; close 32px fine, 40px coarse; both 24px minimum spacing (2.5.8).
- Focus visible: `--ring` on the action and close, as every button.
- Colour is never the only signal: each tone has its own icon (`CircleAlert`, `WifiOff`, `Clock`, `CircleCheck`, `Info`, `TriangleAlert`), and the edge bar is redundant with it.

**Field errors.** Inline, `aria-invalid`, linked by `aria-describedby`, focus to the first invalid field (r2). Text in `--destructive-text` (5.24:1 light on popover, 5.23:1 dark on popover), field border `--destructive` (5.36:1 light, 3.80:1 dark on popover, both ≥ 3:1). The icon carries the error, not colour alone.

**Contrast, new pairs** (QA measures each in both themes; text ≥ 4.5:1, graphics and borders ≥ 3:1):

| Pair | Light | Dark |
|---|---|---|
| h1 line 2 (`--persuade-ink`) on hero field peak | 7.0:1 | ≥ 9:1 |
| Muted text on `--persuade-tint` | 5.5:1 | 7.0:1 |
| Foreground on `--persuade-tint` | 16.7:1 | 15.7:1 |
| Cobalt link (Privacy page link in section 6) on `--persuade-tint` | 5.0:1 | 6.2:1 |
| Cobalt Stops icon on `--persuade-tint-strong` disc (graphic) | 4.4:1 | 5.2:1 |
| `--persuade-accent` marks (graphic) on white / dark ground | 3.6:1 | 8.7:1 |
| Toast text (foreground) on `--popover` | 17.5:1+ | 17.5:1 |
| Toast icons `--destructive-text` / `--success-text` on `--popover` | 5.24 / 5.08 | 5.23 / 6.90 |
| `--success-text` on `--success-muted` badge | 4.56:1 | 6.5:1 |
| `--destructive-text` on `--destructive-muted` badge | 4.57:1 | 5.05:1 |

**Reduced transparency, more contrast, forced colours.** `prefers-reduced-transparency`: hero field removed. `prefers-contrast: more`: tints darken one step (`--persuade-tint` light → `oklch(0.95 0.02 262)`), hairlines return at ground changes, `--illo-fill-2` darkens. `forced-colors: active`: tints and field removed, hairlines restored, illustrations as `Canvas`/`CanvasText` outlines, toasts get a real border and a `Highlight` tone bar.

### Responsive behavior

r2 table stands for layout and the dialog panel. r3 additions:

| Breakpoint | Hero | Illustrations | Grounds | Toasts |
|---|---|---|---|---|
| < 400px | h1 40px, left aligned (r2). Field: radials at 10%/15% and 90%/25%, height to the frame's top strip. Fragments F2 and F4 only, over the frame strip. | Steps: 56px spot left of text (grid `56px 16px 1fr`). I-STOPS 240×171 and I-LIMITS 240×180, left aligned, between intro and list. | Tints full bleed; section padding 56. | Dialog and app: bottom centre, width `100vw - 32px`, bottom `16px + safe-area`. Dialog panel `max-height` minus the toast reserve. |
| 400 to 767px | As above; h1 scales with `clamp()`. | As above. | As above. | As above until 600px; app toaster moves to bottom right at 600. |
| 768 to 1023px (`md`) | h1 ≈ 52 to 65px, centred (r1). F2, F3, F4 visible; F1 hidden. | Steps: 72px spot above each title in the r1 768 row layout. I-STOPS 280×200 right-aligned above the 2-column list; I-LIMITS 280×210 above the `dl`. | Padding 64. | App bottom right, 356px; dialog bottom centre, 356px. |
| ≥ 1024px (`lg`) | h1 up to 76px. All four fragments. F1 hidden below 1100px viewport if it would overlap the viewport edge (`left: max(-56px, 16px - frame offset)`). | Steps: 96px spot atop each ruled column. I-STOPS 320×228 in the right column; I-LIMITS 320×240 in the left column under the intro. | Padding 96. | As `md`, offset 24px. |
| Landscape phone, under 480px tall | Fragments hidden (no room beside the frame). Field height capped at 100dvh. | As < 400. | As < 400. | Dialog toast bottom centre; the panel scrolls, header fixed. |

Fragment parallax and drift run at every breakpoint where the fragment shows, with the same reduced-motion and off-screen rules.

### Review

The r2 review table stands. Additions for r3:

| Before | After | Why |
|---|---|---|
| One white column, every section the same weight | Alternating grounds (field, white, tint, white, tint), ground change replaces the hairline | Rhythm tells the visitor a new topic started; repetition read as a settings page. |
| 56px h1, 26px h2 | 76px two-tone display h1, 44px h2 | The page's one big message gets a size worth stopping for (bolder). |
| Grey 16px icons for the nine reasons | Cobalt icons in 32px tinted discs | Colour continues past the frame instead of ending at it. |
| No illustrations | Seven spot illustrations plus four hero fragments, inline SVG, duotone | The Candidate's feedback; inline SVG keeps it inside budget and theme-aware. |
| Stock illustration or painted scenes (Zipline, Mixpanel) | Geometric cobalt duotone, product objects only | Raster scenes cost more than the route budget; people would add a voice Eve doesn't have. |
| Drift forever | Drift stops after 60 s, pauses off-screen and on hover | WCAG 2.2.2, battery, and attention. |
| Stroke-draw illustrations on scroll | Illustrations reveal with their section | Saves paint, and adds nothing on a second visit. |
| Inline alert panel for send errors | Persistent Sonner toast in a dialog-owned toaster | The Candidate's feedback; dialog-owned so it's reachable while the page is inert, persistent so it can't time out on an action. |
| Toasting field errors too | Field errors stay inline | WCAG 3.3.1: the error must identify the field. |
| Sonner's default styles with `!important` overrides | Headless `toast.custom()` with `EveToast` | Design tokens without fighting Sonner's injected cascade (ask-sonner). |
| Filled red or green toasts (`richColors`) | Popover surface, tone edge plus tone icon | A toast must not out-shout the dialog behind it. |
| Teal-leaning green, orange-leaning red | Primer success and danger | The Candidate's feedback; all text pairs ≥ 4.5:1 measured on Eve's grounds. |

### Open design questions

None block the spec; each has a default.

1. **Persuade approval (Approval needed a).** Default if declined: ship r3 with Primer tokens and Sonner, keep the illustrations but drop tinted grounds and the display sizes. The Candidate's "bland" feedback would then be only partly answered. The release gate treats Persuade as unapproved until the Candidate says yes.
2. **Toasts inside a modal.** Sonner's guidance is to keep `<Toaster />` at the document root, outside dialogs. This spec puts a second toaster inside the request dialog on purpose, because a root toaster would sit behind the scrim and outside the focus trap, where its Try again can't be reached by keyboard. The cost is the dialog's `transform` must be removed at rest (grid centring). Frontend: if Base UI's `inert` or the focus trap still blocks the toaster in testing, fall back to rendering the dialog toaster through a portal into the popup element. Do not fall back to a root toaster.
3. **2.2.2 stop after 60 s** is a designer default. A visible pause control on the hero would be stronger but adds a control to a decoration. Product Manager: confirm in the next PRD touch.
4. **Hero fragments show status colours** (green for Eligibility and Confirmed). DESIGN.md World says status colour appears only when it carries meaning. The fragments repeat real badges from the frame, so the meaning is the same as the frame's. Default: allowed, at badge weight.
5. **Gherkin conflict.** `request-access.feature` asserts inline alert panels for network, rate-limit and rejected outcomes. Gherkin r2 must change these to toasts in the dialog toaster, with the persistence, dismissal-on-close and focus rules above. Field-error scenarios stay as they are.
6. **App-wide toast regressions.** Existing tests in `apps/web/src/app/__tests__/cost-and-pause.test.tsx` and feature tests query Base UI toast roles (`role="alert"` for errors, `role="status"` for success). Sonner uses one polite region. Those tests change. Product decision embedded: app error toasts become polite, not assertive. Default: polite, because no app toast interrupts typing.
7. **PRD AC 7.6 entry closure.** Sonner lands in the entry closure, not the landing route, so it doesn't count against the 50 KB route budget, but it does add about 3 to 5 KB to first load (still under 400 KB). The Architect confirms against `check-bundle-budget.mjs`.

### Proposed additions to DESIGN.md

r1 P1 to P4 stand, awaiting approval. r2 P5 (warning alert panel) is **withdrawn**. New:

- **P6. Persuade surfaces** (text and tokens in Style decisions). Proposed, needs Candidate approval.
- **P7. Primer success and danger tokens, app-wide** (values in Style decisions), including the replacement for the "5.3:1 or more" sentence. Proposed, needs Candidate approval.
- **P8. Toasts** (proposed, needs Candidate approval). Add under Composition rules: "Toasts use Sonner through `shared/ui/toast.tsx`. A toast is a popover surface with a tone edge and tone icon, never a filled status colour. Errors that need an action persist until closed. Field errors are never toasts. A dialog that needs feedback renders its own toaster inside the dialog and dismisses its toasts when it closes."

### Dependent revisions (not blockers for this spec)

- Copywriter: fill the 6 new slots; confirm the five error strings fit the toast's 2-line (3 for `error_rejected`) budget at 324px.
- Gherkin writer: revise `request-access.feature` (toasts, persistence, dismissal on close, focus), `hero-frame.feature` (fragments: entrance at scenes, `aria-hidden`, reduced motion, 60 s stop, off-screen pause), `page-structure.feature` (illustrations `aria-hidden`; reading order unchanged), `reduced-motion-preferences.feature` (fragments at rest), `performance.feature` (route ≤ 50 KB with illustrations; first load ≤ 400 KB with Sonner).
- Architect: confirm Sonner's gzipped cost and the entry-closure delta; confirm the dialog-owned toaster approach against Base UI's focus trap and `inert`.
- Frontend: rewrite `shared/ui/toast.tsx` as the Sonner facade, update its call sites and tests, retune `index.css` status tokens, build the illustration set under `pages/landing/ui/illustrations/`.

### New copy slots (list)

| ID | Where | Budget |
|---|---|---|
| `landing.hero.fragment_eligibility` | Hero fragment F1 chip (≥ 1024px, `aria-hidden`) | L, ≤ 3 words, ≤ 20 characters |
| `landing.hero.fragment_match` | Hero fragment F2 chip (all widths, `aria-hidden`) | L, ≤ 3 words, ≤ 18 characters |
| `landing.hero.fragment_confirmed` | Hero fragment F3 stamp (≥ 768px, `aria-hidden`) | L, ≤ 2 words, ≤ 20 characters |
| `landing.request.toast_region_label` | Dialog toaster `containerAriaLabel` | A, ≤ 3 words |
| `app.toast.region_label` | App toaster `containerAriaLabel` | A, ≤ 2 words |
| `app.toast.close_label` | Close button on every toast | A, ≤ 3 words |

Changed pattern, same approved strings: `landing.request.error_network`, `error_rate_ip`, `error_rate_global`, `error_rejected`, `error_load`, `retry` (all now render in the dialog toast).

### Approval needed

None of these is in force until the Candidate approves it. Each has a fallback, so the build can proceed.

**(a) Persuade extension, landing only (P6).** Display type (76px two-tone h1, 44px h2), tinted section grounds, a second accent (azure `oklch(0.62 0.15 245)` / `oklch(0.75 0.11 240)`, graphics only), cobalt-duotone inline-SVG illustrations (7 spots plus a hero composition with 4 drifting fragments), and relaxing "cobalt in exactly three places" for illustration strokes and Stops icon discs on the landing page only. The app stays Operate. Route JS rises from 28.2 KB to about 39.5 KB of 50 KB; no cap change. If declined: keep Primer and Sonner, drop grounds, display sizes and fragments, and keep the spot illustrations only if the Candidate wants them.

**(b) GitHub Primer success and danger tokens, app-wide (P7).** Light: success fg #1a7f37 / emphasis #1f883d, danger fg #d1242f / emphasis #cf222e. Dark: #3fb950 / #238636 and #f85149 / #da3633. OKLCH values and measured ratios are in Style decisions. Every text pair is ≥ 4.5:1. Three things change beyond the hue: white text on dark success (was dark ink), dark `--*-text` gets its own value (no longer an alias of the fill), and DESIGN.md's "5.3:1 or more" becomes "at least 4.5:1", because Primer's light success fg measures 5.08:1 on white and 4.62:1 on `--muted`. If declined: keep the current tokens; the landing changes don't depend on them.

**(c) Sonner app-wide, replacing `shared/ui/toast.tsx` (P8).** One headless `EveToast` design for every toast in the app. The landing dialog gets its own toaster for send and load errors (persistent, with Try again where retrying helps, dismissed when the dialog closes). Field errors stay inline; success stays in place. App error toasts move from `role="alert"` to Sonner's polite region. About +3 to 5 KB in the entry closure, first load about 350 KB of 400 KB. If declined: the landing dialog keeps r2's inline alert panels (recoloured by P7 if approved), and the app keeps the Base UI toast.

### TL;DR for downstream agents

- One public page (S1) and one dialog (S2). r2 stands except: a bolder **Persuade** landing (76px two-tone h1, 44px h2, hero gradient field, tinted Stops and Access grounds, cobalt discs on the Stops icons) and an **inline-SVG cobalt-duotone illustration set**: I-STEP-1 to 5, I-STOPS, I-LIMITS, and I-HERO (gradient field plus Eligibility, Match, Confirmed and envelope fragments that enter at frame scenes, drift 4 to 8 px over 6 to 10 s, parallax by transform only, pause off-screen, stop after 60 s, and stay still under reduced motion). All `aria-hidden`; reading order unchanged; route JS about 39.5 KB of 50 KB.
- **Sonner replaces the Base UI toast app-wide** through a headless `EveToast` facade in `shared/ui/toast.tsx`. In the request dialog, network, rate-limit, rejected and load errors become persistent toasts from a dialog-owned toaster (bottom centre, one at a time, Try again on network and load only, dismissed when the dialog closes). Field errors stay inline; success stays in place.
- **GitHub Primer success and danger tokens app-wide**, with OKLCH values, separate dark text tokens, new `--*-muted` badge grounds and measured AA ratios (all text ≥ 4.5:1).
- 6 new copy slots (3 hero fragments, 3 toast accessible names). Approved strings unchanged; five error slots move from panel to toast as-is.
- Approval needed: (a) Persuade, (b) Primer tokens app-wide, (c) Sonner app-wide. Gherkin must move `request-access.feature`'s alert-panel scenarios to toasts. The dialog loses its resting `transform` (grid centring) so the in-dialog toaster positions against the viewport.

## Approval record (orchestrator, 2026-10-21 22:30)
- (a) Persuade extension (landing only), (b) GitHub Primer green and red as app-wide tokens, and (c) Sonner app-wide: all three were approved by the Candidate in chat on 2026-10-21 ("you already have my approval"). Where this spec says "needs approval", read it as approved. The frontend applies the DESIGN.md additions in this spec.
- The hero fragments stop drifting after 60 seconds (WCAG 2.2.2). Accepted as the default; no PM decision needed.
- The in-dialog Toaster with grid centring is accepted. QA must recheck the F-QA-E3-01 centring after the change.
