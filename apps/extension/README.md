# Eve fill (browser extension)

ADR 0016: Eve's side-loaded Chrome/Edge extension. It reads an employer's
application form **in the Candidate's own tab**, asks Eve for the values from
the Candidate's approved answers, fills them, and outlines the required fields
Eve cannot answer. **The Candidate clicks the employer's Submit.**

This is slice 1. It is unpacked and side-loaded; there is no store listing.

## Build and side-load

```bash
pnpm install
pnpm --filter @eve/extension build   # tsc -> apps/extension/dist
```

1. Open `chrome://extensions` (or `edge://extensions`).
2. Turn on **Developer mode**.
3. **Load unpacked** and pick `apps/extension` — the folder that holds
   `manifest.json`. `manifest.json` points at the compiled `dist/` files, so
   build before loading, and build again after changing `src/`.

## Connect and fill

1. Click the Eve fill toolbar icon, enter your Eve address (for example
   `https://eve.example.com`), press **Connect**, and allow access when Chrome
   asks. Only that origin is granted, as an optional host permission.
2. Open the employer's application form in a normal tab.
3. Click the icon, then **Review values**. Eve reads the form, asks your Eve
   account for the values, and lists every field label with the value it would
   type. Nothing is filled yet.
4. Read the list, then press **Fill these values**. Only the refs you reviewed
   are filled. Ordinary values are shown as they will be typed; values whose
   label looks sensitive (gender, sex, sexual orientation, pronouns, race,
   ethnicity, Hispanic/Latino, religion, disability, veteran, citizenship,
   criminal history, social security, salary, date of birth, sponsorship, visa,
   age) are masked and marked, but still listed.
5. Answer (or remove) anything outlined in red, and click the employer's
   **Submit** yourself.

The employer's page and its third-party scripts can read every value that is
filled. That is why nothing is typed on the first click: the review list is your
control over what the page gets.

Eve fills a form only on the tab you invoke it on. Nothing runs on a timer and
no content script is installed at install time.

## What this slice does and does not do

Filled:

- Scalar form fields: text inputs, textareas, selects, radio groups and
  checkboxes, from the same per-field `answerFor` classification the automatic path uses (Approved
  Answers, salary answers, contact settings and work context).
- A select is set by option text, then by option value; a radio is chosen by its
  label text; a checkbox is set from the planned boolean value (yes/true/on or
  no/false/off). A radio or checkbox that is not already in the wanted state is
  changed with a real click, so a controlled (React) input commits it. Each value
  is read back after a frame and reported as a mismatch if the page refused it.
  Text and select values are set through the native property setter and reported
  with `input` + `change` events.
- The reader looks at the form that has a visible submit control, falling back to
  the whole document when no form does. Required fields left empty get a 2px red
  outline and a count in the popup. A required file input is outlined too, so the
  missing document is visible, but it is never given a file.

Not this slice:

- **No file inputs.** Resume and cover letter are never attached; Eve plans the
  document answer and the fill drops it. Attach them yourself.
- **No Submit and no link.** The extension never clicks Submit, never opens a
  link, and never navigates. It may click a checkbox or radio to set it the way
  you would.
- **No CAPTCHA solving, no sign-in, no account creation, no LinkedIn reading.**
- **No outcome recording.** Nothing is written in Eve: no Application state, no
  attempt, no event, no ledger row. Recording a completed application stays
  `POST /v1/applications/:id/manual-complete`, wired in a later slice.
- **No stored answers.** `chrome.storage.local` holds the Eve origin and nothing
  else. The plan from the review (labels, values and refs) lives in
  `chrome.storage.session`, which is in-memory for the browser session. It is
  replaced or cleared at the next review, removed after a fill or a refusal, and
  lost when the browser quits. It is never written to disk.
- **No extension credential.** The bridge runs in the Candidate's own Eve tab and
  uses that tab's session: `GET /v1/session` for the CSRF token, then
  `POST /v1/extension/fill` with the session cookie. Signing out of Eve
  disconnects the extension.

A fill keeps running if the popup closes; the only trace left on the page is the
red outlines on fields that still need your answer.

Limits: one frame (the top document), at most 200 fields per page, password,
hidden, submit and read-only controls are never read, and an Eve tab must exist
in the same browser profile — the extension opens one (inactive) when there is
none. A control is read only when it is genuinely visible (or a custom
radio/checkbox whose label is visible), so an invisible text field is never read.
Geometry cannot catch every trick (transparent text, for one), which is why the
review step, not the reader, is the final control. Eve matches only an
Application that can still be applied to (`documents_ready` with no submission or
a `blocked` one; a queued Application is excluded so a manual fill cannot race the
worker), and it throttles the fill endpoint to 30 requests a minute per Candidate
in each api process. The Eve address must be `https://`; plain `http://` is
accepted only for `localhost` and `127.0.0.1`.

## Files

| File | Runs in | Job |
| --- | --- | --- |
| `src/background.ts` | service worker | Message router: read the tab, ask Eve, store the plan, fill the approved refs |
| `src/page.ts` | employer tab (injected) | READ the visible controls; FILL and verify; outline unanswered required fields |
| `src/eve-bridge.ts` | Eve tab (injected) | `GET /v1/session`, then `POST /v1/extension/fill` with the session cookie |
| `src/popup.ts`, `src/popup.html` | popup | Connect the Eve origin, review the plan, approve and fill |
| `src/origin.ts` | popup | https-only origin validation (localhost may be http) |
| `src/review.ts` | popup | The review list and its sensitive-value mask |
| `src/types.d.ts` | compile time | The types that cross those contexts |

`src/page.spec.ts`, `background.spec.ts`, `eve-bridge.spec.ts`, `origin.spec.ts` and
`review.spec.ts` cover the reader, filler, message router, bridge and review list
(`pnpm --filter @eve/extension test`).
