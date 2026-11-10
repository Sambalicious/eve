# EPIC-0013 — design decisions

Owner decisions of 2026-11-10, recorded at the moment they were taken. Each one names what was
rejected, because that is what a later reader needs.

## D1 — Manual-apply postings are preparable, and stay manual
An `unsupported_application_system` skip (242 rows: Coinbase 121, Remote OK 45, Himalayas 40,
Bitwarden 25, We Work Remotely 5) is overridable, as a *manual application*. The posting keeps
`apply_mode = 'manual'`, so the submission layer still refuses to queue or send it.
**Why:** those rows were the loudest "qualified but Not a match" complaint, and 146 of them were in the
owner's target role families. Nothing about the Match is overridden — Eve simply cannot submit there.
**Rejected:** filing them as "Not a match" forever (the pre-2026-11-10 behaviour, decisions D1/D7);
a separate create endpoint (the consent record already exists and is auditable).

## D2 — Label and placement
The badge word and the tab are **Manual apply**, sitting between Good matches and Not a match.
**Rejected:** "Apply yourself" (reads as advice, not status); "Manual applications" (noun, clashes with
the Applications page); burying the rows inside Not a match.

## D3 — One retry, automatic, transient failures only
A check that failed for `not_configured`, `provider_error`, `invalid_output` or `timed_out` is retried
once after ten minutes. `no_career_profile`, `not_approved` and `posting_unavailable` are never retried
automatically; Check again still covers them. Hidden postings are not retried: the owner chose to leave
hidden rows alone, and retrying them would spend tokens on jobs excluded by the Candidate's own criteria.
**Why:** 839 rows were left at "Couldn't check" by the 21–28 Oct provider outage. They turned out to be
*hidden* (off-target family, undated, older than 60 days), so the retry helps future visible failures
rather than those rows — stated plainly here because the first estimate was wrong.
**Rejected:** retrying every failure (loops on a missing profile); retrying hidden rows (wasted spend).

## D4 — App toasts sit top right from 768px
The app toaster is `top-right` under the sticky header; below 768px the EPIC-F2 rule (opposite half of
the content area, centred) is unchanged. Swipe-to-dismiss runs up. The toaster's resting anchor stays
`bottom-right` so a phone's first top toast still centres.
**Supersedes:** `EPIC-0003-eve-landing-page/design-spec.r3.md` F10 and its toaster table row, and
`EPIC-F2-mobile-toast/design-spec.md` "Desktop placement is unchanged", which both say bottom right.

## D5 — Years requirements are computed, not inferred
A plain "N+ years … experience" prerequisite is judged from the profile's periods (distinct calendar
months of experience sections). Anything with a domain, level or extra clause stays fail-closed on facts.
The fact label now carries the role period, so the model can judge dated requirements.
**Why:** the model never saw dates, so such a prerequisite could only come back uncovered. The owner's
profile holds 87 months (7.25 years).
**Honesty note:** on stored data this changed 4 reasons and flipped 0 verdicts; the earlier "14 flip"
estimate ignored other unmet prerequisites in those rows.

## D6 — The pipeline has four stages and one Closed column
Saved → Applied → Interviewing → Closed (Offer and Rejected together, each card naming its stage).
One-click "Mark applied" with Undo; documents are not required; removal is free.
**Rejected:** five columns with separate Offer and Rejected (archival, not working leads); requiring
documents before "applied" (manual leads often go out without Eve's files).

## D7 — Where the new features live
Manual apply is a tab on Jobs, the pipeline is its own page (`/pipeline`) with a sidebar entry, and the
reason line stays visible under a status badge. No tooltip on the badge: tried, rejected by the owner
(the visible line is enough). The tooltip branch is kept but unmerged and closed.
