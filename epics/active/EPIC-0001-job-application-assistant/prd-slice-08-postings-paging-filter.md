# EPIC-0001 slice 8 PRD addendum: Job Postings paging, Posting filter, and more role families

Addendum to `prd.r4.md`. It adds acceptance criteria for slice 8 and changes nothing else in r4.

Slice 8d revision (run epic-0001-slice-08d): the revision list in `prd-slice-08d-postings-follow-ups.md` ("Revision list for the slice 8 PRD", items 1 to 8) is applied below, marked "(slice 8d)". Every other criterion stands. Terms follow `CONTEXT.md`. Binding scope: `.runs/slice-08/scope.md` (Candidate answers of 2026-10-21 07:29Z and 07:35Z). AC IDs use the form `8<group>.<position>`, for example `8P.3` is the third criterion under "8P. Paging".

Base: `origin/main` 49d8a53 (slices 1 to 7). Field and parameter names marked "proposed" are suggestions. Backend owns the contract and may rename them in `api-contract.md` and `packages/contracts`.

### Problem statement

The Job Postings page shows at most 500 postings. `DiscoveryRepository.listPostings` reads the 500 newest rows, and the service then sorts the Ranked tab by rank in memory. Ranks are computed over every ranked row, so once the Candidate has more than 500 postings, an older posting can hold rank 3 and still never appear on the page. Discovery adds postings every morning from up to 30 employer boards and four remote boards, so the cap will be hit within weeks. The page also has no way to narrow the list: the Candidate cannot ask "show me only the lead roles" or "anything with React in the title". Two smaller defects make the list noisier than it needs to be. The classifier files backend, mobile, and DevOps roles under "Other", so a filter by family would be useless for them. The pre-filter lets "Sales Engineer" and "Support Engineer" through because any title containing "engineer" skips the non-software check, and each one then costs an AI evaluation. Slice 8 fixes all of this on the current single-Candidate product. Saved per-Candidate preferences wait for EPIC-0002 r4.

### Goals

- Every stored Job Posting is reachable from the Job Postings page, through "Load more", on every tab.
- The Candidate can narrow any tab by role family and by a title keyword, and share or bookmark the exact view as a link.
- Rank numbers and submission order stay exactly as they are today. The Posting filter changes what the Candidate sees, never what the assistant does.
- Backend, mobile, and DevOps and platform roles carry their own label instead of "Other", for new and stored postings, with no AI cost and no change to any posting's rank.
- Sales, support, solutions, and field engineer titles are skipped before evaluation, so they cost no AI call.

### Non-goals

- Saved per-Candidate role preferences, excluded role families, per-Candidate tiers, and multi-Candidate tenancy. These belong to EPIC-0002 r4 (slice B).
- Changing the ranking tier of any existing family, or the Role Preference order. The `senior_frontend` to `frontend` key rename is also EPIC-0002's.
- AI-based classification, search in the posting description, and full-text ranking of search results.
- Re-running the pre-filter on stored postings. A stored "Sales Engineer" that is ranked today stays ranked.
- Editing any EPIC-0002 file.

### Future backlog

**Saved role preferences** (EPIC-0002 r4, slice B)
- What it is: per-Candidate role family tiers and excluded families, saved in Job Preferences. An excluded-family posting shows only on the Skipped tab with the reason "excluded role family".
- Why it was deferred: it changes Eligibility and ranking, needs the multi-Candidate data model, and the Candidate chose to split it from paging (scope, 2026-10-21).
- Why it's worth picking up: the Candidate can stop seeing families they never want, and invitees can rank backend or mobile first.
- Rough prerequisite: this slice's families and Posting filter, and EPIC-0002 Job Preferences.

**Restore loaded pages on return**
- What it is: when the Candidate opens a posting and comes back, show the same loaded pages and scroll position instead of page 1.
- Why it was deferred: it needs list state that outlives the page, and slice 8 keeps only the view (tab and filter) in the URL.
- Why it's worth picking up: with hundreds of postings, losing the place after each detail view is tiring.
- Rough prerequisite: "Load more" from this slice, and usage showing how deep the Candidate scrolls.

**Non-software engineering disciplines in the pre-filter**
- What it is: skip titles such as "Mechanical Engineer", "Civil Engineer", and "Electrical Engineer" before evaluation.
- Why it was deferred: the scope names sales and support titles only, and employer boards in the starter list rarely post these.
- Why it's worth picking up: each one that reaches evaluation costs an AI call and ends as a weak Match.
- Rough prerequisite: data from the Skipped tab on how many such titles arrive.

**Language-named backend titles**
- What it is: classify titles like "Go Engineer", "Node.js Developer", or "Python Developer" as `backend`.
- Why it was deferred: language names are ambiguous ("Python Developer" is often data work), and slice 8 keeps the new rules to explicit discipline words.
- Why it's worth picking up: more accurate labels make the family filter more useful.
- Rough prerequisite: a sample of real stored titles to measure false labels.

**React Native as mobile**
- What it is: classify "React Native" titles as `mobile` instead of `senior_frontend`.
- Why it was deferred: it would drop those postings from the first ranking tier to the last, a ranking change outside this slice (see D8-11).
- Why it's worth picking up: the label would match how the role is usually described.
- Rough prerequisite: EPIC-0002 per-Candidate tiers, where the Candidate can put `mobile` in any tier.

### Target users

The Candidate described in `prd.r4.md`: one senior frontend engineer and hands-on technical lead in Nigeria, reviewing Job Postings on the dashboard on a laptop or a phone. They want to find a posting fast, check why something was skipped, and trust that browsing the list never changes what gets submitted.

### User stories

1. As the Candidate, I want every Job Posting on each tab to be reachable through "Load more", so that a high-ranked posting is never hidden because it is old.
2. As the Candidate, I want to filter a tab by one or more role families, so that I can review only the kinds of role I care about right now.
3. As the Candidate, I want to filter a tab by a word in the job title, so that I can find a posting I remember or check every "React" role.
4. As the Candidate, I want backend, mobile, and DevOps and platform roles labelled as such, so that the family filter and the posting labels mean something for those roles.
5. As the Candidate, I want rank numbers to stay the real submission order whatever filter I use, so that I can trust what "rank 4" means.
6. As the Candidate, I want sales, support, and solutions engineer roles skipped before evaluation, so that they cost nothing and stay out of my Ranked tab.
7. As the Candidate, I want the tab and filter in the page link, so that a bookmark or a refresh shows the same view.
8. As the Candidate, I want a clear message and a one-click reset when my filter matches nothing, so that an empty list never looks like a broken page or an empty database.

### Acceptance criteria

**8P. Paging of `GET /v1/job-postings`**

- [ ] 8P.1 The endpoint accepts a `limit` query parameter: an integer from 1 to 100, default 25. A missing `limit` returns at most 25 postings. A `limit` of 0, 101, a negative number, a decimal, or a non-number is `400 bad_request`.
- [ ] 8P.2 The response carries `nextCursor` (proposed name): an opaque string when more postings match, and `null` on the last page. A request with that cursor returns the next page. A tab whose matching postings fit on one page returns `nextCursor: null` on the first request.
- [ ] 8P.3 The response carries `totalCount` (proposed name): the exact number of postings that match the tab and the Posting filter when that page was served. It is the same on every page while the data does not change. It is never an estimate and is not capped.
- [ ] 8P.4 The 500-row cap is gone. A test stores 600 postings where the oldest one is the highest ranked. It appears first on the Ranked tab with rank 1, and following `nextCursor` on the All tab reaches all 600 postings, each exactly once.
- [ ] 8P.5 Order. Ranked: the order `rankPostings` gives today (tier, then Match coverage, then employer board before remote board, then earlier discovery, then id). Skipped and All: newest `discoveredAt` first, then id ascending. The order across pages is the order of one unpaged list.
- [ ] 8P.6 Stable data. When no posting is added, changes status, or changes sort key between page requests, following `nextCursor` to the end returns every matching posting exactly once, with no gaps and no duplicates, for every tab, every `limit` from 1 to 100, and every Posting filter.
- [ ] 8P.7 Changing data. The cursor marks a position in the sort order (keyset), not a row count. Between page requests:
  - a posting whose sort key did not change and that still matches the tab and filter appears at most once across the loaded pages, and is not skipped;
  - a new or newly matching posting that sorts before the cursor position does not appear in later pages. It appears when the Candidate reloads the list. On Skipped and All this covers every posting discovered after the first page loaded, because new postings are the newest;
  - a new or newly matching posting that sorts after the cursor appears in a later page in its place;
  - a posting that leaves the tab or stops matching is not returned by later pages.
- [ ] 8P.8 Rank numbers on later pages are computed when that page is served. If the ranking changed between loads, rank numbers across loaded pages can repeat or skip a number. The posting rows themselves follow 8P.7. Tests cover a ranked posting arriving before the cursor (numbers on later pages shift up by one, no posting repeats) and a ranked posting leaving the tab (numbers shift down by one, no posting repeats).
- [ ] 8P.9 A cursor is bound to the tab, family set, and keyword it was issued for. A cursor used with a different tab, family set, or keyword is `400 bad_request`. `limit` may change between pages.
- [ ] 8P.10 A cursor the server did not issue is `400 bad_request`: a random string, a truncated or hand-edited cursor (one character changed), an empty `cursor=`, or a cursor over 1,024 characters. It never causes a `500`, never returns postings in another order, and never returns postings from another tab. How the server makes cursors tamper-evident is a Backend decision. (slice 8d) This includes a cursor with a valid MAC whose timestamp lies outside year 0001 to 9999 (8d.7).
- [ ] 8P.11 `waitingToBeCheckedCount` is on every page, counts every posting with status `waiting_to_be_checked`, and ignores the tab, the Posting filter, and the cursor.
- [ ] 8P.12 Unknown query parameters are still `400 bad_request`, as today (`jobPostingsQuerySchema` is strict). `tab` keeps its values `ranked`, `skipped`, `all` and its default `all`.
- [ ] 8P.13 Every other field of `JobPostingSummary` is unchanged, apart from the three new `roleFamily` values in 8R.1.

**8F. Posting filter (server side)**

- [ ] 8F.1 The endpoint accepts a family filter (proposed: `families`, comma-separated role family keys, for example `families=backend,mobile`). A posting matches if its role family is any of the listed families. With no family filter, family does not narrow the list.
- [ ] 8F.2 An unknown family key, a key in the wrong case, or a list with an empty item (`families=backend,`) is `400 bad_request`. A repeated key (`backend,backend`) is accepted and counts once. An empty value (`families=`) means no family filter.
- [ ] 8F.3 A posting with no role family (null `roleFamily`: still checking, waiting, failed evaluation, or skipped by a pre-filter) never matches a family filter. It still appears when no family filter is set.
- [ ] 8F.4 The endpoint accepts a title keyword (proposed: `keyword`). The server trims leading and trailing whitespace. An empty or whitespace-only keyword means no keyword. A keyword longer than 100 characters after trimming is `400 bad_request`. Exactly 100 characters is accepted. (slice 8d) A keyword that is empty after `foldForKeywords` (only zero-width, format or combining characters) is no keyword (8d.13).
- [ ] 8F.5 Keyword matching is a substring match on the title only, never the company or the description. It ignores case and accents, and treats runs of whitespace as one space. Examples that must hold:
  - `react` matches "Senior React Engineer" and "REACT NATIVE DEVELOPER";
  - `developpeur` and `Développeur` both match "Développeur Frontend Senior";
  - `front` matches "Frontend Engineer" and "Senior Front-End Engineer";
  - `lead   engineer` (three spaces) matches "Lead Engineer";
  - `react` does not match a posting titled "Frontend Engineer" whose description says React.
- [ ] 8F.6 A posting with a null or empty title never matches a keyword.
- [ ] 8F.7 The characters `%`, `_`, and `\` in a keyword match only themselves. `100%` matches "100% Remote Frontend Engineer" and not "100 Remote Engineers". `_` does not match a single arbitrary character. No keyword can cause a `500` or a slow query pattern; a test sends `%%%%`, `\\`, and `_` and gets a normal response.
- [ ] 8F.8 Family filter and keyword are combined with AND, and both combine with the tab. Example: Ranked tab, `families=technical_lead,fullstack`, `keyword=react` returns only ranked postings in either family whose title contains "react".
- [ ] 8F.9 The Posting filter never changes a posting's status, skip reason, Eligibility, Match, role family, or rank, and never changes what or when the assistant submits. A test runs the same submission queue with and without filtered list requests in between and gets the same order.

**8K. Rank numbers under the filter**

- [ ] 8K.1 `rank` stays the posting's position among all ranked postings, the order submission uses, whatever tab, family filter, or keyword is applied. A filtered Ranked list can show gaps, for example ranks 1, 4, 9.
- [ ] 8K.2 The Ranked tab under a filter is the unfiltered ranked order with non-matching postings removed. Ranks on it are strictly increasing down the list for a stable data set.
- [ ] 8K.3 As today, a ranked posting shown on the All tab carries its global rank, and postings that are not ranked carry `rank: null`.

**8R. Role families**

- [ ] 8R.1 The role family set gains `backend`, `mobile`, and `devops_platform` in the classifier (`classifyRoleFamily`), the stored values, and the contract (`roleFamilySchema`). Existing keys are unchanged: `senior_frontend`, `technical_lead`, `fullstack`, `product_engineering`, `people_management`, `other`.
- [ ] 8R.2 The three new families rank in the last tier with `people_management` and `other`, everywhere a tier is read: the Job Postings ranks and the submission and sample queues (`rankPostings` in discovery, submission, and sample services).
- [ ] 8R.3 Classification order. The classifier tries these in order and stops at the first that applies:
  1. `people_management`, exactly as today;
  2. `technical_lead`, exactly as today;
  3. `fullstack`, exactly as today;
  4. `product_engineering`, exactly as today;
  5. `senior_frontend`, exactly as today (this includes any title with the word "react");
  6. `mobile`;
  7. `backend`;
  8. `devops_platform`;
  9. `other`.
  Steps 1 to 5 keep today's rules and today's order, so a posting the current classifier puts in one of those five families stays there. The new families only take postings that today land in `other`.
- [ ] 8R.4 New families are decided from the title only, after the same folding the classifier already uses (`foldForKeywords`). Duties decide nothing for the new families. An untitled posting is `other` unless step 1 applies through its duties, as today.
- [ ] 8R.5 Title words per new family (whole words or phrases after folding):
  - `mobile`: "ios", "android", "mobile", "flutter", "swiftui", "react native", "xamarin", "kotlin multiplatform";
  - `backend`: "backend", "back-end", "back end", "server-side", "server side";
  - `devops_platform`: "devops", "dev ops", "site reliability", "sre", "reliability engineer", "platform engineer", "platform engineering", "infrastructure", "infra engineer", "cloud engineer", "cloud infrastructure".
- [ ] 8R.6 These titles must classify as shown (a test table, every row a case):

  | Title | Family | Why |
  |---|---|---|
  | Senior Backend Engineer | `backend` | |
  | Back-End Developer | `backend` | |
  | Server-Side Engineer (Node.js) | `backend` | |
  | Lead Backend Engineer | `backend` | "lead backend" is not one of today's lead phrases |
  | Backend Tech Lead | `technical_lead` | lead runs first |
  | Engineering Manager, Backend | `people_management` | management runs first |
  | Fullstack Engineer (Backend focus) | `fullstack` | fullstack runs first |
  | Backend Engineer (React, Node) | `senior_frontend` | "react" matches today's frontend rule, which runs first (D8-11) |
  | iOS Engineer | `mobile` | |
  | Senior Android Developer | `mobile` | |
  | Flutter Developer | `mobile` | |
  | Mobile Tech Lead | `technical_lead` | lead runs first |
  | React Native Engineer | `senior_frontend` | today's frontend rule matches "react" and runs first (D8-11) |
  | Mobile Backend Engineer | `mobile` | mobile runs before backend |
  | Site Reliability Engineer | `devops_platform` | |
  | SRE | `devops_platform` | |
  | DevOps Engineer | `devops_platform` | |
  | Platform Engineer | `devops_platform` | |
  | Infrastructure Engineer | `devops_platform` | |
  | Cloud Engineer | `devops_platform` | |
  | Backend Infrastructure Engineer | `backend` | backend runs before devops_platform |
  | Frontend Platform Engineer | `senior_frontend` | frontend runs first |
  | Lead Engineer, Platform | `technical_lead` | "lead engineer" is a lead phrase today |
  | Head of Infrastructure | `devops_platform` | today's management rule lists "head of engineering", not "head of"; slice 8 does not widen it |
  | Software Engineer | `other` | no family word |
  | Data Engineer | `other` | no family word |

  The rows that land in steps 1 to 5 were checked against today's regexes in `apps/api/src/discovery/rules/ranking.ts` with empty duties.

  (slice 8d) The table describes the classifier. Since slice 8d, the 'Head of Infrastructure' row and every RF title also reach the classifier through discovery (8d.4).
- [ ] 8R.7 Display labels (Candidate-facing, used in the family filter, the posting list, and the posting detail page):

  | Key | Label |
  |---|---|
  | `senior_frontend` | Senior frontend |
  | `technical_lead` | Hands-on technical lead |
  | `fullstack` | Fullstack |
  | `product_engineering` | Product engineering |
  | `backend` | Backend |
  | `mobile` | Mobile |
  | `devops_platform` | DevOps and platform |
  | `people_management` | People management |
  | `other` | Other |

  The filter lists families in this table's order: Role Preference tiers first, then the last tier.

**8M. Reclassifying stored postings**

- [ ] 8M.1 A database migration (or a one-off step that runs once per installation as part of deploy) reclassifies stored postings with the new rules. It makes no AI call, reads no network, and gives the same result every time it runs on the same data.
- [ ] 8M.2 It changes only rows whose stored `role_family` is `other`, and sets them only to `backend`, `mobile`, `devops_platform`, or leaves them `other`. Rows with any other stored family, and rows with a null family, are not touched.
- [ ] 8M.3 It uses the stored title and the same `classifyRoleFamily` rules as new postings, so a stored posting and a newly found posting with the same title and duties get the same family.
- [ ] 8M.4 It never changes any posting's status, skip reason, skip detail, evaluation failure, Eligibility results, Match evidence, `discoveredAt`, or `evaluatedAt`.
- [ ] 8M.5 Every ranked posting has the same `rank` before and after. A test seeds ranked postings across all six current families, including `other` titles that move to each new family, records every rank, runs the reclassification, and asserts identical ranks. This holds because the moved postings stay in the last tier and `rankPostings` does not read the family name.
- [ ] 8M.6 Running it a second time changes nothing.

**8S. Pre-filter for non-software engineer titles**

- [ ] 8S.1 A title containing any of these phrases (after folding) is skipped with `not_software_role`, even though it contains "engineer": "sales engineer", "sales engineering", "pre-sales engineer", "presales engineer", "pre sales engineer", "support engineer", "support engineering", "customer success engineer", "customer engineer", "solutions engineer", "solution engineer", "solutions engineering", "field engineer", "field application engineer", "field applications engineer".
- [ ] 8S.2 "hr" and "human resources" match as whole words, not only "hr" followed by a space. A title containing either is skipped unless it also contains "engineer" or "developer" as a whole word. "Engineering" as a department name does not save it.
- [ ] 8S.3 (slice 8d, replaces the slice 8 text) Every other pre-filter behaviour is unchanged (the software-word check, the existing non-software words, and "unknown titles pass"), except the software-word additions and the business-development skip list in slice 8d (8d.1, 8d.2).
- [ ] 8S.4 These titles must give the result shown (a test table):

  | Title | Result |
  |---|---|
  | Sales Engineer | skipped |
  | Senior Sales Engineer, EMEA | skipped |
  | Sales Engineering Manager | skipped |
  | Pre-Sales Engineer | skipped |
  | Presales Engineer | skipped |
  | Support Engineer | skipped |
  | Technical Support Engineer | skipped |
  | Customer Support Engineer | skipped |
  | Customer Success Engineer | skipped |
  | Customer Engineer | skipped |
  | Solutions Engineer | skipped |
  | Solution Engineer | skipped |
  | Field Engineer | skipped |
  | Field Applications Engineer | skipped |
  | HR Business Partner, Engineering | skipped |
  | Head of HR | skipped |
  | HR | skipped |
  | Software Engineer, HR Tech | passes |
  | Software Engineer, Sales Platform | passes |
  | Frontend Engineer, Customer Support Tools | passes |
  | Salesforce Developer | passes |
  | Forward Deployed Engineer | passes |
  | Implementation Engineer | passes |
  | Solutions Architect | passes |
  | Senior Frontend Engineer | passes |

  (slice 8d) Rows added from 8d.4, pre-filter column only:

  | Title | Result |
  |---|---|
  | Head of Infrastructure | passes |
  | Site Reliability Specialist | passes |
  | Infrastructure Specialist | passes |
  | Cloud Infrastructure Specialist | passes |
  | DÉVELOPPEUR MOBILE | passes |
  | Développeuse React | passes |
  | Développeur·euse Full Stack | passes |
  | Ingénieure développement logiciel | passes |
  | Desarrollador Frontend Senior | passes |
  | Desarrolladora Backend | passes |
  | Ingeniero de Software Senior | passes |
  | Desenvolvedora Mobile | passes |
  | Engenheira de Software | passes |
  | Softwareentwickler (m/w/d) | passes |
  | Frontend-Entwickler | passes |
  | Anwendungsentwickler (m/w/d) | passes |
  | Programmierer | passes |
  | Développeur commercial | skipped |
  | Développeuse commerciale | skipped |
  | Développeur d'affaires | skipped |
  | Ingénieur développement commercial | skipped |
  | Desarrollador de Negocios | skipped |
  | Desarrolladora de ventas | skipped |
  | Desenvolvedor de Negócios | skipped |
  | Développeur marketing | skipped |
  | Head of Infrastructure Sales | skipped |
  | Infrastructure Project Manager | skipped |
  | IT Infrastructure Manager | skipped |
  | Data Center Technician | skipped |
  | Ingénieur civil | skipped |
  | Produktentwickler | skipped |
  | Sales Engineer | skipped |

- [ ] 8S.5 The new rules apply only to postings stored after the change, from discovery and from pasted links. Stored postings keep their status and skip reason. A stored ranked "Sales Engineer" stays ranked.
- [ ] 8S.6 A posting skipped by these rules shows on the Skipped and excluded tab with the existing `not_software_role` reason, makes no AI call, and has a null role family. (slice 8d) The same holds for the slice 8d business-development list (8d.2).

**8W. Web: Job Postings page**

- [ ] 8W.1 The page shows a role family multi-select with every family from 8R.7 and a title search field above the list, on all three tabs.
- [ ] 8W.2 The title search sends its request 300 ms after the Candidate stops typing. Typing does not add one browser history entry per keystroke. The field accepts at most 100 characters.
- [ ] 8W.3 The tab, the selected families, and the keyword live in the URL (`/postings?tab=ranked&families=backend,mobile&keyword=react`, parameter names following the API). Opening that link, or refreshing, shows the same view. Loaded pages and the cursor are not in the URL; a link always opens the first page of its view.
- [ ] 8W.4 Changing the tab keeps the families and keyword. Changing the tab, the families, or the keyword restarts the list from the first page.
- [ ] 8W.5 The Posting filter is not saved anywhere else: not on the server, not in local storage. Opening `/postings` with no parameters shows the Ranked tab with no filter.
- [ ] 8W.6 A URL with an unknown family key or a keyword over 100 characters does not show an error page. The page drops the invalid value and shows the view for the valid remainder.
- [ ] 8W.7 The page shows the result count from `totalCount` for the current tab and filter.
- [ ] 8W.8 When `nextCursor` is not null, a "Load more" button appends the next page below the loaded rows. When it is null, the button is gone. While a page loads, the button shows a busy state and cannot be pressed twice. If loading fails, the loaded rows stay and the Candidate can retry.
- [ ] 8W.9 The client never shows the same posting twice in one loaded list. If a later page returns a posting id already shown, the client drops the repeat. This is a backstop for 8P.7; the server should not send repeats for unchanged rows.
- [ ] 8W.10 The Ranked tab shows each posting's global rank (8K.1), gaps included.
- [ ] 8W.11 When a Posting filter is active and `totalCount` is 0, the page shows a "no postings match these filters" empty state with a clear-filters action. Clearing removes the families and keyword from the URL and keeps the tab. This state replaces both the first-run state and the "Nothing eligible right now" state while a filter is active.
- [ ] 8W.12 With no filter active, the first-run empty state and the Ranked "Nothing eligible right now" state work as today: first-run shows only when no posting exists on any tab.
- [ ] 8W.13 The waiting-to-be-checked notice on the Ranked tab works as today and ignores the filter.
- [ ] 8W.14 At 360 px and 1280 px viewport widths the filter controls, list, count, and "Load more" fit without horizontal page scrolling. Every control works by keyboard and has an accessible name. A change in the result count and newly loaded rows are announced to screen readers. Exact copy, layout, and focus behaviour follow the slice 8 design addendum.
- [ ] 8W.15 FSD layer boundaries hold: the page composes the filter and list; no lower layer imports from `pages`.

**8D. Docs**

- [ ] 8D.1 The slice ships this addendum, a Gherkin feature for slice 8, a design addendum, and an updated `api-contract.md`, committed in the slice worktree with the code.
- [ ] 8D.2 `CONTEXT.md` carries the glossary changes in "Proposed CONTEXT.md changes" below.

### Assumptions and decisions

The Candidate's binding decisions are in the scope file. These are product decisions this addendum makes where the scope leaves a choice open.

- D8-1 Page size 25 by default, `limit` 1 to 100. `nextCursor` is null on the last page.
- D8-2 `totalCount` is exact, counted when each page is served, for the tab and filter. At single-Candidate volume (thousands of rows) an exact count is cheap, and an estimate would make "Showing 25 of 1,204" untrustworthy.
- D8-3 Paging uses a keyset cursor bound to tab, families, and keyword. Guaranteed: no duplicate and no gap for rows whose sort key did not change; rows that leave the view disappear from later pages. Not guaranteed: postings that arrive or start matching before the cursor show up in the loaded list (they appear on reload), and rank numbers across loaded pages stay continuous when the ranking changed between loads. On Skipped and All, new postings are always newest, so they never land mid-list. The client deduplicates by id as a backstop.
- D8-4 Rank numbers are global positions among all ranked postings, never renumbered by a filter. Rank means submission order, so renumbering would make the same posting "rank 1" in one view and "rank 7" in another.
- D8-5 The title keyword is a trimmed, case- and accent-insensitive substring match on the title only, 1 to 100 characters after trimming. Empty means no keyword. Untitled postings never match. `%`, `_`, and `\` are literal.
- D8-6 Families are any-of. Family and keyword are ANDed. Invalid values and unknown parameters are `400 bad_request`. A repeated family counts once and `families=` means no family filter, so a client building the parameter from an empty selection cannot trip an error.
- D8-7 A cursor from a different tab or filter is `400`, not silently restarted. A silent restart would show page 1 again under "Load more", which looks like duplicates.
- D8-8 New families classify from the title only. Duties already decide management; letting duties pick "backend" would label generic "Software Engineer" postings by guesswork.
- D8-9 New family order: `mobile`, then `backend`, then `devops_platform`. "Mobile" names the product, so "Mobile Backend Engineer" is mobile work. "Backend" is a discipline word, while "platform" and "infrastructure" often name a team, so "Backend Infrastructure Engineer" is backend. All three share a tier, so the order affects only the label.
- D8-10 Labels as in 8R.7. "Senior frontend" keeps its current label even for plain "Frontend Engineer" titles, because the key rename is EPIC-0002's.
- D8-11 React Native stays `senior_frontend`. Today's frontend rule matches "react" and puts React Native titles in the first tier. Moving them to `mobile` would drop them to the last tier and change which postings get the five daily slots. The scope says new families change labels only and rule out ranking changes to existing families, so the first five classifier steps keep precedence over every new family. The same reasoning keeps "Backend Engineer (React, Node)" in `senior_frontend`. EPIC-0002 per-Candidate tiers are the place to revisit it (Future backlog).
- D8-12 Reclassification touches only rows stored as `other`. Given D8-11, this is exactly the set the new rules can change, and it makes the rank guarantee in 8M.5 hold by construction.
- D8-13 Pre-filter list as in 8S.1. Sales, pre-sales, support, customer success, and customer engineer titles are customer-facing roles that do not write product code for a living. "Solutions Engineer" is skipped: at SaaS employers it is a pre-sales role (demos, proofs of concept, integration help for prospects), not a senior frontend or fullstack role. "Field Engineer" and "Field Applications Engineer" are skipped: they mean on-site hardware, installation, or pre-sales support. "Forward Deployed Engineer" and "Implementation Engineer" pass, because they often write production code and the Match check will skip weak ones. A wrong skip still shows the posting on the Skipped tab with its reason. A wrong pass costs one AI evaluation. That asymmetry is why the list stays short. (slice 8d) Slice 8d lets infrastructure and reliability specialist titles and French, Spanish, Portuguese and German developer titles through, and skips business-development titles in those languages (D8d-1, D8d-2).
- D8-14 "hr" and "human resources" match as whole words. A title with either is skipped unless it contains "engineer" or "developer" as a whole word, so "HR Business Partner, Engineering" is skipped and "Software Engineer, HR Tech" passes. The old rule exempted any title containing "engineering" and required a space after "hr", so "Head of HR, Engineering" passed.
- D8-15 Pre-filter changes apply to newly stored postings only, as the scope says.
- D8-16 Tab, families, and keyword are in the URL; loaded pages are not. Changing the tab keeps the filter. Nothing is saved per Candidate.
- D8-17 While a filter is active, the "no postings match these filters" state wins over the first-run and "Nothing eligible" states. The Candidate's view is filtered, so a message about the whole database would mislead. Clearing the filter shows whichever state applies.
- D8-18 The search debounce is 300 ms.
- D8-19 The API default tab stays `all`; the web default tab stays Ranked. Both are today's behaviour.
- Assumption: the installation holds at most tens of thousands of postings, so computing global rank over all ranked rows per request stays fast enough. Backend states the cost in the contract. (slice 8d) Since slice 8d the api's statement timeout is 5 s (8d.9); a stored rank is backlog.
- Assumption: a ranked posting's sort key (family tier, Match coverage, origin, `discoveredAt`, id) does not change after evaluation, because postings are never re-evaluated. Reclassification keeps tiers. So on the Ranked tab, rows change between loads only by arriving or leaving.

### Proposed CONTEXT.md changes

`CONTEXT.md` lists "Role filter" under _Avoid_ for Role Preference, because Role Preference ranks and never filters. This slice's filter is a view filter: it narrows the list on screen and never changes ranking, Eligibility, Match, or submission. It needs its own name so nobody reads it as Role Preference.

Owner: backend-engineer applies these in the slice worktree; frontend-engineer uses the terms in code comments and copy.

1. Add under "Jobs", after Role Preference:

   > **Role family**:
   > The kind of role a Job Posting's title describes: senior frontend, hands-on technical lead, fullstack, product engineering, backend, mobile, DevOps and platform, people management, or other. Classified in backend code from the title, with no AI call.
   > _Avoid_: Category, role type

   > **Posting filter**:
   > A role family and title keyword filter on the Job Postings page. It narrows what the Candidate sees and never changes Eligibility, Match, ranking, rank numbers, or submission. It lives in the page URL and is not saved.
   > _Avoid_: Role filter, search, preference

2. Change Role Preference to:

   > **Role Preference**:
   > The ranking order of role families: senior frontend and hands-on technical lead first, then fullstack and product engineering, then backend, mobile, DevOps and platform, people management, and other.
   > _Avoid_: Role filter

3. Add to "Roles and matching": "Backend, mobile, and DevOps and platform roles rank last with people management and other. The Posting filter never changes rank."

### Open questions

1. **Should React Native roles rank as mobile (last tier) instead of senior frontend?** D8-11 keeps them in the first tier to avoid a ranking change. Non-blocking: slice 8 ships with D8-11, and the Candidate can reverse it later or set tiers in EPIC-0002.
2. **Is "Solutions Engineer" ever a role the Candidate wants?** D8-13 skips it. Non-blocking: a wrong skip stays visible on the Skipped tab.

### Blockers

None.

### TL;DR for downstream agents

Slice 8 adds keyset paging and a server-side Posting filter to `GET /v1/job-postings`, three role families, a tighter pre-filter, and the matching web controls. The API takes `limit` (1 to 100, default 25), an opaque `cursor` bound to tab and filter, a family any-of list, and a title keyword (trimmed, 1 to 100 characters, case- and accent-insensitive substring on the title only, wildcards literal). It returns `nextCursor` (null on the last page), an exact `totalCount`, and the unchanged `waitingToBeCheckedCount` (field names proposed; Backend owns the contract). The 500-row cap goes; Ranked keeps today's `rankPostings` order and Skipped and All stay newest first then id; bad cursors and bad values are `400 bad_request`, never `500`. Rank stays the global submission order whatever the filter, so filtered lists show gaps. The classifier adds `mobile`, `backend`, `devops_platform` after today's five rules, title-only, all in the last tier; React Native stays senior frontend so no posting changes tier, and a deterministic migration relabels only stored `other` rows with every rank unchanged. The pre-filter skips sales, support, customer, solutions, and field engineer titles and fixes the "hr" match, for new postings only. The web page gets a family multi-select, a 300 ms debounced title search, a result count, "Load more" with id dedupe, a filter-empty state with clear-filters, tab and filter in the URL, nothing saved, accessible at 360 px and 1280 px.
