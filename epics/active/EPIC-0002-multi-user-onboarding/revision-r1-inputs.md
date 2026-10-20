# EPIC-0002 revision round 1: inputs

Round 1 of 3. Collected from the Gherkin writers, the Designer and the Architect on 2026-10-20.

## Owner decisions (binding)

- D1 Build order: EPIC-0002 groundwork goes before EPIC-0001 slices 5 to 7, and those run in the order 7 (spend and pauses), 5 (submission and Activation Gate), 6 (emails). This replaces the build order in CONTEXT.md.
- D2 Global ceiling USD 50 a month, 5 seats by default (maximum 10).
- D3 Re-inviting a revoked Candidate whose data was not deleted restores that account. The same Google `sub` binds back to the existing data and settings. If a different Google account accepts the invite, it is refused as an email or account mismatch.
- D4 Sign-in refusals show the specific reason: not invited, invite expired, email mismatch, revoked, unverified email. The unverified message never shows the email.
- D5 Spend months and cost-pause resets use UTC (00:00 UTC) for every Candidate, including the Operator.
- D6 The owner accepts data-controller responsibility. Onboarding step 1 consent and the Privacy page state that the Operator administers the server and could reach stored data from the host. Get legal advice before the first real invite. Record this as a launch checklist item, not a build blocker.

## Blockers to resolve

- BLOCKER[product-manager] W1: AC 3.4 (no skipping forward) conflicts with AC 3.6 (steps 5 to 7 can be done later). The Designer and the Gherkin writers assumed a "Do this later" action on steps 5 to 7, and that deferring step 7 ends the wizard and starts discovery (AC 3.7). Confirm in the PRD.
- BLOCKER[product-manager] E1: there is no list mapping regions to countries (EMEA, Africa, Europe, and so on) for "a region that includes the home country".
- BLOCKER[product-manager] E2: pay in a currency with no exchange rate. The writers assumed Unverified.
- BLOCKER[product-manager] N1: when the 400 emails per 24 hours cap is reached, which email kinds are dropped first, and how the shortfall is reported.
- BLOCKER[product-manager] X1: which address receives the deletion confirmation email once the Candidate row is gone.
- BLOCKER[architect] P1: define "ordered fairly" (AC 10.5). The writers assumed round-robin between Candidates with queued work.
- BLOCKER[architect] P3: the cap rule when the time zone changes mid-day. The writers assumed each submission keeps the cap day it was counted under, and later checks use the new zone's date.
- BLOCKER[architect] UI-API: the design needs these from the API: the refusal reason, each wizard step's state (including skipped), which pauses apply, the old and new terms for the diff view, export status, and whether the signed-in person is the Operator.
- BLOCKER[designer] G1: copy for invite refusals, wizard steps and field errors needs to be in the spec. (The Designer reports the design spec now has exact copy. Gherkin should reference it.)

## Non-blocking gaps: the PM decides or confirms the assumption

Invites and sign-in
- G2 invite expiry at exactly 14 days: assumed expired at that instant.
- G3 Gmail dot and "+tag" variants: assumed an exact match after lower-casing and trimming.
- G5 a revoked Candidate's queued work stays queued and is never submitted until restored.
- N4 "verified email" for notifications: assumed the email captured at first sign-in.

Onboarding
- W2 a new consent text version requires re-accepting?
- W3 step 2 when the Operator has recorded no AI terms (the step should block, with a message telling them to contact the Operator).
- W4 an interrupted resume upload versus the "no resume replacement" rule.
- W5 a wizard that finishes during a discovery run is evaluated in the next run.

Job Preferences and eligibility
- P1-pref two concurrent preference saves: last write wins, or a version conflict?
- P2-pref a home-country change: added to work authorization, old one kept, time zone unchanged.
- P3-pref list the currencies in the exchange-rate table.
- P4-pref work ending exactly at the latest work hour passes.
- P5-pref / E4 one preferences snapshot per run; each result records the preferences version it used (AC 4.17 implies Applications record it).
- E3 a latest work hour of 00:00: define it, or disallow it.
- E5 relocating to the home country makes sponsorship not applicable.
- E6 a remote posting that excludes a work-authorized country but not the home country.

Data isolation
- DI1 a 404 for another Candidate's resource matches a missing resource in status, headers and body (timing is left to Security).
- DI2 how the build lists endpoints for the cross-Candidate test (the Architect's route-table check).
- DI3 a Candidate ID in a request body is ignored; the session's Candidate always wins.

Operator console
- O2 refused Operator actions are written to the audit log?
- O3 is the Privacy page public?
- O4 "Activation Gate passed" shows "no" until slice 5 exists.
- O5 the console shows invite created, expires, accepted and revoked dates.
- O6 can a Candidate lift a pause the Operator set? (Recommend: no.)
- A4 add AI terms approval state to the console's Candidate fields (AC 7.2).

Spend, pauses and AI terms
- S2 an expired global raise caps every Candidate ceiling at the new global limit.
- S3 the Operator cannot lower a ceiling below that month's spend.
- S4 a Candidate sees their own spend only, never the global total.
- P2 a paused Candidate's daily summary is still sent once that day.
- P4 the Operator's pause on one Candidate versus that Candidate's own pause: which one may lift which.
- P5 pasted links during a Candidate pause follow EPIC-0001's global pause rule.
- A1 no new AI request starts after a Candidate's approval lapses; requests already running finish.
- A2 recording new terms does not count as the Operator approving them. Shared extraction stops until the Operator approves.
- A3 every terms record field is required; future dates are refused.
- A5 saving the terms unchanged is not a change.

Export, deletion and revocation
- the export layout and contents (Job Source selections, consent, AI approvals, onboarding progress, Activation Gate state, audit entries).
- whether minimal requisition records and audit entries survive deletion (the Architect: spend entries are kept with the Candidate ID removed).
- the Operator deleting a revoked Candidate's data: whose email the Operator types to confirm, and whether the Candidate is notified.
- in-flight AI calls during the 1-minute revocation window (align with A1).
- queued emails for a revoked or deleted Candidate are discarded.

End-to-end
- AC 13.1 needs a checklist mapping each EPIC-0001 criterion to an invitee, so the @manual catch-all can be automated.

## Round 1 outcome (orchestrator reconciliation)

- PM, Architect and Designer blockers are resolved in `prd.r1.md`, `architecture.r1.md` and `design-spec.r1.md`.
- Designer's UI-API blocker: covered by `architecture.r1.md` "API fields the dashboard needs", except two read-only lookups. The Backend Engineer adds both to the API contract:
  - the currency list for the pay floor and preferred pay (only currencies with an exchange rate), for example `GET /reference/currencies`;
  - the matched region names for the work-authorization note and a posting's Location row, for example `matchedRegions: RegionName[]` on preferences and on each posting's eligibility result.

- Worldwide conflict (raised by the Gherkin r1 pass): resolved in `prd.r1.md` AC 5. Worldwide wording is not a region; location stays Unverified, preserving EPIC-0001 verdicts (AC 1.4). Treating it as met is in the Future backlog.
- GAP-P7: the time zone saved in onboarding step 3 does not start the once-per-24-hours limit. Only changes after onboarding ends count. The Backend Engineer states this in the API contract and adds a scenario to `job-preferences.feature`.
- Copy gaps GAP-N1 (invitee email templates and the Operator's-Gmail line) and GAP-D1 (export screens and refusal wording): the Designer supplies them during frontend work. Scenarios assert facts and reasons, not full strings. Non-blocking.
- `spend-ceilings.feature` `@ac-9.N` tags are off by one after r1 added a bullet to AC 9. Renumber before implementation.

## Housekeeping

- The TL;DR count in `gherkin/notification-emails-per-candidate.feature` says 40; grep finds 37.
- DevOps (later stage): a verified database and file backup comes before the slice A migration. Deploy order: run the migration with `CANDIDATE_GOOGLE_SUB` once, move files into the per-Candidate layout, remove `CANDIDATE_GOOGLE_SUB`, `RESUME_STORAGE_DIR` and `DOCUMENT_STORAGE_DIR` from the environment, then start the api and worker.
- Verify Gmail's daily sending limit on the real account, and alert at 300 a day.
