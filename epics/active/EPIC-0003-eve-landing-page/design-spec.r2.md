# EPIC-0003 design spec: Eve landing page (r2)

Inputs: `prd.r2.md` (binding), `DESIGN.md` (binding), `copy-deck.md` (binding for approved strings), `design-spec.md` (r1), `inspiration.md`, `apps/web/src/app/styles/index.css`, `apps/web/src/shared/ui/{dialog,alert,button-spinner,field,input,textarea}.tsx`, EPIC-0002 `design-spec.r2.md` S14 (public Privacy layout). Mode: Persuade, inside an Operate product's visual world. DESIGN.md wins wherever taste and the system disagree.

Strings: every rendered string has a copy slot keyed `landing.<element>.<state>` in Copy slots below. The copy deck fills each slot under the same key. Approved strings are reused by key and not restated here. New slots carry intent and budget only; the Copywriter writes them.

### UX flows

**F1. Invitee reads and signs in (happy path).** Prerequisite: none. The page is public.
1. The visitor opens `/` from a chat link, often on a phone, with no session.
2. The hero paints `landing.hero.headline` and `landing.hero.subhead` at full opacity (LCP).
3. The hero frame plays Eve's day once (3,260 ms) when half visible, then rests.
4. The visitor scrolls through How Eve works, When Eve stops and asks, and Limits you control. Each section reveals once.
5. The visitor presses `landing.hero.cta` or `landing.access.cta` and goes to `/sign-in`.

**F2. Visitor without an invite requests access (happy path).** Prerequisite: none. No session read, no cookie set.
1. The visitor presses `landing.hero.access_link` or `landing.header.access_link`. The page jumps to section 6, and focus moves to `landing.access.title`.
2. The visitor reads `landing.access.invite`, `landing.access.no_signup` and `landing.access.request_note`.
3. The visitor hovers, focuses or presses `landing.access.request_button`. Hover and focus start loading the dialog chunk.
4. The dialog frame opens at once with `landing.request.title`. If the chunk is still loading, the body shows a skeleton for at most about 300 ms.
5. Focus moves to the email field. The visitor types or autofills an email, and optionally a note.
6. The visitor presses `landing.request.submit`. The button shows the spinner and `landing.request.submit_pending`. A second press sends nothing.
7. The server accepts. The form crossfades in place to the success state (`landing.request.success_heading`, `landing.request.success_body`), and focus moves to `landing.request.success_close`.
8. The visitor presses `landing.request.success_close`, Escape, or the close control. Focus returns to `landing.access.request_button`.

**F3. Most common failure: invalid email.**
1. Steps F2.1 to F2.5, with an email like `name@gmail` or with a pasted trailing space and a comma.
2. On blur, the client trims the value. If it still fails AC 11.5, the field shows `landing.request.email_error_format` inline, with `aria-invalid="true"`.
3. On submit with any invalid field, nothing is sent and focus moves to the first invalid field.
4. The visitor fixes the value. The error clears on the next valid input event, not on every keystroke before that.

**F4. Network failure or 5xx.**
1. F2.6 fails with no response, a timeout or a 5xx.
2. The form stays, with every typed value kept. An inline alert panel above the actions shows `landing.request.error_network` with `landing.request.retry`.
3. "Try again" resubmits the same values. Focus moves to `landing.request.submit`, which shows the pending state.

**F5. Rate limited.**
1. A 429 from the per-IP limit shows `landing.request.error_rate_ip` in an inline alert panel. Values are kept. No retry control, because retrying now fails again.
2. A 429 from the global daily cap shows `landing.request.error_rate_global` the same way.

**F6. Silent drop (server fake success).** Honeypot filled, too fast, coalesced, or mailer unconfigured (AC 11.10, 11.11, 11.16, 11.19). The response is identical to F2.7, and so is the UI. The client has no branch for it.

**F7. Visitor closes mid-way.** Escape, `landing.request.cancel`, the close control or a backdrop click closes the dialog at any state, including while submitting. Typed values are discarded with no confirmation (AC 11.27). An in-flight request is not aborted and its outcome is not shown.

**F8. Signed-in Candidate.** `/` redirects to `/dashboard` (history replace). `/about` shows the page with `landing.header.dashboard`, `landing.hero.cta_dashboard` and `landing.access.cta_dashboard`. The request-access button and dialog work the same for them (AC 11.2).

### References

Mobbin searches run on 21 Oct 2026: "request access modal dialog with email field, optional message and submit button" (screens), "contact form dialog success state replacing the form" (screens), "modal form with inline field validation error and error alert with retry" (screens), "centred hero with headline, sign in button and product UI frame below" (sections), "closing call to action section with sign in and secondary request access button" (sections), "numbered how it works steps in ruled columns" (sections). r1 references from `inspiration.md` (Jitter, Mora, mymind, Dovetail, Chronicle, Intercom) still apply and are not on Mobbin.

| Screen | Reference (Mobbin link) | Adopt | Reject |
|---|---|---|---|
| Request access dialog | [ElevenLabs, Productions Access Request](https://mobbin.com/screens/6c22c217-1ba6-4ca5-aff0-b3bb56519040) | Title on the close row, persistent labels above fields, a large free-text box last, Cancel as a quiet text button beside a filled submit, right-aligned on desktop | Three dropdowns of qualifying questions; the description under the title in the header (our header holds the title only) |
| Request access dialog | [Obvious, Request Invites](https://mobbin.com/screens/b1096eae-c41c-41c5-87ed-710fd24338df) | A small title strip with close, then a divided body; "Reason (optional)" label pattern for the note | Submit and Cancel at equal width, which makes Cancel read as a peer of the primary |
| Request access dialog | [Asana, request access page](https://mobbin.com/screens/92f8660a-4efb-48aa-a61f-35d3d45e3997) | An optional "message for approver" as the only extra field; one line saying who will see the request | The illustration and the full-page layout |
| Request access dialog | [Homerun, Invite team member error](https://mobbin.com/screens/bdb279a0-09ed-469f-a0bf-0eb576014b78) | Inline field error directly under the field, field border in the error colour, header divider and footer divider | Lowercase, code-like error text ("email must be a valid email") |
| Request access dialog | [ChatGPT, Edit email error](https://mobbin.com/screens/c65d4bbb-9b0d-4400-8188-a01d371fe6fd) | Server failure shown near the action without clearing the field | Putting a network error under the email field, where it reads as a validation error; ours is a separate panel with "Try again" |
| Request access dialog | [Square, Send referral](https://mobbin.com/screens/0e5cf3c6-36ce-497c-96a2-d2278c7499ed) | A short consent and privacy line with an inline link below the field, above the action; icon plus text on the error | Submit placed in the header; error shown as a field error for a network fault |
| Request access, success | [Qatalog, feedback sent](https://mobbin.com/screens/da0b44b7-8eaa-4a0f-8453-6172b7af2f46) | Success replaces the form inside the same dialog, short heading, one line, one Close button | A large filled check circle and a promise about what happens next |
| Request access, success | [GoFundMe, Report submitted](https://mobbin.com/screens/584dafba-8947-4966-9c70-355680a73e3a) | Small check icon above a two-line message, close control kept in place | The success header losing its title |
| Request access, success | [Eventbrite, Contact the organizer](https://mobbin.com/screens/04fcbdcf-2d96-4572-852f-c49f657a0064) | The dialog keeps its title in the header while the body changes to success | "Organizers typically respond within 4 business days": we promise no reply time (AC 11.3) |
| Request access, success | [Bonsai, Thanks for your feedback](https://mobbin.com/screens/71695483-47e1-44f7-afc2-df924982f5a6) | Nothing | Oversized check, exclamation mark, celebration tone, close control outside the panel |
| Landing, hero | [Craft hero](https://mobbin.com/sites/sections/81874e27-d807-48c6-8bf3-c2efd62b8c2f) | Centred two-line headline, two-line subhead, one CTA, product frame starting inside the first viewport | Gradient wash, floating notification over the frame, "Free" CTA |
| Landing, hero | [Evernote hero](https://mobbin.com/sites/sections/8fe92469-21f1-4375-a8f1-5a24c5448efb) | One filled CTA with a quiet secondary line directly below it, product UI below the text | Filled header button competing with the hero button |
| Landing, how it works | [Beside, How it works](https://mobbin.com/sites/sections/2cfd3169-f61f-4ca5-bd2a-67627febbc84) | Small mono step numbers, short bold titles, one muted sentence, no icons, no cards | The label-only section heading; ours keeps an `h2` |
| Landing, how it works | [ClassPass, Here's how it works](https://mobbin.com/sites/sections/193363c3-3373-49a5-a1d0-00ff01f07b4d) | Verb-first step titles | Filled cobalt number circles: cobalt is reserved for action, focus and links |
| Landing, section 6 | [Steep, closing CTA](https://mobbin.com/sites/sections/3065bb4b-1544-41d4-9d31-86cb701d02d8) | A filled primary next to a clearly lighter outline secondary for the "talk to us" path | Free-trial copy |
| Landing, section 6 | [Contra, closing CTA](https://mobbin.com/sites/sections/66f6354b-428e-435a-9878-c46e38c9c249) | The secondary path introduced by a short question ("On a big team?") so it reads as for a different visitor | A text link for the secondary: our request opens a dialog, so it is a button (AC 1.2) |
| Landing, section 6 | [Superhuman, Request early access](https://mobbin.com/sites/sections/acf780ec-0fc5-44f2-893c-2171364d1adb) | Nothing | A request-access button as the page's primary action: on Eve it is never filled (AC 1.2, 1.3) |
| Landing, header | [Maze hero and header](https://mobbin.com/sites/sections/26e3e993-5f8b-43a3-82a3-92893f3150b4) | Outline "Log in" in the header | Filled "Contact sales" in the header beside a filled hero button |

### Screen blueprints

#### S1. Landing page (`/`, and `/about` per F8)

- **Goal**: decide whether Eve is worth signing in to, or asking for an invite.
- **Primary action**: Sign in (`landing.hero.cta`, repeated as `landing.access.cta`). One filled button in view at any scroll position (AC 1.3). The hero and section 6 never share a viewport.
- **Reading order**:
  1. `landing.skip.link` (on focus only)
  2. Header: wordmark (`landing.a11y.home_link`), `landing.header.access_link`, `landing.header.sign_in`
  3. `landing.hero.headline`, `landing.hero.subhead`
  4. `landing.hero.cta`, `landing.hero.access_link`
  5. `landing.hero.note`
  6. `landing.a11y.frame_summary` (screen readers only), then the frame: `landing.frame.label`, then the frame strings in 4.2 order, `landing.frame.paused`, `landing.frame.replay`
  7. `landing.steps.title`, then for each of five steps `landing.steps.step_N_title` and `landing.steps.step_N_body`
  8. `landing.stops.title`, `landing.stops.intro`, nine `landing.stops.reason_*`, `landing.stops.close`
  9. `landing.limits.title`, `landing.limits.intro`, five `landing.limits.*_term` / `*_value` pairs
  10. `landing.access.title`, `landing.access.invite`, `landing.access.no_signup`
  11. `landing.access.request_note`, then `landing.access.request_button` (r2, replaces `contact_note` and `contact_link`)
  12. `landing.access.signed_invite`
  13. `landing.access.data_line` with `landing.access.privacy_link`
  14. `landing.access.cta`
  15. Footer: wordmark, `landing.footer.privacy`
- **Disclosure**: the request form sits behind `landing.access.request_button` (dialog S2). AI-provider detail sits behind `landing.access.privacy_link` (`/privacy`). The frame's full story repeats in section 3 as text, so nothing exists only in motion.
- **Wireframe, 375** (container 343, gutter 16; the same rules hold from 360 to 767):

```
┌─────────────────── 375 ───────────────────┐
│ (e) Eve      How access works  [Sign in]   │ header 56, sticky; outline button
├────────────────────────────────────────────┤
│ 40                                         │
│ Applies for you.                           │ h1 36/1.1, left aligned, 3 lines
│ Asks instead of                            │
│ guessing.                                  │
│ 16                                         │
│ Eve finds roles you can be hired for and   │ subhead 16/1.5 muted, 3 lines
│ writes resumes from your record. At most   │
│ five applications a day.                   │
│ 24                                         │
│ [■■■■■■■■■■■■ Sign in ■■■■■■■■■■■■■]       │ filled, full width, 44
│          How access works ↓                │ link, 44 hit area
│     Access is by invite only. There is     │ note 13 muted
│ 40                                         │
│ ┌────────────────────────────────────────┐ │
│ │ Example. Made-up company and role.     │ │ strip 36
│ ├────────────────────────────────────────┤ │
│ │ posting · 3 rules · Match              │ │ one column, padding 16
│ │ fact ↓ tailored line                   │ │ ≈ 648 tall
│ │ status · evidence                      │ │
│ │ [email card]                           │ │
│ └────────────────────────────────────────┘ │
│                         Paused  ↺ Replay   │
│ 56                                         │
├━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┤ ledger rule
│ How Eve works                              │ h2 26
│ 01  Find postings                          │ number above title, rows
│     sentence                               │
│ ──────────────────────────────────────     │
│ 02 … 05                                    │
├━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┤
│ When Eve stops and asks · intro            │
│ ─ ⓘ item  (×9, one column)                 │
│ closing line                               │
├━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┤
│ Limits you control · intro                 │
│ term / value stacked (×5)                  │
├━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┤
│ How access works                           │ h2, focus target
│ 16                                         │
│ access.invite                              │ 16/1.55
│ 12                                         │
│ access.no_signup                           │
│ 12                                         │
│ access.request_note                        │ 16/1.55
│ 12                                         │
│ [ Request access ]                         │ outline, content width, 40 tall
│ 24                                         │
│ access.signed_invite                       │
│ 24                                         │
│ access.data_line … Privacy page            │ 13 muted
│ 32                                         │
│ [■■■■■■■■■■■■ Sign in ■■■■■■■■■■■■■]       │ filled, full width, 44
├━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┤
│ (e) Eve                          Privacy   │
│ E V E  (outline, aria-hidden)              │
└────────────────────────────────────────────┘
```

- **Wireframe, 1280** (container 1120, gutter 24; unchanged from r1 2.3 except section 6):

```
┌──────────────────────────── 1120 ─────────────────────────────┐
│ (e) Eve                            How access works  [Sign in] │ 56
└────────────────────────────────────────────────────────────────┘
  88
                       Applies for you.                            h1 56/1.05, centred
                   Asks instead of guessing.
  20
      Eve finds roles you can be hired for and writes resumes      subhead 18, max 620
      from your record. At most five applications a day.
  32
                [■ Sign in ■]    How access works ↓                40 tall, gap 24
  16
            Access is by invite only. There is no sign-up.
  56
     ┌──────────────────────── 960 ─────────────────────────┐
     │ Example. Made-up company and role.                   │
     ├──────────────────────────┬───────────────────────────┤
     │ posting, 5 rules, Match  │ resume, status, email     │ 528 | 32 | 352
     └──────────────────────────┴───────────────────────────┘
                                              Paused  ↺ Replay
  96
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  How Eve works          01 │ 02 │ 03 │ 04 │ 05 (ruled columns)
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  When Eve stops and asks   3 × 3 items, closing line
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Limits you control │ term │ value   (split 320 | 64 | 736)
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  96
  How access works                                  h2, left, max 760
  16
  access.invite                                     16/1.55
  12
  access.no_signup
  12
  access.request_note   [ Request access ]          one row from md: text, 16, button
  24                                                (wraps under the text if it can't fit)
  access.signed_invite
  24
  access.data_line … Privacy page                   13 muted
  32
  [■ Sign in ■]                                     filled, 40
  96
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  (e) Eve                                                 Privacy
  E   V   E   (outline, aria-hidden, 1120 × 336)
```

**Request access trigger (r2).** `Button variant="outline"` at the default size (`h-8`, `h-10` on coarse pointers), with no icon. It is never filled: the filled closing "Sign in" sits 24 to 40px below it, and AC 1.3 allows one filled button in view. Outline beats ghost here. A ghost button on a white page reads as a link and gets lost between two paragraphs, while an outline keeps a visible boundary (3:1 is not required for the border, because the label carries the affordance). Content width at every breakpoint; at 375 it does not stretch full width, so its weight stays below the full-width filled "Sign in". From `md` the note and the button share one baseline-aligned row (`display: flex; flex-wrap: wrap; align-items: center; column-gap: 16px; row-gap: 12px`). Below `md` the button sits under the note. It always renders, mailer configured or not (AC 1.2). Hovering or focusing it starts the dialog chunk prefetch (AC 7.6). It is a `button` that opens a dialog, not a link (`aria-haspopup="dialog"`, and `aria-expanded` from the Base UI trigger). The order "request" before "got an invite" follows F2. The visitor who has no invite meets their path first, and the invited visitor's line sits next to the closing Sign in it leads to.

Section 6 reveal (from r1 5): three items, the text block (title to `signed_invite`, the request row included), the data line, and the button. 8px, 240ms, 60ms stagger. The Request access button is clickable from its first frame.

#### S2. Request access dialog

- **Goal**: leave an email (and an optional note) for the person who runs Eve.
- **Primary action**: `landing.request.submit`. While the dialog is open it is the only filled button in view, because the page behind sits under the scrim and is inert (AC 11.1).
- **Reading order** (form state):
  1. Header: `landing.request.title` and the close control (`landing.request.close_label`), on one line. Divider.
  2. `landing.request.intro`: the dialog's `aria-describedby` target, the first line in the body.
  3. `landing.request.email_label`, the email field, `landing.request.email_error_*` when invalid
  4. `landing.request.note_label`, the note field, `landing.request.note_hint` or `landing.request.note_counter`, `landing.request.note_error_too_long` when over
  5. Alert panel, only after a failed send: `landing.request.error_network` with `landing.request.retry`, or `landing.request.error_rate_ip`, `landing.request.error_rate_global`, `landing.request.error_rejected`
  6. `landing.request.privacy_notice` with `landing.request.privacy_link`
  7. Actions: `landing.request.cancel`, `landing.request.submit` (`landing.request.submit_pending` in flight)
  8. Honeypot: `landing.request.honeypot_label`, out of reading order, hidden from everyone
- **Reading order** (success state): header unchanged, `landing.request.success_heading`, `landing.request.success_body`, `landing.request.success_close`.
- **Disclosure**: retention and sharing detail sits behind `landing.request.privacy_link` (`/privacy`, new tab). The note's remaining count appears only from 400 characters. Error panels appear only after a failed send.
- **Structure**:
  - Built on `shared/ui/dialog.tsx` (`Dialog`, `DialogContent`, `DialogTitle`, `DialogDescription`), with `showCloseButton={false}`, because the close control moves into the header row. No change to the shared primitive; landing-only class overrides.
  - Panel: `rounded-2xl bg-popover ring-1 ring-border shadow-overlay` (DESIGN rule 6: overlays get the soft offset shadow). Width `min(440px, 100% - 32px)`. `max-height: calc(100dvh - 32px)`. The header stays put and the body scrolls (`overflow-y: auto; overscroll-behavior: contain`).
  - Header: `display: flex; align-items: center; justify-content: space-between; gap: 12px; padding: 16px 16px 16px 24px; border-bottom: 1px solid var(--border)`. Title is `DialogTitle` (Bricolage 20px, 600, -0.015em, DESIGN "dialog titles use Bricolage"), one line, `min-width: 0`, wraps to 2 lines before it truncates. Close is `Button variant="ghost" size="icon-sm"` with `XIcon` and an sr-only `landing.request.close_label`, `flex-shrink: 0`.
  - Body: `padding: 20px 24px 24px; display: grid; gap: 20px`. Fields use `shared/ui/field.tsx` (`Field`, `FieldLabel`, `FieldDescription`, `FieldError`), label above, 8px to the control, 6px to the hint or error.
  - Email: `Input type="email" autocomplete="email" inputmode="email" autocapitalize="off" spellcheck="false" required`, 40px tall (44 on coarse), `font-size: 16px` below `md` so iOS Safari does not zoom the page on focus.
  - Note: `Textarea`, 4 rows (about 100px), `resize: vertical`, `min-height: 88px`, `max-height: 240px`, then it scrolls. No `maxlength` attribute (see Worst-case data). Under it, one 13px muted row: `note_hint` at the left until 400 characters, then the counter at the right, with `font-variant-numeric: tabular-nums` so the number doesn't jitter.
  - Privacy notice: 13/1.45 muted, link underlined, `target="_blank" rel="noopener"`. It sits directly above the actions, after the fields, so it is read just before the commitment.
  - Actions: one row, `justify-content: flex-end; gap: 8px`. `Cancel` is `variant="ghost"`, `Send request` is the default filled button. Below 400px wide they stack full width, Send on top and Cancel below. The DOM order is Send then Cancel at every width; from 400px `flex-direction: row-reverse` puts Cancel visually left of Send. Tab order therefore reaches Send first. Visual and focus order agree on phones, and on desktop the one inversion (Cancel sits left but is tabbed second) matches the platform dialog convention and keeps a meaningful sequence (2.4.3).
  - Honeypot: one text input inside the form, wrapped in a `div` with `aria-hidden="true"` and the sr-only-plus-offscreen recipe (`position: absolute; left: -10000px; width: 1px; height: 1px; overflow: hidden`), with `tabindex="-1"` and `autocomplete="off"`. Its `name` and label avoid every autofill heuristic (no email, name, company, url, website, phone), so Chrome's autofill can't fill it on a real person's behalf (AC 11.10; raised with the Architect on the board). `display: none` is not used, because some bots skip hidden fields.
  - Success: the form and the success block share one grid cell (`grid-area: 1 / 1`). The inactive one gets `visibility: hidden` and `inert` after the crossfade, so the panel keeps the form's height and doesn't jump (AC 11.29). The success block is vertically centred in that cell: `CircleCheck` 20px in `--success-text`, 12px, heading (Geist 16px, 600), 4px, body (14px muted), 20px, `Close` as an outline button at content width, centred. No large circle, no colour wash (Bonsai rejected).
- **Wireframe, 375** (panel 343 wide, top-anchored below `sm`, see Responsive):

```
┌──────────────── 343 ────────────────┐
│ Request access                  [×] │ header 56: title Bricolage 20, ghost icon-sm
├─────────────────────────────────────┤ divider (border-b)
│ request.intro (1 to 2 lines, muted) │ 14/1.5
│ 20                                  │
│ Email                               │ label 13.5/500
│ ┌─────────────────────────────────┐ │
│ │ name@example.com                │ │ 44 on coarse, 16px text
│ └─────────────────────────────────┘ │
│ ⓘ email error (only when invalid)   │ 13 destructive-text
│ 20                                  │
│ Note (optional)                     │
│ ┌─────────────────────────────────┐ │
│ │                                 │ │ 4 rows, resizable
│ │                                 │ │
│ └─────────────────────────────────┘ │
│ note.hint            87 left        │ 13 muted; counter from 400 only
│ 20                                  │
│ ┌ alert panel (after failed send) ┐ │ inline Alert, icon + text
│ │ ⓘ error text          [Try again]│ │ retry only for network errors
│ └─────────────────────────────────┘ │
│ We'll keep your email and note …    │ privacy notice 13 muted
│ … Privacy ↗                         │
│ 24                                  │
│ [■■■■■■■■ Send request ■■■■■■■■■]   │ filled, full width, 44
│ 8                                   │
│ [          Cancel           ]       │ ghost, full width, 44
└─────────────────────────────────────┘
```

- **Wireframe, 1280** (panel 440 wide, centred in the viewport):

```
                ┌──────────────────── 440 ────────────────────┐
                │ Request access                          [×] │ 56
                ├─────────────────────────────────────────────┤
                │ request.intro                               │
                │                                             │
                │ Email                                       │
                │ [ name@example.com                        ] │ 32 fine pointer
                │                                             │
                │ Note (optional)                             │
                │ [                                         ] │
                │ [                                         ] │ 4 rows
                │ note.hint                                   │
                │                                             │
                │ We'll keep your email and note for 90 days  │
                │ and use them only to reply to you. Privacy ↗│
                │                                             │
                │                      Cancel  [■ Send request]│ ghost + filled, right
                └─────────────────────────────────────────────┘
   scrim: var(--scrim) over the whole page; page behind inert
```

- **Wireframe, success state** (same panel, same height as the form it replaced):

```
┌──────────────── 343 / 440 ──────────────┐
│ Request access                      [×] │
├─────────────────────────────────────────┤
│                                         │
│                   ✓                     │ CircleCheck 20, success-text
│        request.success_heading          │ 16/600
│         request.success_body            │ 14 muted, max 2 lines
│                                         │
│              [  Close  ]                │ outline, focus lands here
│                                         │
└─────────────────────────────────────────┘
```

### Screen and component inventory

| Screen/Component | Purpose | Key elements | Notes |
|---|---|---|---|
| S1 Landing page `/` | Explain Eve and route to sign-in or a request | Header, hero, frame, sections 3 to 6, footer | Outside the app shell. `/about` renders the same page (F8). No loading or error state of its own (page-structure.feature:179). |
| `PublicHeader` widget | Wordmark, jump link, sign-in | Wordmark link, `landing.header.access_link`, outline `landing.header.sign_in` | Shared with the signed-out Privacy page (EPIC-0002 S14). Sticky, translucent; r1 2.2 rules unchanged. |
| Hero | Headline, one filled action | h1, subhead, filled Sign in, jump link, note | LCP. Never animates. |
| Hero product frame | Show one Application's day | Strip, posting, rules, Match, fact, tailored line, status, email card, Replay, Paused | r1 4.1 to 4.7 unchanged, carried by reference below. `aria-hidden`, `inert`. |
| Steps (section 3) | Five-step story in text | `ol` of five `h3` plus sentence | Ruled columns at 1280, rows below. |
| Stops (section 4) | The nine Blocked reasons | `ul` of nine icon plus text items, closing line | No item is interactive. |
| Limits (section 5) | Five controls | `dl` | Split layout at 1280. |
| Access (section 6) | Invite-only, request path, sign-in | Four paragraphs, request row, data line, filled Sign in | r2: request row replaces the `mailto:` line. |
| `RequestAccessButton` | Open S2, prefetch its chunk | Outline `Button`, `aria-haspopup="dialog"` | In the landing route chunk. Always rendered. |
| S2 `RequestAccessDialog` | Collect email and note | Header (title, close), intro, email, note with counter, alert slot, privacy notice, Cancel, Send request, honeypot | Lazy chunk, 15 KB gzipped at most (AC 7.6). States: loading-chunk, idle, submitting, field error, send error (network, rate IP, rate global, rejected), success. |
| S2 chunk-loading skeleton | Keep the 300 ms open promise | Real header (title and close, from the landing chunk); body of three muted bars (label 80×12, field full×40, field full×100) | Shown only if the chunk is not ready when the frame opens. No spinner. `aria-busy="true"` on the body. Replaced in place, no fade, once the chunk mounts. |
| S2 chunk-failed state | The lazy import itself failed | Inline alert panel `landing.request.error_load` with `landing.request.retry`, Close | Retry re-runs the import. Values can't be lost because no form ever mounted. |
| Footer | Wordmark and Privacy | Wordmark link, Privacy link, outline wordmark SVG | Unchanged. |

### Feedback matrix

Tone and weight vocabulary from DESIGN.md and the designer status rules. Every server and network outcome is announced through one polite live region inside the dialog (AC 11.28). Field errors are announced through `aria-describedby` and focus.

| Event | Pattern | Tone | Weight | Icon | Copy slot ID | Recovery action |
|---|---|---|---|---|---|---|
| Hero or header jump link pressed | Scroll and focus move (no message) | Neutral | Plain | none | `landing.access.title` receives focus | n/a |
| Request access pressed, chunk ready | Dialog opens, focus to email | Neutral | n/a | none | `landing.request.title` | n/a |
| Request access pressed, chunk still loading | Dialog frame with skeleton body | Neutral | Outline (in progress) | none | `landing.request.title`; skeleton has no text | Waits; Escape still closes |
| Chunk import fails | Inline alert panel in the dialog body | Destructive | Strong | `CircleAlert` | `landing.request.error_load` | `landing.request.retry` re-imports |
| Email empty on blur | Nothing (blur alone never flags an untouched empty field) | | | | | |
| Email empty on submit | Inline field error, focus to field | Destructive | Strong | `CircleAlert` 14px | `landing.request.email_error_required` | Type an email; clears on next valid input |
| Email invalid on blur or submit | Inline field error | Destructive | Strong | `CircleAlert` 14px | `landing.request.email_error_format` | Fix the value; clears on next valid input |
| Email over 254 characters after trimming | Inline field error | Destructive | Strong | `CircleAlert` 14px | `landing.request.email_error_too_long` | Shorten |
| Note reaches 400 characters | Counter appears | Neutral | Plain | none | `landing.request.note_counter` | n/a |
| Note over 500 characters | Counter turns destructive, inline field error on submit | Destructive | Strong | `CircleAlert` 14px | `landing.request.note_counter_over`, `landing.request.note_error_too_long` | Shorten; submit stays enabled and re-validates |
| Send pressed, all valid | Button spinner and progressive label; fields `readonly`, not disabled | Neutral | Outline (in progress) | `ButtonSpinner` | `landing.request.submit_pending` | n/a; second press ignored |
| 2xx accepted (real) | Form crossfades to success block in place; focus to Close | Success | Plain (settled) | `CircleCheck` 20px | `landing.request.success_heading`, `landing.request.success_body`, `landing.request.success_close` | Close, Escape, close control |
| 2xx accepted (fake: honeypot, too fast, coalesced, mailer off) | Identical to the row above | Success | Plain | `CircleCheck` | same | same |
| 400 with field codes | Inline field errors from the codes; focus to first invalid field | Destructive | Strong | `CircleAlert` 14px | the matching `landing.request.*_error_*` slot | Fix and resend |
| 429 per-IP | Inline alert panel above the privacy notice; values kept; no retry button | Warning | Strong | `Clock` | `landing.request.error_rate_ip` | Close and come back later |
| 429 global daily cap | Inline alert panel; values kept; no retry button | Warning | Strong | `Clock` | `landing.request.error_rate_global` | Come back tomorrow |
| Network failure, timeout (15 s) or 5xx | Inline alert panel; values kept | Destructive | Strong | `WifiOff` for no response, `CircleAlert` for 5xx | `landing.request.error_network` | `landing.request.retry` resends the same values |
| Other 4xx (403 Origin, 413, unknown field) | Inline alert panel; values kept; no retry | Destructive | Strong | `CircleAlert` | `landing.request.error_rejected` | Close; the page has no other path (no `mailto:`) |
| Escape, Cancel, close control, backdrop | Dialog exits; focus to `landing.access.request_button` | Neutral | n/a | none | none | n/a; values discarded |
| Dialog closed while submitting | Dialog exits; request continues; outcome not shown | Neutral | n/a | none | none | Reopening shows a fresh idle form |

Why an inline panel and not a toast for send failures: the visitor's next action is in the dialog (retry or edit), and a toast would sit outside the inert boundary. Why warning, not destructive, for rate limits: nothing broke, and the visitor did nothing wrong; it asks them to wait. Why no retry on 429: an immediate retry fails again and teaches the wrong action.

### Status map

| Status | Weight | Tone | Icon | Why this weight |
|---|---|---|---|---|
| Field error (email, note) | Strong (destructive text, input border `--destructive`, `aria-invalid`) | Destructive | `CircleAlert` | The visitor must act before anything is sent. |
| Note counter, under 500 | Plain | Neutral (muted, tabular) | none | A secondary fact. It's not a warning until it's over; colour on an in-range count would read as an error. |
| Note counter, over 500 | Strong | Destructive (`--destructive-text`) | none; the field error below carries the icon | Same field-level issue; one icon per message. |
| Submitting | Outline (in progress) | Neutral | `ButtonSpinner` (static under reduced motion) | Something is happening; nothing to act on. |
| Sent | Plain (settled) | Success (`--success-text` icon only, text in foreground) | `CircleCheck` | Settled and low-stakes. A filled success badge or green panel would over-celebrate a note to a stranger. |
| Rate limited (IP, global) | Strong | Warning (`Alert` with `--warning-text` icon, text in foreground) | `Clock` | The visitor must change plans (wait). Clock says why without blame. |
| Send failed (network, 5xx) | Strong | Destructive (`Alert variant="destructive"`) | `WifiOff` / `CircleAlert` | Failed send: persistent panel with a recovery action, per the status rules. |
| Rejected (other 4xx) | Strong | Destructive | `CircleAlert` | The send failed and retrying won't help; the panel must stay until the visitor closes. |
| Chunk loading | Outline | Neutral | none (skeleton bars) | Brief and expected; a spinner for under 300 ms would flash. |
| Hero frame badges (Met, Unverified, Not applicable, Prepared for you, Strong core Match, Confirmed Submission) | As r1 4.1 | As r1 4.1 | As r1 4.1 | Unchanged; they copy the app's real vocabulary (AC 2.8, 6.8). |

The `Alert` primitive has `default` and `destructive` variants only. The warning panel uses `variant="default"` with the icon in `--warning-text`. That is a landing-local class, not a new variant, so `shared/ui/alert.tsx` stays untouched.

### Copy slots

Keys follow `screen.element.state` and are the copy-deck keys. "Approved" means the string is already in `copy-deck.md` under that key and is reused unchanged; its intent is recorded so a later edit can be checked against it. "New" slots have no words here; the Copywriter writes them. Where PRD r2 already fixes wording for a new slot, the slot says so, and the Copywriter either uses it or reports a conflict. The r1 C-LAND IDs map one to one onto these keys; the C-LAND IDs are retired.

Budget legend: H = heading (8 words or fewer), B = body (25 words or fewer), L = label or button (3 words or fewer unless stated), A = accessible name only (not visible).

**Page meta and chrome**

| ID | Screen/Component | Situation | Condition | Intent | Budget | Gherkin ID |
|---|---|---|---|---|---|---|
| `landing.meta.title` | `<title>`, `og:title` source | Tab, search result | Always | Approved. Eve and its one promise: asks instead of guessing. | 60 chars | meta-seo.feature:15 |
| `landing.meta.og_title` | `og:title`, `twitter:title` | Link preview | Always | Approved. | 60 chars | meta-seo.feature |
| `landing.meta.description` | meta description | Search result | Always | Approved. Eligibility, own-record resumes, daily cap, invite-only. | 155 chars | meta-seo.feature:16 |
| `landing.meta.og_description` | `og:description` | Link preview | Always | Approved. | 155 chars | meta-seo.feature |
| `landing.meta.og_image_alt` | `og:image:alt` | Link preview | Always | Approved. Describes the social image text. | 1 sentence | meta-seo.feature |
| `landing.skip.link` | Skip link | Keyboard, first Tab | On focus only | Approved. | L | a11y-keyboard.feature:46 |
| `landing.a11y.home_link` | Wordmark link name | Header and footer | Always | Approved. | A | a11y-keyboard.feature |
| `landing.a11y.header_nav` | Header `nav` label | Screen reader | Always | Approved. | A | a11y-keyboard.feature |
| `landing.header.access_link` | Header text link | Signed out or in | Viewport 360px and wider | Approved. Jump to section 6. | L | page-structure.feature:38 |
| `landing.header.sign_in` | Header outline button | No session | Always | Approved. | L | page-structure.feature:39 |
| `landing.header.dashboard` | Header outline button | `/about` with a session | Session present | Approved. | L | routing.feature:48 |

**Hero**

| ID | Screen/Component | Situation | Condition | Intent | Budget | Gherkin ID |
|---|---|---|---|---|---|---|
| `landing.hero.headline` | h1 | First paint, LCP | Always | Approved: "Applies for you. Asks instead of guessing." Do not change. | H (7 words) | page-structure.feature:43 |
| `landing.hero.subhead` | Subhead | First paint | Always | Approved (20 words). | B | page-structure.feature:44 |
| `landing.hero.cta` | Filled button | No session | Always | Approved. | L | page-structure.feature:45 |
| `landing.hero.cta_dashboard` | Filled button | `/about` with a session | Session present | Approved. | L | routing.feature:49 |
| `landing.hero.access_link` | Text link with arrow | Below the CTA | Always | Approved. Jump to section 6. | L | page-structure.feature:46 |
| `landing.hero.note` | Muted note | Below the actions | Always | Approved. Invite-only, no sign-up. | B (1 line at 1280) | page-structure.feature:47 |

**Hero frame** (all approved, fictional, under the Example label; r1 3.2 order)

| ID | Screen/Component | Situation | Condition | Intent | Budget | Gherkin ID |
|---|---|---|---|---|---|---|
| `landing.frame.label` | Frame strip | Always visible | Always | Approved. Says the data is made up. | 1 line at 328px | hero-frame.feature:63 |
| `landing.frame.role`, `.company`, `.requisition`, `.meta` | Posting block | Frame | Always | Approved fictional posting. | 1 line each at 1280 | hero-frame.feature:48 |
| `landing.frame.eligibility_title`, `.rule_location`, `.rule_sponsorship`, `.rule_pay`, `.rule_hours`, `.rule_industry` | Eligibility block | Frame | Sponsorship and Industry hidden below 768px | Approved; badge labels reuse the app's Eligibility labels. | L each | hero-frame.feature |
| `landing.frame.match_badge`, `.match_line` | Match block | Frame | Always | Approved. | L / 1 line | hero-frame.feature:50 |
| `landing.frame.fact_label`, `.fact`, `.line_label`, `.line` | Resume block | Frame | Always | Approved. Same facts, new wording. `.line` splits into four chunks at the phrase boundaries in r1 3.2. | 2 lines each at 352px | hero-frame.feature |
| `landing.frame.status_label`, `.status_prepared`, `.status_confirmed`, `.evidence` | Status block | Frame | `.status_prepared` hidden at rest | Approved. | L / 1 line | hero-frame.feature |
| `landing.frame.mail_from`, `.mail_time`, `.mail_subject`, `.mail_preheader` | Email card | Frame | Always | Approved. Subject truncates at 1 line, preheader clamps at 2. | 1 / 2 lines | hero-frame.feature |
| `landing.frame.replay` | Ghost button | Under the frame | Motion allowed | Approved. | L | hero-frame.feature:75 |
| `landing.a11y.replay` | Replay name | Screen reader | Motion allowed | Approved. | A | hero-frame.feature:82 |
| `landing.frame.paused` | Muted label | Hover pause only | `hover` is the only pause reason | Approved. | L | hero-frame.feature:160 |
| `landing.a11y.frame_summary` | sr-only paragraph | Before the frame | Always | Approved (r1 4.7). Over the B budget by reason: it replaces a visual sequence for screen-reader users and must carry all six scenes. | about 90 words | hero-frame.feature:246 |

**Sections 3 to 5** (all approved)

| ID | Screen/Component | Situation | Condition | Intent | Budget | Gherkin ID |
|---|---|---|---|---|---|---|
| `landing.steps.title` | Section 3 h2 | Scroll | Always | Approved. | H | page-structure.feature |
| `landing.steps.step_N_title` (N = 1 to 5) | Step h3 | Scroll | Always | Approved. Verb-first. | 4 words | page-structure.feature:54-58 |
| `landing.steps.step_N_body` (N = 1 to 5) | Step sentence | Scroll | Always | Approved. Over the B budget for steps 2, 3 and 4 by reason: each carries a claim from the claims table that loses its truth if cut (K-UNVER, K-DOCS, K-CONFIRM). Max 3 lines at 224px is relaxed to 6 for the 1280 column. | up to 32 words | truthfulness.feature:138 |
| `landing.stops.title` | Section 4 h2 | Scroll | Always | Approved. | H | page-structure.feature |
| `landing.stops.intro` | Section 4 intro | Scroll | Always | Approved. | B | page-structure.feature:63 |
| `landing.stops.reason_answer`, `_login`, `_verification`, `_captcha`, `_assessment`, `_declaration`, `_personal_data`, `_same_company`, `_form` | Nine list items | Scroll | Always | Approved. One Blocked reason each. | 3 lines at 328px | page-structure.feature:62 |
| `landing.stops.close` | Closing line | Scroll | Always | Approved. | B | page-structure.feature:75 |
| `landing.limits.title` | Section 5 h2 | Scroll | Always | Approved. | H | page-structure.feature |
| `landing.limits.intro` | Left column | Scroll | Always | Approved. | B | page-structure.feature:79 |
| `landing.limits.{cap,gate,pause,cost,outcome}_term` | `dt` | Scroll | Always | Approved. | L | page-structure.feature |
| `landing.limits.{cap,gate,pause,cost,outcome}_value` | `dd` | Scroll | Always | Approved. | B | truthfulness.feature:149 |

**Section 6 and footer**

| ID | Screen/Component | Situation | Condition | Intent | Budget | Gherkin ID |
|---|---|---|---|---|---|---|
| `landing.access.title` | Section 6 h2, focus target | Scroll or jump | Always | Approved. | H | page-structure.feature:123 |
| `landing.access.invite` | Paragraph 1 | Section 6 | Always | Approved. | B | access-contact.feature:25 |
| `landing.access.no_signup` | Paragraph 2 | Section 6 | Always | Approved. | B | access-contact.feature:26 |
| `landing.access.request_note` | Paragraph 3, beside the button | Visitor has no invite | Always (mailer state never changes it) | New. Replaces `contact_note`. Tells a visitor without an invite they can ask the person who runs Eve, and sets the expectation that a person decides. No promise of a reply or a time. Must not repeat the button label. Must read as a lead-in to the button, so it ends without a link. | B, at most 12 words | none yet (access-contact.feature needs r1) |
| `landing.access.request_button` | Outline button, opens S2 | Section 6 | Always | New. PRD AC 1.2 and 11.1 name it "Request access", and the dialog title must match it. Verb plus object. | L (2 words) | none yet |
| `landing.access.signed_invite` | Paragraph 4 | Section 6 | Always | Approved. | B | access-contact.feature:28 |
| `landing.access.data_line` | Muted line | Section 6 | Always | Approved. | B | access-contact.feature:29 |
| `landing.access.privacy_link` | Inline link in the data line | Section 6 | Always | Approved. | L | access-contact.feature:41 |
| `landing.access.cta` | Filled button | No session | Always | Approved. | L | page-structure.feature:93 |
| `landing.access.cta_dashboard` | Filled button | `/about` with a session | Session present | Approved. | L | routing.feature:50 |
| `landing.footer.privacy` | Footer link | Always | Always | Approved. | L | page-structure.feature:98 |

Retired in r2: `landing.access.contact_note`, `landing.access.contact_link`, `landing.a11y.contact_link`. The Copywriter deletes them from the deck, and the Gherkin writer drops them from `access-contact.feature`.

**Request access dialog (S2), all new**

| ID | Screen/Component | Situation | Condition | Intent | Budget | Gherkin ID |
|---|---|---|---|---|---|---|
| `landing.request.title` | Dialog header title, `aria-labelledby` | Every dialog state | Always | Names the task. Must equal `landing.access.request_button` so the visitor knows the click landed. PRD AC 11.1 fixes "Request access". | H, at most 6 words (overlay rule) | none yet |
| `landing.request.close_label` | Close icon button name | Header | Always | Names the action for screen readers. Same word as the success button. | A | none yet |
| `landing.request.intro` | First body line, `aria-describedby` | Idle, submitting, errors | Form state | One fact: the request goes to the person who runs Eve, who decides on invites. Must not restate the title, promise a reply, or mention a list. | B, at most 16 words | none yet |
| `landing.request.email_label` | Email label | Form | Always | The field. PRD AC 11.28 fixes "Email". | L (1 word) | none yet |
| `landing.request.email_placeholder` | Email placeholder | Field empty | Field empty | An example address only, never an instruction (the label is the instruction). Must use a reserved example domain. | 1 address | none yet |
| `landing.request.email_error_required` | Inline error | Submit with an empty email | After submit | Says an email is needed and what to do. No blame. | B, at most 8 words | none yet |
| `landing.request.email_error_format` | Inline error | Value fails AC 11.5 after trimming | Blur or submit | Shows the expected shape. PRD AC 11.7 gives "Enter an email like name@example.com". | B, at most 8 words | none yet |
| `landing.request.email_error_too_long` | Inline error | Over 254 characters after trimming | Blur or submit | Says it's too long and asks for a shorter address. No number needed. | B, at most 8 words | none yet |
| `landing.request.note_label` | Note label | Form | Always | Says the field is optional. PRD AC 11.28 fixes "Note (optional)". | L (2 words) | none yet |
| `landing.request.note_hint` | Helper under the note | Note under 400 characters | Count below 400 | Answers "what should I write?": who they are or how they heard of Eve. Must not repeat "optional". | B, at most 10 words | none yet |
| `landing.request.note_counter` | Remaining count | 400 to 500 characters | Count 400 to 500 | `{count}` characters left, with plural forms (one, other). A complete translatable message with a structured variable, not concatenation. Hidden from the live region; `aria-describedby` reads it on focus. | 3 words | none yet |
| `landing.request.note_counter_over` | Over count | Over 500 characters | Count above 500 | `{count}` characters over the limit, with plural forms. | 4 words | none yet |
| `landing.request.note_error_too_long` | Inline error | Submit with a note over 500 | After submit | Asks for a shorter note. PRD AC 11.7 gives "Keep the note under 500 characters". | B, at most 8 words | none yet |
| `landing.request.honeypot_label` | Hidden field label | Never seen by people | Always in DOM, `aria-hidden` | Tells any human who somehow reaches it to leave it empty. Must not contain email, name, company, website, url or phone, so browser autofill ignores it. | 5 words | none yet |
| `landing.request.privacy_notice` | Notice above the actions | Form | Always | Retention (90 days) and purpose (only to reply). PRD AC 11.21 fixes the sentence. | B, at most 20 words | none yet |
| `landing.request.privacy_link` | Inline link at the end of the notice | Form | Always | Links to `/privacy`. PRD AC 11.21 gives "Privacy". | L (1 word) | none yet |
| `landing.request.privacy_link_new_tab` | sr-only suffix inside the link | Form | Always | Warns that the link opens a new tab, so the visitor knows their typed values stay put. | A, at most 5 words | none yet |
| `landing.request.cancel` | Ghost button | Form | Idle, errors, submitting | Leave without sending. PRD AC 11.1 fixes "Cancel". | L (1 word) | none yet |
| `landing.request.submit` | Filled button | Form | Idle, errors | Verb plus object for sending. PRD AC 11.1 fixes "Send request". | L (2 words) | none yet |
| `landing.request.submit_pending` | Filled button, progressive label | In flight | Submitting | The real operation, in progress, same verb as `submit`. | L (2 words) | none yet |
| `landing.request.success_heading` | Success heading | 2xx (real or fake) | Success | Confirms the outcome only. PRD AC 11.3 gives the sentence "Request sent. The person who runs Eve will see it." The first sentence is the heading, the second the body. | H, at most 4 words | none yet |
| `landing.request.success_body` | Success body | 2xx | Success | Who will see it. No reply promise, no time, no list, no position, no count (AC 11.3). Calm, no exclamation mark. | B, at most 12 words | none yet |
| `landing.request.success_close` | Outline button | Success | Success | Ends the task. The same word as `close_label`. | L (1 word) | none yet |
| `landing.request.error_network` | Destructive alert panel | No response, timeout, 5xx | After send | What failed, plus a reassurance that what they typed is still there. PRD AC 11.4 gives "Couldn't send your request. Try again." The retry button carries "Try again", so the panel text must not end with the same words twice on screen. | B, at most 12 words | none yet |
| `landing.request.retry` | Outline `sm` button inside the panel | Network error, chunk load error | After failure | Resend. Brief requires "Try again". | L (2 words) | none yet |
| `landing.request.error_rate_ip` | Warning alert panel | 429 per IP | After send | Too many requests from this network; try later. No retry button, no time unless the server sends one. PRD AC 11.8 fixes "Too many requests from this network. Try again later." | B, at most 12 words | none yet |
| `landing.request.error_rate_global` | Warning alert panel | 429 global cap | After send | Eve is not taking more requests today; try tomorrow. PRD AC 11.9 fixes "Eve can't take more requests today. Try again tomorrow." | B, at most 12 words | none yet |
| `landing.request.error_rejected` | Destructive alert panel | Other 4xx | After send | The request couldn't be sent from this page, so retrying won't help. Points to reloading the page as the one useful step. No internal code. | B, at most 14 words | none yet |
| `landing.request.error_load` | Destructive alert panel | Lazy chunk failed to load | On open | The form couldn't load; retry. Says nothing technical. | B, at most 10 words | none yet |

Slot count: 2 new section 6 slots and 29 new dialog slots.

### Interaction patterns

**Loading.** The page has no loading state; it is static HTML from first paint (prerendered per `architecture.md`). The dialog body shows a skeleton only while its lazy chunk loads (S2 inventory), so the dialog never shows a spinner on open. In-flight submit shows `ButtonSpinner` plus `landing.request.submit_pending`. The button keeps its width: both labels sit in one grid cell, with the inactive one `visibility: hidden`, so the label swap doesn't resize it. Fields turn `readonly` (not `disabled`) while submitting, so their values stay readable at full contrast and the focused field keeps focus.

**Empty.** No list on the page can be empty. The only empty states are the two dialog fields, which show their label and the email placeholder.

**Destructive confirmations.** None. Closing with typed values discards them without asking (AC 11.27); the note is at most 500 characters, and a confirmation would add a step to the commonest exit.

**Real-time updates.** None. The success state is the server's answer; nothing polls.

#### Motion, r2 dialog

Purpose (emil-design-eng): a modal is occasional, so it gets standard animation, kept short so it doesn't delay typing. It enters from the centre because it isn't anchored to its trigger (a modal is the exception to origin-aware scaling).

| Element | Event | Properties | Duration | Easing | Notes |
|---|---|---|---|---|---|
| Panel | Enter | opacity 0 → 1; `scale(0.97)` → `scale(1)` | 200ms | `--ease-standard` (AC 3.9 ease-out) | `transform-origin: center`. Never from scale 0. |
| Panel | Exit | opacity 1 → 0; `scale(1)` → `scale(0.98)` | 150ms | `--ease-standard` | Exits faster than it enters; the smaller travel keeps the exit quieter than the entrance. |
| Backdrop (`--scrim`) | Enter / exit | opacity 0 ↔ 1 | 200ms / 150ms | `--ease-standard` | Same timing as the panel. No `backdrop-filter`: blur on a full-viewport layer is expensive and the scrim is enough. |
| Form ↔ success | Swap | opacity crossfade, both in one grid cell | 150ms | `--ease-standard` | No height change: the cell holds the taller child. No transform. |
| Inline field error | Appear / clear | none, instant | 0 | n/a | Validation feedback must be immediate; a fade would make the error lag the blur. |
| Alert panel | Appear | none, instant | 0 | n/a | Appears after a server round trip; adding a delay would only lengthen it. |
| Note counter | Appear at 400 | none, instant | 0 | n/a | |
| Submit button | Press | existing `motion-safe:active:scale-[0.97]` | 75 / 150ms | existing | Unchanged primitive. |
| Spinner | In flight | existing `animate-spin` | n/a | linear | Static under reduced motion (existing `motion-reduce:animate-none`). |

Mechanics: the shared primitive animates with `tw-animate-css` keyframes (`data-open:animate-in … zoom-in-[0.97]`), which restart instead of reversing when interrupted. AC 11.29 requires opening mid-exit, or closing mid-entry, to reverse from the current state. The landing dialog overrides this with CSS **transitions** on Base UI's `[data-starting-style]` and `[data-ending-style]` attributes, since transitions retarget from their current value:

```css
.request-dialog { transition: opacity 200ms var(--ease-standard), transform 200ms var(--ease-standard); transform-origin: center; }
.request-dialog[data-starting-style] { opacity: 0; transform: translate(-50%, -50%) scale(0.97); }
.request-dialog[data-ending-style] { opacity: 0; transform: translate(-50%, -50%) scale(0.98); transition-duration: 150ms; }
```

The translate is part of the primitive's centring and must stay inside the same `transform` value (or switch the panel to grid-centred positioning; frontend's choice). The class list drops the `animate-in` / `animate-out` utilities on this one instance only. `shared/ui/dialog.tsx` is not edited.

Reduced motion (AC 11.30, and the brief): the panel and backdrop appear and disappear at once (`transition: none`), and the success swap is instant. The spinner holds still. Opening the dialog never restarts or replays the hero frame; the page behind is `inert`, which fires no pause reason because `blur`, `hidden` and `offscreen` don't change. If a hover pause was active, the scrim ends it with `pointerleave`, which is correct.

#### Motion, carried from r1 unchanged

These r1 decisions stand exactly as written in `design-spec.md`; r2 restates the binding numbers and points to the full text.

- **Hero frame** (r1 4.1 to 4.7): six scenes, 3,260 ms total, `transform` and `opacity` only, `fill: "backwards"`, plays once when at least half visible (or half the viewport tall), rests on its end state. Replay fades the body over 150ms, cancels every animation and rebuilds. Pause reasons are a set (`hover` on fine pointers only, `blur`, `hidden`, `offscreen`); "Paused" shows only for hover. Reduced motion turned on mid-run calls `finish()`. Markup, armed state, the `html.motion-ok` gate and the screen-reader summary are as in r1 4.2 and 4.7.

| # | Scene | `data-a` | Start (ms) | Duration | Easing | From → to | Stagger |
|---|---|---|---|---|---|---|---|
| 1 | Posting found | `posting` | 0 | 360 | emphasized | opacity 0 → 1; y 12px → 0 | |
| 2 | Eligibility | `elig-label` | 360 | 200 | standard | opacity | |
| 2 | | `rule` ×5 (×3 below 768) | 420 | 240 | emphasized | opacity; y 6px → 0 | 70 |
| 2 | | `rule-badge` ×5 | 480 | 200 | emphasized | opacity; scale 0.92 → 1, origin left | 70 |
| 3 | Strong Match | `match-badge` | 1060 | 260 | emphasized | opacity; scale 0.94 → 1, origin left | |
| 3 | | `match-line` | 1120 | 240 | standard | opacity; y 4px → 0 | |
| 4 | Fact to line | `fact` | 1460 | 300 | emphasized | opacity; y 8px → 0 | |
| 4 | | `arrow` | 1640 | 200 | standard | opacity; y -4px → 0 | |
| 4 | | `line-label` | 1700 | 200 | standard | opacity | |
| 4 | | `chunk` ×4 | 1760 | 260 | emphasized | opacity; y 6px → 0 | 60 |
| 4 | | `status-row` | 2140 | 200 | standard | opacity | |
| 5 | Confirmed | `status-prev` | 2440 | 160 | standard | opacity 1 → 0; y 0 → -6px | |
| 5 | | `status-next` | 2520 | 280 | emphasized | opacity; y 6px scale 0.96 → none, origin left | |
| 5 | | `evidence` | 2620 | 240 | standard | opacity; y 4px → 0 | |
| 6 | Email arrives | `mail` | 2880 | 380 | emphasized | opacity; y 16px scale 0.97 → none, origin bottom | |

- **Scroll reveals** (r1 5): sections 3 to 6 reveal once through CSS transitions toggled by one IntersectionObserver (`threshold: 0.15`, `rootMargin: 0px 0px -8% 0px`), start state only under `html.motion-ok`, never on the hero, header, footer or rules. Section 3: 12px, 280ms, 50ms stagger. Section 4: 10px, 260ms, 60ms. Section 5: 8px, 260ms, 60ms. Section 6: 8px, 240ms, 60ms. In-page jumps mark the target and everything above it revealed before scrolling.
- **Micro-interactions** (r1 6): unchanged. Hover styles sit behind `(hover: hover) and (pointer: fine)`. The hero arrow nudges 2px. Focus rings never animate. The r1 row for the operator email link is retired; the Request access button uses the outline-button row.
- **Reduced motion, transparency, contrast, forced colours** (r1 7.1 to 7.4): unchanged. Additions for r2: under `prefers-contrast: more` the dialog's header divider and field borders use the raised `--border` / `--input`. Under `forced-colors: active` the panel ring is a real `border: 1px solid CanvasText` (box-shadow rings vanish), and the alert panel keeps its border.
- **Implementation tools and performance** (r1 8.1 to 8.3): WAAPI plus CSS, no animation library, `will-change` only while the frame plays, no `backdrop-filter` beyond the header. The dialog adds no motion code: it uses CSS transitions only.
- **Motion tokens** (r1 8.4), unchanged: `--ease-standard: cubic-bezier(0.25, 1, 0.5, 1)`, `--ease-emphasized: cubic-bezier(0.23, 1, 0.32, 1)`, `--duration-press-in: 75ms`, `--duration-fast: 150ms`, `--duration-base: 220ms`, `--duration-reveal: 280ms`, `--distance-reveal: 12px`, `--stagger-reveal: 60ms`, `--stagger-hero: 70ms`. r2 adds `--duration-dialog-in: 200ms` and `--duration-dialog-out: 150ms`, mirrored in `tokens.ts`, and the token test covers them.

### Style decisions

**Per DESIGN.md.** The r1 page anatomy stands: the shared frame (container 1120, text column 760, hairline ledger rules on sections 3 to 6, 10px controls, 12px panels, no elevation on content) and the type scale in r1 2.6. The dialog uses DESIGN overlay rules: Bricolage title, `--popover` ground, one ring, `shadow-overlay`, `--scrim` backdrop, 16px radius (the primitive's `rounded-2xl`).

### Claims table (AC 2.1)

Carried from r1 3.3; every row stands. Changes in r2:

| Claim | Exact copy | Source | Shipped? |
|---|---|---|---|
| K-INVITE | "invite-only ... invites people by their Google account email"; "Sign in with the Google account it was sent to"; `landing.access.request_note` and `landing.request.intro` (wording from the deck) | EPIC-0002 PRD r2 (invites, Google sign-in) | **No.** Today sign-in accepts one bound Google account. Blocks production release under AC 2.2 until EPIC-0002 slice C ships. Build can proceed. |
| K-REQUEST (new) | `landing.request.success_heading`, `landing.request.success_body`: the request reaches the person who runs Eve | PRD r2 AC 11.3, 11.15, 11.18 (stored, outbox, emailed to `NOTIFY_TO`) | **No.** Needs the new endpoint and outbox kind (architecture r1 backend slice). When the mailer is unconfigured the request is stored and waits (AC 11.16), so "will see it" stays true. The copy must not claim the email was sent. |
| K-RETAIN (new) | `landing.request.privacy_notice`: 90 days, used only to reply | PRD r2 AC 11.20, 11.21 | **No.** Needs the daily deletion job and the Privacy page paragraph. Release blocker under AC 2.2 like K-INVITE. |

All other rows (K-DISC, K-PASTE, K-ELIG, K-UNVER, K-MATCH, K-DOCS, K-SUBMIT, K-CAP, K-CONFIRM, K-EMAIL, K-ASK, K-BLOCKED, K-NEVER, K-GATE, K-PAUSE, K-COST, K-OUTCOME, K-AI, K-NOSIGNUP) are unchanged from r1 3.3, including their sources and shipped status. Every approved string keeps its claim IDs from r1 3.1; the key is now the deck key instead of the C-LAND ID.

Words that never appear, unchanged from r1 3.1, plus r2: "waitlist", "queue", "position", "spot", "we'll be in touch", "within N days", "shortly", "soon", and any reply-time promise in the dialog (AC 11.3).

### Worst-case data

Values come from the break-ui catalogue. The landing page renders only approved static copy plus the fictional frame, so its worst cases are environmental: 320px, 400% zoom, text spacing overrides, and longer translations later. The dialog is the only surface with visitor data.

| Component | Long text | Empty | Huge count | Missing field | Behaviour |
|---|---|---|---|---|---|
| Email field | 254-character address with no break point (`aaaa…@bbbb…example.com`), and 255+ | Untouched: no error until submit. Whitespace only: trims to empty, so it's treated as empty. | n/a | Required | The input scrolls its own text horizontally (native); the panel never widens. 255+ after trimming shows `email_error_too_long`. No `maxlength`, because a hard cut would silently truncate a pasted address into a different, valid-looking one. The value is never echoed back in an error, a success message or the live region (AC 11.7). |
| Email, pasted whitespace | `"  name@example.com\n"`, NBSP (U+00A0), zero-width space (U+200B), BOM (U+FEFF), trailing comma from a copied list | | | | On blur and before submit, trim leading and trailing Unicode whitespace plus U+200B to U+200D and U+FEFF, then write the trimmed value back into the field so the visitor sees what will be sent. Inner whitespace, commas, semicolons, quotes and `<` `>` are not stripped; they fail AC 11.5 and show `email_error_format`. Silently "fixing" them could send a request to the wrong address. |
| Email, autofill | Browser fills email; Chrome's yellow autofill ground | | | | `autocomplete="email"`. Autofill fires `input`, so validation runs. Autofill styling keeps the 3:1 border and readable text in both themes (`:autofill` keeps `--foreground`). |
| Note | 500 characters exactly; 501; a 2,000-character paste; one 500-character word with no spaces; 40 line breaks | Empty is valid; whitespace only trims to empty and sends no note | Counter from 400: "100 left" down to "0 left", then "N over" | Optional | No `maxlength`, because a paste over 500 would be cut silently. The field accepts it, the counter shows the overage in `--destructive-text`, and submit shows `note_error_too_long` with focus on the note. The textarea grows to 240px, then scrolls. `overflow-wrap: anywhere` breaks a spaceless string. The count uses code points of the trimmed value, with `\n` counted as 1, the same unit as the server (raised with the Architect). Emoji and CJK count as the server counts them. `dir="auto"` so RTL text aligns correctly. |
| Note, line breaks | 40 consecutive `\n` | | | | Kept as typed (the server keeps line breaks). Trimming removes leading and trailing blank lines only. |
| Honeypot | Filled by a bot | Normal | n/a | Expected empty | No visible effect: the success state shows exactly as normal (F6). |
| Dialog title | Longer translation, 200% zoom | n/a | n/a | n/a | Wraps to 2 lines, then truncates with an ellipsis and a `title` attribute; the close control never shrinks (`flex-shrink: 0`). |
| Alert panel | Longest error slot at 320px and 200% zoom | n/a | n/a | n/a | Text wraps. The Try again button drops under the text below 360px (`flex-wrap`), and stays visible. |
| Privacy notice | 20 words at 320px | n/a | n/a | n/a | Wraps to 3 to 4 lines; the link never splits from its last word (`white-space: nowrap` on the link only). |
| Dialog at 320 × 568 with the keyboard open | All content | | | | Top-anchored panel, `max-height: calc(100dvh - 32px)`, body scrolls with the header fixed. The focused field scrolls into view (native, with `scroll-margin-block: 24px`). |
| Dialog at 400% zoom on 1280 | All content | | | | Equals a 320px layout: same as above. No horizontal scroll (1.4.10). |
| Section 6 request row | Longer `request_note` translation | n/a | n/a | n/a | `flex-wrap` puts the button on its own line; it never shrinks below its label. |
| Hero frame | Text spacing override (1.4.12) | n/a | n/a | n/a | Grows; no fixed heights (r1 2.5). Subject truncates to 1 line, preheader clamps to 2 (r1 4.1). |

### Accessibility requirements

Carried from r1 9 unchanged: landmarks, heading levels, skip link, the contrast table for the page and frame tokens, target sizes, frame `aria-hidden` plus `inert`, and the sr-only frame summary. r2 changes:

**Landmarks.** `section#access` now holds the paragraphs `invite`, `no_signup`, the request row (`request_note` and `request_button`), `signed_invite`, the data line and the closing button. The dialog portals to `body` outside `main`, with `role="dialog" aria-modal="true" aria-labelledby={title id} aria-describedby={intro id}` (AC 11.26). In the success state `aria-describedby` points at `success_body`.

**Keyboard order on the page** (r1 order with r2 change): skip link, wordmark, header jump link, header Sign in, hero Sign in, hero jump link, Replay, **Request access**, Privacy page link, closing Sign in, footer wordmark, footer Privacy.

**Keyboard order in the dialog**: email, note, (Try again, when shown), Privacy link, Send request, Cancel, close control. The close control is last in DOM order even though it sits top right, so a keyboard visitor reaches the fields first. Escape closes from any element. The honeypot is out of the order (`tabindex="-1"`, and its wrapper is `aria-hidden`).

**Focus management.**
- Open: focus moves to the email field (`initialFocus`), not the title or close button (AC 11.26).
- Opening with the chunk still loading: focus goes to the panel (`tabindex="-1"`) and then to the email field once it mounts, only if focus is still on the panel.
- Failed client validation: focus moves to the first invalid field (AC 11.28).
- 400 from the server: the same as above.
- Network, rate-limit or rejected error: focus stays on Send request (the visitor pressed it, and the panel is announced). Try again keeps focus on itself while it resends, then lands back on Send request when the pending state ends.
- Success: focus moves to `success_close` after the crossfade starts (in the same frame; it doesn't wait 150ms).
- Close by any means: focus returns to `landing.access.request_button` (`finalFocus`, AC 11.27). If the visitor scrolled while the dialog was open (impossible while inert, but possible after a zoom change), focus still returns there with `preventScroll: false`.
- Tab and Shift+Tab stay inside (the primitive's focus trap). The page behind is `inert`, and body scroll is locked without a layout shift (scrollbar gutter kept: `scrollbar-gutter: stable` on `html` already prevents the jump).

**Announcements.** One visually hidden `role="status" aria-live="polite"` region inside the dialog carries every server and network outcome: success heading plus body, network error, both rate-limit messages, rejected, and load error. The `Alert` primitive hardcodes `role="alert"`. On these panels pass `role={undefined}` so the panel is not a second live region. Its text is mirrored into the status region instead, which avoids a double announcement. Field errors are not announced live: they are linked by `aria-describedby` and reached by focus. The note counter is in the note's `aria-describedby` and is never live, which would announce on every keystroke.

**Labels.** Visible labels from `email_label` and `note_label` (AC 11.28). Placeholder only on email, as an example. `aria-describedby` on email lists the error when shown. On the note it lists the hint or counter, then the error. Close button name from `close_label`. The Privacy link includes `privacy_link_new_tab` as sr-only text.

**Contrast and targets.** Field borders use `--input` (3:1 against `--popover` is required for the boundary). Error text uses `--destructive-text`. The warning icon uses `--warning-text`. QA measures each against `--popover` in both themes and fails anything under 4.5:1 for text or 3:1 for borders and icons. The close control is at least 32px on fine pointers and 40px on coarse. Inputs are 40px on fine pointers, 44 on coarse. Every button meets 24px on fine pointers and 40 to 44 on coarse.

**Zoom and reflow.** The dialog works at 320px and 400% zoom by scrolling inside itself (AC 11.28, 6.7). Text spacing overrides grow the panel up to `max-height`, and the body then scrolls.

### Responsive behavior

| Breakpoint | Page | Dialog |
|---|---|---|
| < 400px | r1 360 layout. Request access sits under `request_note`, at content width. | Panel `calc(100vw - 32px)`, top-anchored at `max(16px, env(safe-area-inset-top))` so the keyboard can't cover the fields; actions stacked full width, Send on top. Inputs 16px text (no iOS zoom). |
| 400 to 639px | r1 360 layout. | Panel top-anchored, actions in one row, right-aligned. |
| 640 to 767px (`sm`) | r1 360 layout. | Panel 440px, vertically centred. |
| 768 to 1023px (`md`) | r1 768 layout. The request row is one line: note, 16px, button (wraps if needed). | As `sm`. |
| ≥ 1024px (`lg`) | r1 1280 layout (2.3). | As `sm`. Inputs 32px tall on fine pointers. |
| Landscape phone, viewport under 480px tall | | Panel top-anchored with an 8px inset, header stays put, body scrolls. |

Scale origin stays the panel's centre at every breakpoint, including when the panel is top-anchored.

### Review

The r1 review table (r1 section 10) stands. Additions for the dialog:

| Before | After | Why |
|---|---|---|
| Dialog scaling from `scale(0)` or from the trigger's position | `scale(0.97)` plus opacity, origin centre | Nothing appears from nothing. A modal isn't anchored, so it stays centred. |
| `tw-animate-css` keyframes on the dialog | CSS transitions on `data-starting-style` / `data-ending-style` | Keyframes restart on interruption; transitions reverse from where they are (AC 11.29). |
| Exit as long as the entrance | 150ms exit vs 200ms entrance, smaller travel | The visitor already decided to leave; don't make them watch. |
| Toast for "Request sent" | Success replaces the form in the same dialog | The toast would sit outside the inert boundary and vanish; the visitor is looking at the dialog. |
| Big green check circle, confetti, "Thanks!" | 20px `CircleCheck`, short heading, one line, Close | Calm. It's a note to a stranger, not a purchase. |
| Disabling the fields while sending | `readonly` fields, disabled button only | Disabled fields drop to low contrast and lose focus; the visitor can't reread what they sent. |
| `maxlength="500"` on the note | No `maxlength`, live count from 400, error on submit | `maxlength` silently cuts pastes. |
| `display: none` honeypot named `website` | Off-screen, `aria-hidden`, `tabindex="-1"`, a name autofill ignores | `display: none` is skipped by some bots; `website` is filled by autofill. |
| "Try again" on a 429 | No retry button; wait message | Retrying now fails again. |
| Showing "Email sent to the team" | "The person who runs Eve will see it" (deck wording) | When the mailer is unconfigured nothing was sent yet (AC 11.16); the copy must stay true in every fake-success path. |
| Echoing the email in success ("We got name@…") | No echo | Echo would differ from the honeypot path and could leak a typo-free value into screenshots. Fake success must look identical. |
| Filled Request access button | Outline | AC 1.3: the closing Sign in is the one filled button in section 6. |

### Open design questions

None block the spec. Each has a default.

1. **Scale start value.** PRD r2 AC 11.29 says enter from `scale(0.96)`. The orchestrator brief says `0.97`, which matches the existing primitive (`zoom-in-[0.97]`). The default is 0.97. Both are above AC 3.10's floor and the difference is imperceptible. Product Manager: align AC 11.29 in the next PRD touch.
2. **Duplicate "Try again".** AC 11.4 fixes the panel text "Couldn't send your request. Try again." next to a "Try again" button. The slot asks the Copywriter for panel text that doesn't repeat the button label. If the PRD wording is binding, ship it as written. The repetition is harmless, but clarify flags it.
3. **No fallback contact on `error_rejected`.** With `mailto:` gone (AC 1.4, 11.22), a visitor whose request is rejected for a non-retryable reason has no other way to reach the Operator. The default is to tell them to reload and try again, since 403 or 413 from a real browser means a stale page or an extension. Accept it: the alternative would publish the Operator's address.
4. **Retry-After display.** A 429 carries `Retry-After`. The default doesn't show a time ("try later" or "tomorrow"), because a precise countdown invites hammering at the reset second and adds a variable to translate.
5. **r1 open questions 1 to 5** (header jump link, header button weight, frame numbers, public header ownership, `/about` with a session) were answered by the routing and page-structure Gherkin and the approved deck (`landing.header.access_link`, `landing.*.cta_dashboard`). They are closed here.

### Proposed additions to DESIGN.md

r1 P1 to P4 stand (marketing motion, marketing type and rhythm, public header, example data label), all still awaiting Candidate approval. New:

**P5. Warning alert panel (proposed, needs Candidate approval).** Add under Composition rules: "A wait-and-retry-later condition (rate limit, quota) uses the default alert panel with the icon in `--warning-text` and text in the foreground. The destructive panel is for failures." If approved, `shared/ui/alert.tsx` gains a `warning` variant; until then it stays landing-local.

### Dependent revisions (not blockers for this spec)

- Copywriter: fill the 31 new slots, delete the three retired keys, and keep every approved string unchanged.
- Gherkin writer: revise `access-contact.feature`, which still asserts "no text input, form or submit control", and `page-structure.feature:115` ("contact email as actions"), so both cite the new slot IDs and cover the feedback matrix rows.
- Architect (board message `board_807945c9`): 429 bodies must tell the per-IP limit from the global cap; 400 bodies must carry per-field codes; fake success must be byte-identical to real success; confirm the minimum-fill-time mechanism; the honeypot name must avoid autofill heuristics; the note must be counted in code points after trimming.

### TL;DR for downstream agents

- One public page, S1 (`/`, `/about`), plus one modal, S2 (Request access). Every r1 decision stands: the approved headline, the 3,260 ms hero timeline and its motion tokens, reduced motion, the ledger layout and the claims table (two new rows, K-REQUEST and K-RETAIN, are release-gated like K-INVITE).
- Section 6 swaps the `mailto:` line for `landing.access.request_note` plus an **outline** `landing.access.request_button`, placed before `signed_invite`. The closing Sign in stays the only filled button in view. Hover or focus on the trigger prefetches the dialog chunk.
- S2: a 440px panel. The header holds a title and close control on one line, with a divider below. The body holds the intro, email, optional note (counter from 400 characters, no `maxlength`), the privacy notice, then Cancel and Send request. The honeypot is off-screen, `aria-hidden` and `tabindex="-1"`. Success replaces the form in place at the same height and moves focus to Close. Fake success looks identical. Errors are inline per field. Network failures show an alert panel with Try again. Rate limits show a warning panel with no retry.
- Motion: 200ms enter and 150ms exit with `--ease-standard`, from `scale(0.97)`, centre origin, using CSS transitions so interruptions reverse; a 150ms crossfade to success; instant under reduced motion. Focus goes to the email field on open and back to Request access on close. One polite live region carries every server outcome.
- New copy slots: 2 in section 6 and 29 under `landing.request.*`. All are intent and budget only; the Copywriter fills them. Three keys are retired. Open (non-blocking): AC 11.29 says 0.96 where the brief says 0.97 (default 0.97), and the duplicated "Try again" wording.


## Orchestrator ruling (2026-10-21 13:01)
- `landing.request.privacy_notice` budget raised to 30 words plus the link. The four facts (what is stored, 90 days, used only to reply, IP hashed for 24 hours) must all appear in the dialog; honest disclosure outranks the text budget. Resolves the Copywriter's BLOCKER[designer].
- The dialog enter scale is 0.97 (this spec), which overrides PRD AC 11.29's 0.96.
