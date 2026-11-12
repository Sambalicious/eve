# EPIC-0011 Gherkin index (r1)

Supersedes `gherkin-index.md`. Source: `../prd.r1.md` (approved). Aligned to `../api-contract.md` v1.28.0 and `../copy-deck.md`. Wording not fixed by the PRD is marked `PENDING-COPY(meaning)`; QA asserts the copy-deck text.
NQ-2 working default (c) is encoded in AC-1.6a and AC-2.2a scenarios.

## Latest file per feature

| File (LATEST) | Key | Scenarios | Outlines |
|---|---|---|---|
| `navigation.r1.feature` | NAV | 16 | 4 |
| `paste-front-door.feature` | FD | 19 | 4 |
| `onboarding.feature` | ONB | 22 | 3 |
| `advanced-switch.r1.feature` | ADV | 23 | 4 |
| `status-words.r1.feature` | ST | 26 | 5 |
| `find-jobs.feature` | FJ | 20 | 2 |
| `applications-board.r1.feature` | BRD | 32 | 7 |
| `upgrade-and-compat.r1.feature` | UPG | 19 | 5 |
| `self-explaining-screens.feature` | EXP | 8 | 4 |
| **Total** | | **185** | |

Outline Examples rows are extra cases. Entries are `KEY:line` of the Scenario line, counted in the latest file for each key.

## Changes in r1

- `applications-board.r1.feature`: backward moves edit the placing Outcome (no delete endpoint); offer returns 201; export reference removed; manual-complete Draft path is open to any user, refuses minimal records and sample states (409 application_state_conflict), blocked path stays Operator-only (409 feature_not_yet_available), another user's Application is 404; placement row says submissionState manual; added Closed-from-Interview/Offer rejection and list-row-only C4 scenarios.
- `advanced-switch.r1.feature`: non-Operator with automatic on is backend-seeded, Operator covers the e2e flow; advanced_locked is 409; extra body key is 400; hidden-control names use copy-deck labels.
- `upgrade-and-compat.r1.feature`: UPG non-Operator locked scenario is backend-seeded.
- `navigation.r1.feature`: copy-deck labels (Check first sends, Blocked, Unsure sends, Form answers, Pause and cost), still PENDING-COPY for the owner review; added Needs-you-opens-real-page scenario.
- `status-words.r1.feature`: placement row says submissionState manual.
- Unchanged files: paste-front-door, onboarding, find-jobs, self-explaining-screens (original `.feature` files stay latest).

## AC to scenario map

| AC | Count | Where |
|---|---|---|
| AC-1.1 | 2 | FD:16, FD:166 |
| AC-1.2 | 4 | FD:22, FD:30, FD:37, FD:43 |
| AC-1.3 | 2 | FD:49, FD:59 |
| AC-1.4 | 3 | FD:72, FD:79, FD:85 |
| AC-1.5 | 2 | FD:91, FD:104 |
| AC-1.6 | 3 | FD:110, FD:125, FD:132 |
| AC-1.6a | 2 | FD:137, FD:147 |
| AC-1.7 | 1 | FD:154 |
| AC-2.1 | 4 | ONB:12, ONB:19, ONB:73, ONB:175 |
| AC-2.2 | 2 | ONB:24, ONB:33 |
| AC-2.2a | 2 | ONB:40, ONB:46 |
| AC-2.3 | 3 | ONB:52, ONB:60, ONB:67 |
| AC-2.4 | 3 | ONB:84, ONB:96, ONB:101 |
| AC-2.5 | 4 | ONB:114, ONB:133, ONB:139, ONB:144 |
| AC-2.6 | 2 | ONB:150, ONB:157 |
| AC-2.7 | 2 | ONB:163, ONB:169 |
| AC-3.1 | 2 | ADV:17, ADV:24 |
| AC-3.2 | 2 | NAV:24, ADV:30 |
| AC-3.2a | 3 | NAV:33, NAV:42, NAV:55 |
| AC-3.3 | 1 | ADV:48 |
| AC-3.4 | 3 | ADV:61, ADV:67, ADV:73 |
| AC-3.5 | 5 | ADV:79, ADV:86, ADV:93, ADV:101, UPG:66 |
| AC-3.6 | 4 | NAV:177, ADV:125, ADV:141, ADV:148 |
| AC-3.7 | 8 | NAV:98, NAV:114, NAV:122, NAV:129, NAV:177, ADV:180, BRD:41, UPG:60 |
| AC-3.8 | 8 | NAV:139, NAV:147, NAV:155, NAV:168, ADV:154, ADV:160, ADV:168, ADV:173 |
| AC-3.9 | 3 | ADV:106, ADV:113, ADV:119 |
| AC-4.1 | 7 | ST:15, ST:38, ST:43, ST:48, ST:53, ST:59, ST:65 |
| AC-4.2 | 6 | ST:72, ST:101, ST:112, ST:124, ST:129, ST:134 |
| AC-4.3 | 1 | ST:139 |
| AC-4.4 | 2 | ST:154, ST:159 |
| AC-4.5 | 6 | ST:166, ST:171, ST:177, ST:183, ST:189, ST:194 |
| AC-4.6 | 2 | ST:202, ST:209 |
| AC-4.7 | 2 | ST:214, ST:220 |
| AC-5.1 | 5 | FJ:12, FJ:18, FJ:119, FJ:125, FJ:132 |
| AC-5.2 | 2 | FJ:23, FJ:30 |
| AC-5.2a | 3 | FJ:35, FJ:40, FJ:51 |
| AC-5.3 | 1 | FJ:56 |
| AC-5.4 | 3 | FJ:61, FJ:68, FJ:74 |
| AC-5.5 | 3 | FJ:80, FJ:86, FJ:92 |
| AC-5.6 | 2 | FJ:97, FJ:108 |
| AC-5.7 | 2 | NAV:62, FJ:114 |
| AC-6.1 | 6 | BRD:17, BRD:22, BRD:27, BRD:41, BRD:47, BRD:273 |
| AC-6.2 | 3 | BRD:53, BRD:202, BRD:267 |
| AC-6.3 | 10 | BRD:76, BRD:85, BRD:92, BRD:100, BRD:114, BRD:121, BRD:128, BRD:141, BRD:148, BRD:260 |
| AC-6.4 | 4 | BRD:155, BRD:168, BRD:175, BRD:189 |
| AC-6.5 | 3 | BRD:180, BRD:208, BRD:215 |
| AC-6.6 | 2 | BRD:222, BRD:228 |
| AC-6.7 | 2 | BRD:232, BRD:244 |
| AC-6.8 | 3 | NAV:77, BRD:249, BRD:255 |
| AC-7.1 | 1 | UPG:12 |
| AC-7.2 | 5 | UPG:19, UPG:25, UPG:37, UPG:43, UPG:48 |
| AC-7.2a | 3 | UPG:54, UPG:60, UPG:66 |
| AC-7.3 | 3 | UPG:75, UPG:81, UPG:86 |
| AC-7.4 | 4 | ADV:194, UPG:97, UPG:104, UPG:121 |
| AC-7.5 | 5 | ADV:148, UPG:127, UPG:150, UPG:162, UPG:167 |
| AC-8.1 | 2 | EXP:11, EXP:28 |
| AC-8.2 | 1 | EXP:33 |
| AC-8.3 | 3 | EXP:48, EXP:62, EXP:66 |
| AC-8.4 | 2 | EXP:72, EXP:84 |
| API-C1 | 5 | ST:159, BRD:155, BRD:168, BRD:175, BRD:189 |
| API-C2 | 10 | ADV:106, ADV:113, ADV:119, ADV:154, ADV:160, ADV:168, UPG:19, UPG:25, UPG:37, UPG:48 |
| API-C3 | 8 | BRD:76, BRD:92, BRD:100, BRD:114, BRD:121, BRD:128, BRD:141, BRD:148 |
| API-C4 | 1 | BRD:202 |
