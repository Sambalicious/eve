# EPIC-0016 · TC-6 manual run: long download and worker survival

TC-6 could not be automated: it needs a real Chrome action popup, a real employer page and a
download slow enough that the popup is closed while it is still running. Run it by hand and fill
the result table. Nothing here is a product change.

## What it proves

1. The fill run lives in the background, not in the popup: closing the popup does not lose a run,
   and reopening it shows where the run got to.
2. Stop abandons an in-flight document download, keeps the fields already filled, and never submits.
3. A download that takes longer than the popup's phase timeouts does not surface as a timeout error.

## Preconditions

- Chrome 111+ with `apps/extension` loaded unpacked (`chrome://extensions` → Load unpacked →
  `apps/extension`, the folder holding `manifest.json`). Build first: `pnpm --filter @eve/extension build`.
- An Eve tab signed in to the installation the extension points at (local: `http://localhost:5180`).
- At least one application with a prepared resume and cover letter, and a real employer application
  form open in another tab.
- The extension's service worker, for throttling (step 3). Throttling the employer tab does not slow
  the download: the fetch runs in the extension's service worker.

## Steps

| # | Do | Expect |
|---|---|---|
| 1 | `chrome://extensions` → Eve fill → Reload. Open the popup on the employer tab. | The popup shows the connected Eve address and the two-click review. No crash, no blank panel. |
| 2 | Start the fill and approve the fields, so the run reaches document attachment. | Values are typed; the popup shows progress through the phases. |
| 3 | `chrome://extensions` → Eve fill → **service worker** link → Network tab → throttling **Slow 3G**. Then press the download phase again, or reload the extension and repeat steps 1–2 with throttling already on. | The download takes 20s or more. |
| 4 | While the download is still running, close the popup (click elsewhere on the page). Wait 10s, reopen it. | The popup reopens showing the same run, still in progress. No "timed out" error, no reset to idle. |
| 5 | Let it finish. | The PDF attaches to the employer form with the filename `<Name> - <Resume|Cover Letter> - <Company>.pdf`. |
| 6 | Repeat steps 2–3, then press **Stop** while the download is in flight. | The run stops. The download is abandoned (no file lands on the form from that attempt). Fields already filled stay filled. Nothing is submitted. |
| 7 | Reopen the popup after Stop. | It shows the stopped run with what was completed, not an idle or crashed state. |
| 8 | Turn throttling back to "No throttling". | — |

## Result table

Record the Chrome version, the installation and the date.

| Check | Result | Notes |
|---|---|---|
| 1 Popup opens and reviews | | |
| 2 Fill reaches the document phase | | |
| 3 Download takes 20s+ | time: | |
| 4 Popup closed and reopened mid-download keeps the run | | |
| 5 PDF attaches with the human filename | | |
| 6 Stop abandons the download and keeps filled fields | | |
| 7 Stopped state survives a reopen | | |
| No submit click at any point | | |

## If something fails

Capture the popup state, the service worker console (`chrome://extensions` → service worker →
Console) and the employer tab's console. A failure here is a bug report against `apps/extension`,
not a reason to weaken the automated suite: the automated specs cannot reproduce the action-popup
lifecycle this test covers.
