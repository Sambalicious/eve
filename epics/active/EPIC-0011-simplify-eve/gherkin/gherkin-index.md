# EPIC-0011 Gherkin index

Source: `../prd.r1.md` (approved). Wording not fixed by the PRD is marked `PENDING-COPY(meaning)`; QA asserts the copy-deck text.
NQ-2 working default (c) is encoded in AC-1.6a and AC-2.2a scenarios.

## Files

| File | Key | Scenarios | Outlines |
|---|---|---|---|
| `navigation.feature` | NAV | 15 | 4 |
| `paste-front-door.feature` | FD | 19 | 4 |
| `onboarding.feature` | ONB | 22 | 3 |
| `advanced-switch.feature` | ADV | 22 | 4 |
| `status-words.feature` | ST | 26 | 5 |
| `find-jobs.feature` | FJ | 20 | 2 |
| `applications-board.feature` | BRD | 28 | 5 |
| `upgrade-and-compat.feature` | UPG | 19 | 5 |
| `self-explaining-screens.feature` | EXP | 8 | 4 |
| **Total** | | **179** | |

Outline Examples rows are extra cases. Entries are `KEY:line` of the Scenario line.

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
| AC-3.1 | 2 | ADV:16, ADV:23 |
| AC-3.2 | 2 | NAV:21, ADV:29 |
| AC-3.2a | 3 | NAV:30, NAV:39, NAV:52 |
| AC-3.3 | 1 | ADV:47 |
| AC-3.4 | 3 | ADV:60, ADV:66, ADV:72 |
| AC-3.5 | 4 | ADV:78, ADV:85, ADV:92, UPG:65 |
| AC-3.6 | 3 | ADV:116, ADV:132, ADV:139 |
| AC-3.7 | 7 | NAV:95, NAV:111, NAV:119, NAV:126, ADV:169, BRD:40, UPG:59 |
| AC-3.8 | 8 | NAV:136, NAV:144, NAV:152, NAV:165, ADV:145, ADV:151, ADV:157, ADV:162 |
| AC-3.9 | 3 | ADV:97, ADV:104, ADV:110 |
| AC-4.1 | 7 | ST:14, ST:37, ST:42, ST:47, ST:52, ST:58, ST:64 |
| AC-4.2 | 6 | ST:71, ST:100, ST:111, ST:123, ST:128, ST:133 |
| AC-4.3 | 1 | ST:138 |
| AC-4.4 | 2 | ST:153, ST:158 |
| AC-4.5 | 6 | ST:165, ST:170, ST:176, ST:182, ST:188, ST:193 |
| AC-4.6 | 2 | ST:201, ST:208 |
| AC-4.7 | 2 | ST:213, ST:219 |
| AC-5.1 | 5 | FJ:12, FJ:18, FJ:119, FJ:125, FJ:132 |
| AC-5.2 | 2 | FJ:23, FJ:30 |
| AC-5.2a | 3 | FJ:35, FJ:40, FJ:51 |
| AC-5.3 | 1 | FJ:56 |
| AC-5.4 | 3 | FJ:61, FJ:68, FJ:74 |
| AC-5.5 | 3 | FJ:80, FJ:86, FJ:92 |
| AC-5.6 | 2 | FJ:97, FJ:108 |
| AC-5.7 | 2 | NAV:59, FJ:114 |
| AC-6.1 | 6 | BRD:16, BRD:21, BRD:26, BRD:40, BRD:46, BRD:225 |
| AC-6.2 | 2 | BRD:52, BRD:219 |
| AC-6.3 | 8 | BRD:75, BRD:84, BRD:91, BRD:99, BRD:105, BRD:118, BRD:124, BRD:212 |
| AC-6.4 | 3 | BRD:130, BRD:143, BRD:149 |
| AC-6.5 | 3 | BRD:154, BRD:161, BRD:167 |
| AC-6.6 | 2 | BRD:174, BRD:180 |
| AC-6.7 | 2 | BRD:184, BRD:196 |
| AC-6.8 | 3 | NAV:74, BRD:201, BRD:207 |
| AC-7.1 | 1 | UPG:11 |
| AC-7.2 | 5 | UPG:18, UPG:24, UPG:36, UPG:42, UPG:47 |
| AC-7.2a | 3 | UPG:53, UPG:59, UPG:65 |
| AC-7.3 | 3 | UPG:70, UPG:76, UPG:81 |
| AC-7.4 | 4 | ADV:183, UPG:92, UPG:99, UPG:116 |
| AC-7.5 | 5 | ADV:139, UPG:122, UPG:145, UPG:157, UPG:162 |
| AC-8.1 | 2 | EXP:11, EXP:28 |
| AC-8.2 | 1 | EXP:33 |
| AC-8.3 | 3 | EXP:48, EXP:62, EXP:66 |
| AC-8.4 | 2 | EXP:72, EXP:84 |
| API-C1 | 4 | ST:158, BRD:130, BRD:143, BRD:149 |
| API-C2 | 10 | ADV:97, ADV:104, ADV:110, ADV:145, ADV:151, ADV:157, UPG:18, UPG:24, UPG:36, UPG:47 |
| API-C3 | 6 | BRD:75, BRD:91, BRD:99, BRD:105, BRD:118, BRD:124 |
