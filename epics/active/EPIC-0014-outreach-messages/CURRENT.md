# EPIC-0014 outreach messages — run notes

## Model policy (resolved 2026-11-10)

`.agents/models.json` maps the `opencode` client to `anthropic/claude-sonnet-5-5` (lead) and
`anthropic/claude-opus-5-5` (advisor). Those models were not reachable at first: the session
offered only `opencode-go`, the Claude Code subscription is at its monthly spend limit, and no
`anthropic` provider was configured.

The owner pointed at the local CLIProxyAPI pool (`127.0.0.1:8317`, Claude OAuth accounts). The
`anthropic` provider is now configured in `~/.config/opencode/opencode.json` against that proxy,
and the mapped models resolve:

- `anthropic/claude-sonnet-5-5` — lead tier
- `anthropic/claude-opus-5-5` — advisor tier
- `anthropic/claude-haiku-5-5` — available, unused

No tier substitution is needed. Roles run on the tier the repo assigns.

## Run log

- PM: the first pass was accidentally run on `deepseek-v4.1-flash` because the subagent inherited
  the session model instead of the mapped tier. Those artifacts were deleted, not built on.
  Re-running on `anthropic/claude-sonnet-5-5`.

## Orchestrator decisions on role-raised gaps (2026-11-10)

Made to keep the branch moving; each is reversible before the contract is written.

| Raised by | Gap | Decision |
|---|---|---|
| designer G1 | show the dropped sentence | Owner: yes. Routed to the PM as prd.r1.md; Architect and Designer revise in round r1 |
| designer G2 | tabs vs three stacked panels | Tabs |
| designer G3 | name guard before Copy | Keep the guard: Copy and Open in email wait for an unsaved name |
| designer G4 | Write with an unsaved name | Write saves a valid name first, then starts the Run. One request if the api can, two if not |
| designer G5 | global pause control | No control inside the section; the shell banner owns it |
| designer G8 | confirmation before Write again | None. The earlier text stays visible while the new run writes |
| designer G9 | third-party field limits | Count only. No warning about LinkedIn's own limits in v1 |
| designer G10 | phone jump link | None in v1 |
| gherkin | standalone "I'm interested in the role" | Interest wording stays inside a cited Statement or an Ask; the truth rule drops it otherwise |
| architect | cost action label | Reuse "document generation"; no new label, so no web-first deploy order |
| architect | effort and tier of the write call | Documents tier, medium effort, as proposed |
| architect | mailto 2,000-character limit | Accept |
| architect | details-deleted Application | 404, consistent with the other outreach routes |
| architect | C-OM-26 and {max} wording | Copywriter |

## Precondition found by the Architect (not fixed here)

`lead` (migration 0038) already disagrees with the RLS catalog tests: it is missing from the
test lists and uses the older policy form. This is the same 7-failure set seen on `origin/main`
(`row-level-security`, `cross-candidate`, `simplify-eve-migration`) and is unrelated to this epic.
It should be fixed in its own change before QA can report a clean run.

## Decisions after architecture.r1 (2026-11-10)

| Raised by | Item | Decision |
|---|---|---|
| architect, decision 8 | may the quoted sentence show an unfilled `{role_phrase}` token? | No. If the stored sentence holds any unfilled `{...}` token, the section shows the cause line alone and no quote. A template with a hole in it is not the sentence that failed, and filling it would be a rewrite. Storing it is still fine; the read reports the sentence and the web withholds it. Reversible if the owner prefers seeing the raw token. |
| architect, decision 9 | name-comparison threshold when checking the quote for the Reader's name | Case-folded, accent-folded whole-name match, same fold used by the claim checks, no fuzzy matching. A match withholds the quote and keeps `last_failure = blocked` |
| architect | C-OM-26 needs a with-quote and a without-quote form | Follow-up to the Copywriter: keep one key with two forms selected by whether a quote is shown, rather than a second slot id |
| architect | designer gap G7 naming | The design spec calls it `latestApprovedVersion`; the contract calls it `approvedProfileVersion`. One name in the contract, the spec is corrected in the frontend spec, not re-issued |
| architect | designer gap G4 | Two requests: `PUT` the Reader name, then `POST` the write with no body |
| architect | designer gap G11 | Subject falls back: role and company, company only, role only, then a fixed form. The role is never shortened |

## Decisions after the copy deck (2026-11-10)

| Raised by | Item | Decision |
|---|---|---|
| copywriter | weakened `C-OM-26` by dropping "A new run can differ" to fit 30 words | Allow 36 words and restore the line. The reassurance is the point of the notice |
| copywriter | `C-OM-26` has no with-quote and without-quote form | One key, one string, true either way: the quote follows as its own labelled block |
| copywriter | `C-OM-53` wording changed from "no fact behind it" | Accept the deck's wording: it is true for an Ask sentence and a banned-row sentence too, which AC 7.10 also stores |
| copywriter | does the "estimate would cross the ceiling" case need its own slot | No. `C-OM-32` covers both cases |
| copywriter asked designer | `C-OM-47` (name unsaved) shown even with no text | Show it only while a Ready text exists, since Copy and Open in email are the actions it guards |
| copywriter asked designer | `C-OM-32` link text "Review cost ceiling" | Confirmed |

## Decisions after the Gherkin r1 patch (2026-11-10)

| Raised by | Item | Decision |
|---|---|---|
| gherkin | quote cap: scenarios use 750, the Architect stores at most 400 code points | 400 is authoritative (it equals the write schema's per-sentence limit). 750 is only the design's layout bound and can never bind. Scenarios corrected to 400 in a small r2 patch |
| gherkin | a run blocked only for want of an Ask stores no sentence | Correct: blocked has two states, with a quote and without. `C-OM-26` is written to be true either way (copy deck) |
| gherkin | Write with an invalid typed name | Field error `C-OM-37`, nothing saved, no Run starts. Confirms G4 |
| gherkin | if a pause stops a Write before any Run starts, does an earlier blocked cause and quote stay | Yes. Notices clear when the next Run starts, and a pause refuses the start, so the earlier notice and quote stay until a Run actually begins |
| gherkin | an emptied or invalid name field also counts as unsaved | Yes: Copy and Open in email wait while the field differs from the saved name, including empty |
| gherkin | tenth feature file `outreach-blocked-quote.feature` | Keep it. One behaviour area per file beats a 40-scenario file |

## Corrections applied directly (2026-11-10)

- `prd.r1.md`: the quote label is `C-OM-53`, not `C-OM-39` (that id is the character count in the deck). The PM's document was corrected in place with a note at the top rather than re-issued as r2; the Gherkin features and the deck were already on `C-OM-53`.
- AC 4.4 (`over_budget`) can no longer fire for an Application note: with the 400-code-point per-sentence limit, a single statement fits the 450 body budget and a second is dropped before the budget check fails. The AC still holds for the Referral request and the Introduction. Accepted as a property of the limits, not a gap; QA should not assert `over_budget` on the note kind.
