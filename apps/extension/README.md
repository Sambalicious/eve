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
3. Click the icon, then **Fill this form**.
4. Review the values, answer (or remove) anything outlined in red, and click
   the employer's **Submit** yourself.

Eve fills a form only on the tab you invoke it on. Nothing runs on a timer and
no content script is installed at install time.

## What this slice does and does not do

Filled:

- Scalar form fields: text inputs, textareas, selects, radio groups and
  checkboxes, from the same `planAnswers` the automatic path uses (Approved
  Answers, salary answers, contact settings and work context).
- A select is set by option text, then by option value; a radio or checkbox by
  its label text; each value is read back and reported as a mismatch if the page
  refused it. Values are set through the native property setter and reported
  with `input` + `change` events.
- Required fields left empty get a 2px red outline and a count in the popup. A
  required file input is outlined too, so the missing document is visible, but
  it is never given a file.

Not this slice:

- **No file inputs.** Resume and cover letter are never attached; Eve plans the
  document answer and the fill drops it. Attach them yourself.
- **No Submit, no click of any kind.** The extension never clicks, submits or
  navigates.
- **No CAPTCHA solving, no sign-in, no account creation, no LinkedIn reading.**
- **No outcome recording.** Nothing is written in Eve: no Application state, no
  attempt, no event, no ledger row. Recording a completed application stays
  `POST /v1/applications/:id/manual-complete`, wired in a later slice.
- **No stored answers.** `chrome.storage.local` holds the Eve origin and nothing
  else; values live in memory for the length of one fill.
- **No extension credential.** The bridge runs in the Candidate's own Eve tab and
  uses that tab's session: `GET /v1/session` for the CSRF token, then
  `POST /v1/extension/fill` with the session cookie. Signing out of Eve
  disconnects the extension.

Limits: one frame (the top document), at most 200 fields per page, password,
hidden, submit and read-only controls are never read, and an Eve tab must exist
in the same browser profile — the extension opens one (inactive) when there is
none.

> Route note: ADR 0016 writes the session call as `GET /v1/auth/session`. The
> route the API actually serves, and the one the web app uses, is
> `GET /v1/session` (`SESSION_PATH` in `packages/contracts/src/auth.ts`). The
> bridge calls `/v1/session`.

## Files

| File | Runs in | Job |
| --- | --- | --- |
| `src/background.ts` | service worker | Message router: read the tab, ask Eve, inject the fill, return a summary |
| `src/page.ts` | employer tab (injected) | READ the visible controls; FILL and verify; outline unanswered required fields |
| `src/eve-bridge.ts` | Eve tab (injected) | `GET /v1/session`, then `POST /v1/extension/fill` with the session cookie |
| `src/popup.ts`, `src/popup.html` | popup | Connect the Eve origin, request its permission, run a fill, show the result |
| `src/types.d.ts` | compile time | The types that cross those contexts |

`src/page.spec.ts` covers the reader and filler against a jsdom fixture
(`pnpm --filter @eve/extension test`).
