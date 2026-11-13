# 0016. The browser extension fills a form in the Candidate's own browser, and never submits it

Date: 2026-11-13
Status: Accepted for a side-loaded first version.

## Context

Automatic submission runs the employer's form in a clean Chromium inside Docker (ADR 0008). That browser has none of the Candidate's sessions, cannot pass a CAPTCHA, and has to identify the submit control from the page alone. When it cannot, the Application blocks with `automation_incomplete` and the Candidate applies by hand. The ClickHouse sample of 13 Nov 2026 is exactly that: `blocked_detail` "couldn't find exactly one submit button", no click, and the failure held no more information than that sentence.

The Candidate's own browser has the missing pieces: the employer session, the human who can solve a CAPTCHA, and a person who can see which button submits. Autofill extensions in this market work for the same reason. Eve already owns the part those extensions lack: the approved answers, the salary and work-context rules, and the prepared documents.

## Decision

- A Chrome/Edge MV3 extension, side-loaded, lives in `apps/extension`. It is a **fill assistant**: it reads the employer form in the Candidate's tab, asks Eve for the values, fills them, and highlights the fields Eve cannot answer. The Candidate clicks Submit. The extension never clicks Submit.
- It does not solve CAPTCHAs, sign in, create accounts, or read LinkedIn. It acts only on the tab the Candidate invokes it on, after a click.
- **Authentication is the Eve session, not an extension token.** The extension keeps no credential. On fill it finds an open Eve tab (or opens one), and a content script there calls `GET /v1/session` for the CSRF token and `POST /v1/extension/fill` with the session cookie. Signing out of Eve disconnects the extension. There is nothing to rotate or leak from `chrome.storage`.
- **One new endpoint**, `POST /v1/extension/fill`, behind the normal session and CSRF guards. Body: `{ url, fields: [{ ref, label, kind, required, options? }] }`. Response: `{ application: { id, company, roleTitle } | null, values: [{ ref, value, kind }], unanswered: [{ ref, label }] }`, where `kind` is the control kind the extension read, repeated back so the filler does not guess it. It calls the same `loadAnswerSources` and `planAnswers` the automatic path calls, writes nothing, and records no attempt, so it carries no `@ConvertedFeature` gate: a draft Candidate can fill a form. Field labels are treated as untrusted text and capped.
- **Matching** is exact `application.application_url` first, then host plus path. No match returns `application: null` and the extension says this page is not an Eve Application; it does not guess.
- **Values are the same values automation would set.** If the answer plan blocks (a required question with no Approved Answer), the fill still returns what it can and lists the rest under `unanswered`, so the Candidate can answer in Eve or on the page.
- **Outcome recording reuses `POST /v1/applications/:id/manual-complete`** after the Candidate confirms on the confirmation page. No new write path and no new submission state.
- **Permissions are narrow**: `activeTab`, `scripting`, `storage`, and an optional host permission the Candidate grants once for their own Eve origin. No `<all_urls>` at install, no content script on every page.
- Documents are not attached in this version. File inputs are the one part of a form that browsers guard hardest, and a wrong move there is worse than a missing file. The fill banner links to the prepared resume and cover letter for the Candidate to attach, and attaching them is the next slice.

## Alternatives rejected

- **A long-lived extension token.** It buys nothing here: the Eve tab already holds a session, and a token would be a second credential to store, rotate and revoke, in an extension that otherwise keeps no secrets.
- **Giving the server-side browser stored employer credentials.** That is the failure it already has, moved to a worse place: passwords for third-party sites saved in Eve.
- **Auto-submit from the extension.** It removes the human check that currently guarantees nothing is sent without approval, and it takes on the same ToS exposure as crawling.
- **Reading LinkedIn from the extension.** Separate product decision; capturing a post the Candidate is already viewing is not the same as reading the site.

## Consequences

- A fill needs an Eve tab in the same browser profile. The extension opens one when there is none, which is visible and slightly slower.
- The automatic path and the extension share the answer rules but not the page reader. The extension reads labels with its own copy of the rules; the server still classifies every label and refuses what it cannot place, so a reader drift shows up as `unanswered`, not as wrong data.
- The extension is unpacked, so updates are manual and there is no store review. A published build is a later decision.
- Every filled page is a page the Candidate invoked the extension on. Nothing runs in the background on a timer.
