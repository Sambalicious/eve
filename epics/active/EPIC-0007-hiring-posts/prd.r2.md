# EPIC-0007 Hiring posts: PRD (r2)

## r2 changes

This revision applies owner decisions D10 to D16 (`owner-decisions.md`) and the PRD rows of `architecture.r2.md`, "Downstream revisions required (r2)". Everything not listed here is unchanged from `prd.r1.md`. Phases 1 and 2 keep their scope; the Phase 2 changes only state existing behaviour that QA asked the PRD to name. Phase 3 changes need the matching contract, design, copy and Gherkin revisions before it is built.

Rulings applied:

- **D12, ownership.** Eve is not an application marketplace. Every pasted link, every Job Posting created from one, every Hiring Alert feed and every Hiring post belongs to one Candidate and shows only on that Candidate's dashboard. No operator or other user approves or validates another user's links, feeds or posts.
- **D14, own permitted-use record.** Each Candidate records their own permitted-use check (date and basis) in the Hiring view before adding their own Hiring Alert feeds. Eve registers and reads a Candidate's Hiring Alert feeds, and shows that Candidate's Hiring posts summary, only when that Candidate has their own record. Nobody else's record counts. This replaces D2's shared Operator record for Hiring Alert feeds.
- **D15, EPIC-0005 unchanged.** Stack posts Alert feeds keep the one shared record that only the Operator writes. Moving them onto per-Candidate records is a separate follow-up epic. EPIC-0007 does not depend on it.
- **D16, no copy.** The Operator's existing EPIC-0005 record is not copied into a Hiring feed record. Everyone, the Operator included, records their own check once.
- **D10, hiding rules.** A link pasted through "Check this job" follows EPIC-0006's undated and off-target hiding rules, like any pasted link. A hidden result shows the EPIC-0006 B7 line "Saved, but hidden: {reason}" instead of "Job Posting saved.".
- **D11 and D13, invitee pastes.** Until EPIC-0002 slice D adds per-user spend limits, an invitee's pasted link is saved to their own dashboard and not checked by AI. The paste result shows "Waiting to be checked" right away, never "Checking". When two Candidates paste the same link, each gets their own posting and nothing passes between them; the Operator's is evaluated and the invitee's waits.

Changed:

1. **Context** bullet on EPIC-0002 A1 tenancy: `alert_feed_verification` stays shared for Stack posts only; Hiring Alert feeds use a per-Candidate record (D14).
2. **Goals**, Phase 2 and Phase 3 bullets: hiding rules and invitee waiting (Phase 2); own permitted-use record (Phase 3).
3. **Non-goals**: adds approval or validation of another user's links, feeds or posts (D12), and any change to EPIC-0005's shared record (D15).
4. **Future backlog**: adds "Per-Candidate permitted-use records for Stack posts Alert feeds" (D15).
5. **Target users**: states per-Candidate ownership (D12).
6. **User stories**: story 6 states ownership; new story 11 for recording and updating the permitted-use check.
7. **AC 5.3**: a new posting shows "Saved, but hidden: {reason}" when EPIC-0006 hides it, else "Job Posting saved." with its current status (D10).
8. **AC 5.6**: names the invitee wait and the two-Candidate rule (D11, D13).
9. **AC 5.8** (new): hiding rules for pasted links (D10).
10. **AC 5.9** (new): invitee paste shows "Waiting to be checked" immediately (D13).
11. **AC 5.10** (new): every pasted link and posting is the pasting Candidate's own (D11, D12).
12. **AC 6.3** rewritten: per-Candidate permitted-use record (D14, D16).
13. **AC 6.6** (new): recording and updating the check.
14. **AC 6.5**: adds the permitted-use record to the per-Candidate data list.
15. **AC 7.5**: first empty state is "you have not recorded your permitted-use check", with the record action.
16. **AC 9.1**: the "Hiring posts" part needs the summary Candidate's own record, independent of the shared Stack posts record.
17. **AC 9.2**: the count follows the same gate.
18. **Phase ordering**, Phase 3 bullet: reads per Candidate once each has a record.
19. **Decision 9** replaced by D14. **Decision 12** (new): ownership (D12). **Decision 13** (new): EPIC-0005 left as built (D15). **Decision 14** (new): no copy (D16).
20. **Assumptions**: adds the EPIC-0002 slice D wait and `TenantDatabase.eachCandidate`.
21. **Risks**, "Permitted use is unconfirmed": per Candidate. New risk: "Two verification models".
22. **Open question 1**: recommended answer replaced by D14; marked resolved. New **Open question 7** (resolved, D15) and **8** (resolved, D16).
23. **Orchestrator notes**: Copywriter list names the own-record panel, record and update dialog, and the hidden and waiting result lines.
24. **TL;DR**: Phase 2 and Phase 3 sentences updated.

## r1 changes

This revision answers one Copywriter question (copy-deck.md, Conflicts, key `C-HP-CHECK-HELP-SOLO`) and folds in Architect r1's SA-1 fact. Everything not listed here is unchanged from `prd.md`.

**Ruling.** Yes: `C-HP-CHECK-HELP-SOLO` satisfies AC 1.4 when no hiring search links are on screen. AC 1.4 exists so a Candidate never mistakes what they see for a checked job. With no links on screen there are no search hints to describe, so the search-hint wording would be untrue there. The facts that still apply are that Eve cannot check pay, hours or sponsorship from a post, and that "Check this job" is how Eve checks a real job. `C-HP-CHECK-HELP-SOLO` carries both. Rule: exactly one of `C-HP-HINT` and `C-HP-CHECK-HELP-SOLO` is shown. `C-HP-CHECK-HELP-SOLO` is shown whenever `C-HP-HINT` is not rendered and Phase 2 has shipped: Phase 2 shipped without Phase 1 (owner decision D3), or the AC 3.7 no-family empty state.

Changed:

1. **AC 1.4** reworded to state the ruling: the full statement above the links when links show, and the `C-HP-CHECK-HELP-SOLO` form in "Check this job" when they do not.
2. **AC 2.3**: hiring technology groups are up to 4 terms (`HIRING_SEARCH_GROUP_SIZE`, D4, architecture r1 SA-1), not 8. `buildStackSearchGroups` keeps 8.
3. **AC 3.9**: the 40-term maximum gives 10 groups, not 5.
4. **Goals**, Phase 1 bullet: "a group of up to 8" becomes "a group of up to 4".
5. **Future backlog**, "Hiring links for every target family in email": 45 link rows becomes 90.
6. **Decision 2**: "at most 5" groups becomes at most 10, groups of 4.
7. **Risks**, "Query length": mitigation records the Architect's measurement and the group size of 4.
8. **Open question 4**: marked resolved (D4, architecture r1).
9. **TL;DR**: group size and the AC 1.4 statement updated to match.

Raw idea from the Candidate, 2026-10-24: "I want to see LinkedIn posts for hiring that mention my frameworks and technologies and match my criteria, e.g. 'We're hiring frontend engineer'." The Candidate put all three phases in scope for this epic.

Facts checked on `origin/main` (`c01f56b`) before writing:

- `buildStackSearchGroups` (`packages/contracts/src/stack-search-links.ts`) builds EPIC-0005 links from Frameworks then Technologies in groups of 8. It appends `NOT hiring` (LinkedIn) and `-hiring -job` (Google). The web page and the daily summary both call it.
- EPIC-0002 A1 tenancy is merged: `alert_feed`, `stack_post` and `stack_post_run` are Candidate data under forced RLS, unique per `(candidate_id, …)`. `alert_feed_verification` stays a shared singleton that only the Operator writes (A1 r5 K6). `ALERT_FEED_LIMIT = 10` applies per Candidate. (r2) That shared record governs Stack posts Alert feeds only and is unchanged (D15). Hiring Alert feeds use a per-Candidate record instead (D14, `architecture.r2.md` "Hiring feed verification (r2)").
- (r2) EPIC-0006 is merged on `origin/main` (`6ce2123`, PR #45), with its undated and off-target hiding rules for pasted links. EPIC-0002 D13 keeps an invitee's new pasted posting waiting, unchecked by AI, until slice D.
- `POST /v1/job-postings/links` (`pasteJobLinkRequestSchema`, `{ url }`, max 2,048) runs `checkPastedLink` then `ingestPastedLink`. A known URL returns `created: false` with no network read. A Greenhouse, Lever or Ashby URL is resolved through that system's public API. Any other URL is stored with origin `pasted_link` and no fetch, and the pre-filter then skips it as `unsupported_application_system`. Job pages are never fetched, so a pasted linkedin.com URL causes no request to LinkedIn.
- `job_preferences` (migration `0018`) holds per-Candidate `remoteAccepted`, `relocationAccepted` and `sponsorshipNeededForRelocation`. The Operator's version 1 has all three set to true. Rules do not read these rows until EPIC-0002 slice B1.
- `roleFamilySchema` on `main` has 9 families. EPIC-0006 (branch `epic-0006/role-relevance`, not yet merged) grows it to 13 and adds target Role families and a seniority floor to each Candidate's Job criteria.

### Problem statement

The Candidate looks for hiring announcements on LinkedIn, such as "We're hiring a frontend engineer, React and TypeScript, remote". These posts often appear days before a role reaches an employer board, or never reach one. Today the Candidate has to build those searches by hand, and Eve's Stack posts page (EPIC-0005) excludes them on purpose: its links add `NOT hiring` and `-hiring -job` because hiring posts are noise in a practitioner reading list. Eve already stores everything a good hiring search needs: the Candidate's target Role families (EPIC-0006), Frameworks and Technologies (EPIC-0004 Job criteria), and remote, relocation and sponsorship preferences (EPIC-0002 Job Preferences). Eve still cannot read LinkedIn. LinkedIn's terms restrict automated access, and EPIC-0001 deferred LinkedIn as a Job Source for that reason. This epic adds a separate **Hiring** view next to Stack posts, in three phases that each ship on their own. Phase 1 builds hiring search links from saved data and never fetches them. Phase 2 lets the Candidate paste the application link from a hiring post into the existing pasted-link flow, so every normal check runs. Phase 3 reads the Candidate's Google Alerts feeds for hiring queries into a list kept apart from Stack posts. The practitioner view does not change.

### Goals

- Phase 1: the Hiring view shows LinkedIn content-search links, Google `site:linkedin.com/posts` links and copyable Google Alerts query strings. Each combines hiring phrases, role title phrases from one target Role family, a group of up to 4 Frameworks and Technologies, and eligibility hint terms. The links change on the next page load after any of those settings change. The daily summary carries the same links for one Role family.
- Phase 2: from the Hiring view, the Candidate pastes an application link in one step. It goes through the existing pasted-link flow unchanged, so Eligibility, Match, Role family, keyword and technology checks, EPIC-0006's hiding rules, the Activation Gate and the daily cap all apply as they do today. An invitee's link is saved to their own dashboard and shows "Waiting to be checked" until EPIC-0002 slice D.
- Phase 3: once the Candidate has recorded their own permitted-use check, Eve reads that Candidate's Hiring Alert feeds on the EPIC-0005 schedule and lists the LinkedIn posts they find, newest first, labelled as not checked. These items are never ranked, never become Job Postings or Applications by themselves, and cause no AI call and no spend.
- In every phase Eve makes zero requests to linkedin.com or to Google search, results or redirect pages. Automated tests prove it.
- The Stack posts view, its links, its feeds and its posts behave exactly as before.

### Non-goals

- Any automated access to linkedin.com (posts, jobs, profiles, search, sign-in, the API), any third-party LinkedIn API or scraper, and fetching Google search or results pages.
- AI classification, summaries or scoring of hiring posts, search results or snippets. No paid search API.
- A new evaluation path. A hiring post never becomes a Job Posting except when the Candidate pastes an application link into the existing flow.
- Changes to the practitioner Stack posts view, the daily cap, Activation Gate rules, ranking or Role Preference.
- Saving which Role family the Hiring view shows, editing the role phrase table in the UI, or reading role phrases from the Career Profile.
- (r2, D12) Any approval, review or validation of one user's links, feeds or posts by the Operator or another user. Eve is not an application marketplace.
- (r2, D15) Any change to EPIC-0005's shared, Operator-written Alert feed verification.

### Future backlog

- **Editable role phrases** — Let each Candidate add or remove title phrases per Role family, for example "UI engineer" or "web developer".
  - *Why it was deferred*: It needs a new settings field, validation and storage. The fixed table covers the common titles.
  - *Why it's worth picking up*: Titles vary by company and country. Missing phrases mean missed posts.
  - *Rough prerequisite*: This epic's phrase table, and Job Preferences after EPIC-0002 slice B2.
- **Seniority exclusion terms** — Add `-intern -junior` (Google) and `NOT intern NOT junior` (LinkedIn) when the Candidate's seniority floor hides entry-level roles.
  - *Why it was deferred*: It lengthens queries that may already be near Google's word limit (Open question 4).
  - *Why it's worth picking up*: Hiring posts for junior roles are common noise.
  - *Rough prerequisite*: Measured query limits, and the EPIC-0006 seniority floor on `main`.
- **Link a Hiring post to the posting it produced** — Record that a pasted link came from a Hiring post and show the posting's status on the item.
  - *Why it was deferred*: It adds a column on postings or a join table, and v1 needs to prove the flow is used first.
  - *Why it's worth picking up*: The Candidate sees which hiring posts they already checked.
  - *Rough prerequisite*: Phase 2 and Phase 3, plus usage data.
- **Hide and save on Hiring posts** — Dismiss or save items, with read state.
  - *Why it was deferred*: Same reason as EPIC-0005: the list is short-lived and v1 only shows what arrived.
  - *Why it's worth picking up*: It turns the list into a work queue.
  - *Rough prerequisite*: Phase 3's list.
- **Keyword-based hiring signal on Stack posts** — Mark or move Stack posts whose text reads as hiring (EPIC-0005 backlog "Hiring-post filter").
  - *Why it was deferred*: Keyword rules misfire, and this epic gives hiring posts their own feeds instead.
  - *Why it's worth picking up*: Practitioner feeds still catch some hiring posts.
  - *Rough prerequisite*: A labelled sample from both lists.
- **Hiring links for every target family in email** — Show more than one Role family in the daily summary.
  - *Why it was deferred*: Nine default target families with up to 10 groups each is 90 link rows.
  - *Why it's worth picking up*: The Candidate may search several families daily.
  - *Rough prerequisite*: A compact email layout and Candidate feedback.
- **Other hiring sources** — Alerts for posts on X, Mastodon or company blogs.
  - *Why it was deferred*: Each host widens the allowlist and needs its own permitted-use check.
  - *Why it's worth picking up*: Hiring announcements are not only on LinkedIn.
  - *Rough prerequisite*: Phase 3's feed model.
- **Per-Candidate permitted-use records for Stack posts Alert feeds** (r2, D15) — Move EPIC-0005 Alert feeds off the one Operator-written record so each Candidate records their own, as Hiring Alert feeds do.
  - *Why it was deferred*: It changes EPIC-0005 behaviour and data, and D14 covers Hiring Alert feeds only. It is logged as a separate follow-up epic.
  - *Why it's worth picking up*: Today an invitee's Stack posts Alert feeds depend on the Operator's choice, which conflicts with D12.
  - *Rough prerequisite*: Phase 3's `hiring_feed_verification` table, which could become a shared per-Candidate table with a `list` column.

### Target users

Every Candidate on the installation, each with their own data (EPIC-0002 A1). (r2, D12) Each Candidate's pasted links, Hiring Alert feeds, Hiring posts and permitted-use record are theirs alone and show only on their dashboard; the Operator does not approve or see them. The primary persona is the Operator: a senior frontend and hands-on technical lead engineer in Nigeria, open to remote work or relocation with visa sponsorship, with a stack such as React, TypeScript, Next.js and NestJS. They read LinkedIn on a laptop, follow up personally on promising hiring posts, and want Eve to do what it already does well, which is check a real job against their rules once they find the application link. They accept a few minutes of setup in Google Alerts. They do not want hiring posts mixed into their practitioner reading list.

### User stories

1. As a Candidate, I want Eve to build LinkedIn and Google hiring searches from my target Role families, frameworks, technologies and remote or relocation preferences so that I can open a fresh search for "we're hiring" posts in one click.
2. As a Candidate, I want to switch the Hiring view between my target Role families so that I can search for one kind of role at a time.
3. As a Candidate, I want copyable Google Alerts query strings for those hiring searches so that I can create matching alerts without writing the operators myself.
4. As a Candidate, I want the hiring searches in my daily summary email so that I can open them without visiting the dashboard.
5. As a Candidate, I want the page to tell me plainly that these searches cannot check pay, hours or sponsorship so that I do not mistake a search result for an eligible job.
6. As a Candidate, I want to paste the application link from a hiring post into the Hiring view so that Eve checks that job with my normal rules and handles it like any other pasted link, on my own dashboard only.
7. As a Candidate, I want to register Google Alerts feeds for my hiring queries, kept apart from my Stack posts feeds, so that Eve collects new hiring posts for me on a schedule.
8. As a Candidate, I want a list of the hiring posts those feeds find, clearly marked as not checked, so that I choose which ones to follow up without thinking Eve vetted them.
9. As a Candidate, I want to start "Check this job" from a hiring post by pasting its application link so that following up takes one step.
10. As a Candidate, I want none of this to contact LinkedIn, spend money, use AI or apply to anything by itself so that it stays inside my existing rules and budget.
11. (r2) As a Candidate, I want to record, and later update, my own check that reading Google Alerts feeds is permitted so that my Hiring Alert feeds work without waiting for anyone else.

### Acceptance criteria

Every AC is scoped to the session Candidate unless it says "shared". Phases are listed in build order.

#### Phase 1: Hiring links

**1. Hiring view**

- [ ] 1.1 The Stack posts page gets two views: "Stack posts" (the EPIC-0005 page, unchanged) and "Hiring". The view lives in the page URL (for example `?view=hiring`) and is not saved. With no view parameter, or an unknown value, the page shows "Stack posts". The sidebar entry is unchanged. Labels are the Copywriter's.
- [ ] 1.2 The Hiring view has these sections, in order: "Hiring search links" (Phase 1), "Check this job" (Phase 2, shown once Phase 2 ships), "Hiring Alert feeds" and "Hiring posts" (Phase 3, shown once Phase 3 ships). A phase that has not shipped shows nothing, not a placeholder.
- [ ] 1.3 EPIC-0005 AC 1.2 to 1.4 apply to the Hiring view: signed-in session only, CSRF on every write, toast on success, API error shown and input kept on failure, keyboard operable and labelled controls, announced copy buttons, and every linkedin.com or google.com link opens in a new tab with `rel="noopener noreferrer"`.
- [ ] 1.4 The Hiring view always tells the Candidate, in the Copywriter's words, that Eve cannot check pay, hours or sponsorship from a search or a LinkedIn post. Exactly one of these two forms is shown:
  - **Links on screen** (Phase 1 shipped and at least one hiring group shown): the statement `C-HP-HINT` opens "Hiring search links". It also says these are search hints for LinkedIn and Google and that results will include posts that do not fit. Once Phase 2 has shipped it points to "Check this job" as the way to have Eve check a real job. It is visible without scrolling past the links at 375px and 1280px.
  - **No links on screen** (Phase 2 shipped without Phase 1, per owner decision D3, or the AC 3.7 no-family empty state): `C-HP-CHECK-HELP-SOLO` replaces `C-HP-CHECK-HELP` as the "Check this job" help text. It keeps the pay, hours and sponsorship caveat and the AC 5.1 instruction, and says nothing about search hints, because none are shown.

**2. Inputs to the hiring query**

- [ ] 2.1 **Role title phrases (shared fixed table).** Each Role family maps to a fixed list of quoted phrases in code. The table, keyed by EPIC-0006 family keys (the Architect may rename keys with EPIC-0006, not the phrases):

  | Family (display label) | Phrases |
  |---|---|
  | `senior_frontend` (Frontend) | "frontend engineer", "frontend developer", "front-end engineer" |
  | `technical_lead` (Hands-on technical lead) | "tech lead", "technical lead", "lead engineer" |
  | `fullstack` (Fullstack) | "full stack engineer", "fullstack engineer", "full-stack developer" |
  | `product_engineering` (Product engineering) | "product engineer" |
  | `software_engineering` (Software engineering) | "software engineer", "software developer" |
  | `backend` (Backend) | "backend engineer", "backend developer", "back-end engineer" |
  | `mobile` (Mobile) | "mobile engineer", "iOS engineer", "Android engineer" |
  | `platform_engineering` (Platform engineering) | "platform engineer" |
  | `devops_platform` (DevOps and SRE) | "DevOps engineer", "site reliability engineer", "SRE" |
  | `people_management` (Engineering management) | "engineering manager", "head of engineering" |
  | `data_ml` (Data and ML) | "data engineer", "machine learning engineer", "ML engineer" |
  | `solutions_customer` (Solutions and customer engineering) | "solutions architect", "customer architect" |
  | `other` (Other) | none |

  Phrases carry no seniority word, so "frontend engineer" also finds "Senior Frontend Engineer". No phrase contains a double quote. The table is the same for every Candidate and is not editable in v1.
- [ ] 2.2 **Family choice.** The Hiring view offers the Candidate's target Role families (EPIC-0006 AC-1.5) that have at least one phrase, in EPIC-0006 AC-1.2 display order, as a single choice. The choice lives in the page URL (for example `&family=fullstack`) and is not saved. With no choice, or a choice that is not a current target family with phrases, the view uses the first family in that order. Switching family makes no request to the API beyond the page's normal data load.
- [ ] 2.3 **Technology groups.** Frameworks then Technologies from the Candidate's Job criteria (EPIC-0004; after EPIC-0002 slice B2, the same lists inside Job Preferences), each in saved order and entered form, split in order into groups of up to 4 (`HIRING_SEARCH_GROUP_SIZE`, owner decision D4, architecture r1 SA-1), with the same ordering and splitting rule as `buildStackSearchGroups` (EPIC-0005 AC 2.1 to 2.3), which keeps groups of 8. Each group is labelled by its terms.
- [ ] 2.4 **Hiring phrases (shared, fixed).** `"we're hiring" OR "we are hiring" OR "now hiring" OR "join our team"`, in that order. `NOT hiring`, `-hiring` and `-job` never appear in a hiring query.
- [ ] 2.5 **Eligibility hint terms.** Derived from the Candidate's Job Preferences, in this order: `"remote"` when remote work is accepted; `"relocation"` when relocation is accepted; `"visa sponsorship"` when relocation is accepted and sponsorship is needed for relocation. For the Operator's current values this gives all three. A Candidate with no Job Preferences yet (an unfinished Onboarding) gets no hint terms. The hint terms only narrow the search. They are never treated as an Eligibility result.
- [ ] 2.6 Pay floor, hours, excluded relocation countries, excluded industries, employment types and the seniority floor add no terms in v1 (seniority terms are backlog).

**3. Hiring query and links (build, never fetch)**

- [ ] 3.1 A pure function in `packages/contracts/src/stack-search-links.ts`, next to `buildStackSearchGroups`, builds the hiring groups from: the chosen family's phrases, Frameworks, Technologies, and the hint terms. It reuses the existing grouping, quoting and percent-encoding. `buildStackSearchGroups` and its output do not change. The page and the daily summary call this one function, so their hiring links are equal for the same inputs.
- [ ] 3.2 Each clause is quoted terms joined with ` OR ` inside parentheses. A hiring group's expression is, in order: the hiring clause (AC 2.4), the role clause (AC 2.1), the technology clause (AC 2.3), and the hint clause (AC 2.5). A clause with no terms is left out. For LinkedIn the clauses are joined with ` AND `. For Google and Google Alerts they are joined with a space.
- [ ] 3.3 When both technology lists are empty, the view shows exactly one hiring group with no technology clause, labelled in the Copywriter's words (for example "Any technology"), and a note linking to Settings Job criteria.
- [ ] 3.4 **LinkedIn content search.** Base `https://www.linkedin.com/search/results/content/`, `keywords` = the LinkedIn expression, `sortBy` = `"date_posted"`, `datePosted` = `"past-week"`, every value percent-encoded (EPIC-0005 AC 2.4 form). Example before encoding: `keywords=("we're hiring" OR "we are hiring" OR "now hiring" OR "join our team") AND ("frontend engineer" OR "frontend developer" OR "front-end engineer") AND ("React" OR "TypeScript") AND ("remote" OR "relocation" OR "visa sponsorship")`.
- [ ] 3.5 **Google search.** One link per group: base `https://www.google.com/search`, `q` = `site:linkedin.com/posts ` followed by the Google expression, `tbs=qdr:w`, percent-encoded. There is no `/pulse` link for hiring.
- [ ] 3.6 **Google Alerts query string.** One plain-text string per group, equal to the AC 3.5 `q` value, with a copy button. The view links to `https://www.google.com/alerts` with the EPIC-0005 AC 2.6 instruction, reworded by the Copywriter to name Hiring Alert feeds once Phase 3 ships.
- [ ] 3.7 When the Candidate has no target family with phrases (for example only Other is targeted), the section shows an empty state that explains why and links to Settings Role families. No links and no query strings are shown.
- [ ] 3.8 Links are built from the settings stored when the page loads or the email renders. After a save of Job criteria, target families or Job Preferences, the next load and the next daily summary use the new values. Changing settings never changes registered Hiring Alert feeds or stored Hiring posts.
- [ ] 3.9 Building hiring links makes no network request, no AI call, and writes nothing to the database. A unit test covers the AC 3.4 example, an empty technology list, a remote-only Candidate, a Candidate with no Job Preferences, terms such as `C#`, `C++` and `CI/CD`, and the 40-term maximum (10 groups of 4).

**4. Hiring links in the daily summary**

- [ ] 4.1 The daily summary's existing "Stack posts" section gains a "Hiring search links" part after its search links, with no new email kind and no new schedule. It shows the links for one family, the first in AC 2.2 order (the summary has no page URL to choose another), and names that family. Each group shows its LinkedIn link and its Google link. Query strings are not shown in email. A link to the Hiring view follows for other families.
- [ ] 4.2 When AC 3.7 applies, the part shows that explanation instead of links. The part follows the same per-Candidate rules as the rest of the summary (EPIC-0002 slice F decides when non-Operator Candidates receive it).

#### Phase 2: Check this job

**5. Pasting an application link from the Hiring view**

- [ ] 5.1 The "Check this job" section has one URL field and one submit button. It explains, in the Copywriter's words, to paste the employer's application link from the hiring post, not the LinkedIn post link, and that Eve checks the job with the Candidate's normal rules.
- [ ] 5.2 Submitting sends `POST /v1/job-postings/links` with `{ url }` exactly as the existing paste form does (`pasteJobLinkRequestSchema`, CSRF header). No new endpoint, request field, origin value or evaluation path is added. The stored posting has origin `pasted_link`.
- [ ] 5.3 Every existing outcome of that endpoint is shown with the existing messages and behaviour: empty link (`job_link_empty`) and invalid link (`job_link_invalid`) as field errors; `created: false` as an already-stored posting; a new posting with its current status, or (r2, D10) the EPIC-0006 B7 line "Saved, but hidden: {reason}" instead of "Job Posting saved." when EPIC-0006 hides it. Each success links to the posting's detail page. The input is kept on failure and cleared on success.
- [ ] 5.4 Hosts that are not Greenhouse, Lever or Ashby behave exactly as they do today when pasted: stored with no fetch and skipped as `unsupported_application_system`, shown with the existing copy and Manual Application route.
- [ ] 5.5 When the trimmed URL's host is `linkedin.com` or a subdomain of it, the view shows a warning before sending, in the Copywriter's words: Eve cannot read LinkedIn, so this link will be saved as not supported; paste the employer's application link if the post has one. The Candidate can send it anyway. The warning is client-side only. The API behaviour is unchanged (AC 5.4).
- [ ] 5.6 Pasting from the Hiring view behaves the same as pasting anywhere else for: the global pause and cost-ceiling pause (CONTEXT.md, "Links pasted during a global pause…"), duplicate prevention, same-company review, the daily cap, the Activation Gate and its samples, spend and the spend ceilings, and any per-Candidate guard on `main` at build time (r2: EPIC-0002 D13's invitee wait, AC 5.9, and the two-Candidate rule, AC 5.10). An automated test pastes the same URL through both forms and compares the stored result.
- [ ] 5.7 A pasted linkedin.com URL causes no outbound request to any linkedin.com host. A test asserts it.
- [ ] 5.8 (r2, D10) A link pasted through "Check this job" follows EPIC-0006's undated and off-target hiding rules exactly as the existing paste form does. No Hiring-view exception is added. When the new posting is hidden, the section shows "Saved, but hidden: {reason}" with the link to the posting's detail page, and not "Job Posting saved.". A link from a host Eve does not fetch (for example linkedin.com) has no posted date, so it shows the "no posted date" reason.
- [ ] 5.9 (r2, D13) Until EPIC-0002 slice D ships per-user spend limits, an invitee's new pasted posting is stored and returned as `waiting_to_be_checked` and is not checked by AI. The result line shows "Waiting to be checked" at once, never "Checking". The Operator's pasted postings are evaluated as today.
- [ ] 5.10 (r2, D11, D12) A pasted link and the posting it creates belong to the pasting Candidate and show only on their dashboard. When two Candidates paste the same URL, each gets their own posting row, `created` is decided per Candidate, and neither sees, changes or is told about the other's row. No operator or other user approves or validates it.

#### Phase 3: Hiring Alert feeds

**6. Registration and reading**

- [ ] 6.1 The "Hiring Alert feeds" section registers Google Alerts RSS feeds the Candidate made from the hiring query strings. Hiring Alert feeds are stored and listed separately from EPIC-0005 Alert feeds: they never appear under Stack posts, and Stack posts Alert feeds never appear here. A feed URL may be registered in one list or the other for a Candidate, not both; a URL already registered in the other list is refused with a message that names that list.
- [ ] 6.2 **Cap.** Each Candidate can register up to 10 Hiring Alert feeds, separate from the 10 Alert feeds EPIC-0005 allows. An 11th is refused with a message that names the limit of 10.
- [ ] 6.3 **Verification (r2, D14, D16).** Each Candidate has their own permitted-use record for Hiring Alert feeds: the date they checked and the basis, with the same field rules as the EPIC-0005 record (EPIC-0005 AC 3.2 to 3.4: both required, no future date in WAT, basis 1 to 500 characters). Eve registers a Hiring Alert feed for a Candidate only when that Candidate has their own record; without it registration is refused with the EPIC-0005 AC 3.3 refusal, before the limit, duplicate and other-list checks. Each scheduled read covers a Candidate's Hiring Alert feeds only when that Candidate has their own record. No other record counts: not another Candidate's Hiring record, and not the shared EPIC-0005 Alert feed record, which stays Operator-written and governs Stack posts only (D15). No record is created or copied for anyone, the Operator included (D16). Until the Candidate records it, the section explains, in the Copywriter's words, that they have not yet recorded their own check, and offers the AC 6.6 action. The copy never says or implies that the Operator or anyone else confirms, approves or validates the Candidate's feeds (D12).
- [ ] 6.4 EPIC-0005 feed rules apply unchanged to Hiring Alert feeds: the URL pattern and length (AC 4.2), the optional label of up to 60 characters (AC 4.1), duplicate refusal within the list (AC 4.3), one registration fetch with the same failure reasons (AC 4.4), the fixed read times 02:00, 08:00, 14:00 and 20:00 WAT with one GET per feed per run (AC 4.5), per-feed status and failure display (AC 4.6), bounded retries (AC 4.7), removal (AC 4.8), the path-restricted allowlist, no redirects followed, timeout and size cap (AC 6.1 to 6.3), the global pause rule for scheduled reads and registration (AC 6.6), and URL privacy and masking (AC 7.4).
- [ ] 6.5 Hiring Alert feeds, Hiring posts, their read runs and (r2) each Candidate's Hiring feed permitted-use record are Candidate data under the same RLS as `alert_feed` and `stack_post` (EPIC-0002 A1). A Candidate never sees, reads, counts, changes or removes another Candidate's Hiring Alert feeds, Hiring posts or permitted-use record. One Candidate's record never enables another Candidate's registration or reads.
- [ ] 6.6 **Record and update the check (r2, D14).** Every Candidate, with no role check, can record their own permitted-use check from the "Hiring Alert feeds" section: a "Record" action when they have none, and an "Update" action showing the recorded date when they have one. The dialog takes the date and the basis, pre-fills both when updating, shows every field error at once and keeps the input on failure, and shows a toast on success. Saving replaces the Candidate's earlier record (the last successful save wins), needs CSRF, is allowed during the global pause and the cost-ceiling pause, makes no outbound request, calls no AI and spends nothing. There is no delete. The basis is shown only to its author and is never logged. Recording the Hiring check never changes the shared EPIC-0005 record, and the EPIC-0005 record action on Stack posts is unchanged.

**7. Hiring posts: what is kept and shown**

- [ ] 7.1 EPIC-0005 AC 5.1 to 5.5 and 5.7 apply: target read from the `google.com/url` `url` parameter without a request; only `https` targets on `linkedin.com` or a subdomain with a path starting `/posts/` or `/pulse/` are kept; canonical URL; the same stored fields; plain-text title and snippet with the same caps; the same published-date fallback. De-duplication is by canonical URL within the Candidate's Hiring posts only. The same LinkedIn URL may exist as a Stack post and as a Hiring post.
- [ ] 7.2 Matched technologies are computed as in EPIC-0005 AC 5.6 and fixed at first store. They are shown for reading only and never order, score or filter the list.
- [ ] 7.3 Retention: after each read run, Eve deletes the Candidate's Hiring posts first seen more than 90 days ago, then the oldest beyond the newest 2,000. Hiring post retention never deletes Stack posts, and Stack post retention never deletes Hiring posts.
- [ ] 7.4 The "Hiring posts" list shows items newest first by published date, ties by first-seen time, 50 per page with next and previous controls. Each row shows the title as a link to the canonical URL, the date in WAT, the matched technologies, a 2-line snippet (also at 375px), the source feed label, and a "not checked" label in the Copywriter's words. That label must not reuse EPIC-0006's "Not checked yet" posting status wording, because a Hiring post is not a posting.
- [ ] 7.5 Empty states in the Copywriter's words, exactly one shown: (r2) the Candidate has not recorded their own permitted-use check (points to the AC 6.6 action, names no other person); recorded but no Hiring Alert feeds (points to AC 3.6); feeds registered but no Hiring posts yet.

**8. Check this job from a Hiring post**

- [ ] 8.1 Each Hiring post row has a "Check this job" control. It opens a URL field for that row, empty. Eve never fills it with the LinkedIn URL and never fetches the post to find a link.
- [ ] 8.2 Submitting follows AC 5.2 to 5.7 exactly. Nothing about the Hiring post changes, and no link between the Hiring post and the resulting posting is stored (backlog).

**9. Hiring posts in the daily summary**

- [ ] 9.1 (r2, D14) When the summary Candidate has their own Hiring feed permitted-use record, the daily summary's "Stack posts" section gains a "Hiring posts" part after the AC 4.1 part: up to 10 new Hiring posts, newest first, each with title as link, date, matched technologies and the "not checked" label, no snippet; a remaining-count line with a link to the Hiring view when more than 10 are new; and every Hiring Alert feed whose last read failed, with label and reason. "New" uses the same boundary as EPIC-0005 AC 8.2. Titles are escaped and capped as untrusted text (EPIC-0005 AC 8.4). Without that Candidate's own record the part is left out. The shared EPIC-0005 record neither adds nor removes this part, and it still governs the Stack posts parts as before (D15). Another Candidate's record has no effect.
- [ ] 9.2 The plain-text summary line adds the count of new Hiring posts, separate from the count of new Stack posts, under the same gate as AC 9.1.

**10. Separation and limits (all phases)**

- [ ] 10.1 A Hiring post never becomes a Job Posting, Job Source, Application or Activation Gate sample, never counts toward the daily cap, and is never ranked. No discovery, evaluation, ranking or submission code reads Hiring posts or Hiring Alert feeds. The only route from a hiring post to a Job Posting is the Candidate pasting a link (AC 5, AC 8).
- [ ] 10.2 Phases 1 and 3 make no AI call and record no spend. A cost-ceiling pause does not stop them. Phase 2 spends only what the existing pasted-link evaluation spends, under the existing ceilings.
- [ ] 10.3 Eve never requests any linkedin.com URL or any Google search, results or redirect page. An automated test asserts that across page load, link building, pasting from the Hiring view, Hiring Alert feed registration, scheduled reads and the daily summary, the only outbound hosts are the allowlist, the existing ATS public APIs (Phase 2 only, as today) and the existing notification sender.
- [ ] 10.4 EPIC-0005's existing tests for Stack posts, and the existing tests for discovery, ranking, submission and notifications, pass unchanged apart from the daily summary additions in AC 4 and AC 9.
- [ ] 10.5 Tests use fixtures and stubs only: no live Google, LinkedIn, ATS, Gmail or Anthropic calls.

### Phase ordering and slicing

- **Phase 1 (Hiring links)**: AC 1 to 4. Ships alone. Depends on EPIC-0006 being merged (target Role families and the 13 family keys). No migration.
- **Phase 2 (Check this job)**: AC 5. Ships alone after Phase 1, or before it if the Hiring view frame (AC 1.1 to 1.3) ships with it. Front-end only, plus tests. No contract change.
- **Phase 3 (Hiring Alert feeds)**: AC 6 to 9. Ships last. Needs a migration and contract additions. It can be built and merged with ingestion idle. (r2) It reads a Candidate's Hiring Alert feeds only after that Candidate records their own permitted-use check (AC 6.3, D14); until someone records one, it reads nothing. Needs the r2 contract, design, copy and Gherkin revisions first.
- AC 10 applies to every phase.

### Decisions made

1. **Separate view, practitioner view untouched.** EPIC-0005 treats hiring posts as noise in a reading list. Mixing them in would reverse that. A separate view lets both stay true.
2. **One Role family per query, chosen in the URL.** Nine default target families with up to 3 phrases each would make one `OR` clause of about 25 phrases, past what LinkedIn and Google handle. One family keeps the number of groups bounded (at most 10, at 4 technologies per group, D4) and the choice costs nothing to change.
3. **Fixed phrase table, no seniority word.** "frontend engineer" already matches "Senior Frontend Engineer". A fixed table needs no settings, storage or validation.
4. **Eligibility hints as one `OR` clause.** Requiring all of "remote", "relocation" and "visa sponsorship" would miss most posts. Any one of them is a useful narrowing. Pay and hours have no reliable search words, so the page says Eve cannot check them.
5. **Posts only, no `/pulse` for hiring searches.** Hiring announcements are posts. Articles add length and little signal. Phase 3 still keeps `/pulse/` targets because the EPIC-0005 target rule is reused unchanged.
6. **Reuse the paste endpoint as is.** It already handles known links, ATS lookups, unsupported hosts, pauses, the cap and the Activation Gate. A second path would drift from it.
7. **LinkedIn URL warning, not refusal.** The server already stores such a link safely with no fetch. Refusing only in this view would make two paste forms disagree.
8. **Own cap of 10 Hiring Alert feeds.** Sharing EPIC-0005's 10 would make a Candidate drop practitioner feeds to add hiring ones. At most 20 feeds per Candidate at 4 reads a day is 80 GETs a day, on the same restricted allowlist. The Candidate or Operator can overturn this (Open question 2).
9. ~~One verification record for both kinds.~~ **Replaced (r2, D14): each Candidate records their own check for Hiring Alert feeds.** Each Candidate decides for themselves whether reading their own feeds is permitted, so their Hiring feeds never wait on, or depend on, another user's choice (D12). The record uses the EPIC-0005 shape (date and basis) so the same rules and dialog apply.
10. **A URL in one feed list only.** Reading the same feed into both lists would duplicate every item and double the reads.
11. **Email shows one family.** The summary has no page state. The first target family in display order is the Candidate's most preferred kind of role.
12. **(r2, D12) Everything is the Candidate's own.** Pasted links, the postings they create, Hiring Alert feeds, Hiring posts and the permitted-use record belong to one Candidate and show only on their dashboard. Eve is not an application marketplace, and no operator validates anything.
13. **(r2, D15) EPIC-0005 stays as built.** Its shared, Operator-written Alert feed record is unchanged; moving it to per-Candidate records is a follow-up epic (Future backlog). EPIC-0007 does not depend on that work.
14. **(r2, D16) No copy of the Operator's record.** The migration creates no Hiring record from the EPIC-0005 record. The Operator records their Hiring check once in the Hiring view, like everyone else.

### Proposed glossary terms

The orchestrator owns the CONTEXT.md edit. This PRD does not change CONTEXT.md.

- **Hiring post**: A LinkedIn post or article, found through a Hiring Alert feed, that Eve lists because it may announce a role. Eve has not checked it against any rule. It is never a Job Posting, never ranked, and never enters Applications, the Activation Gate or the daily cap. _Avoid_: Lead, job post, Stack post (for this kind).
- **Hiring Alert feed**: A Google Alerts RSS feed the Candidate created from a hiring query and registered so Eve can list Hiring posts. It is not a Job Source and is listed apart from Alert feeds. _Avoid_: hiring feed, Job Source.
- Amend **Alert feed** so it no longer implies it is the only kind of Google Alerts feed: "registered so the assistant can list Stack posts" stays, and the note on Hiring Alert feeds sits beside it.

### Assumptions

- EPIC-0006 merges before Phase 1 starts, so target Role families and 13 family keys exist on each Candidate's Job criteria. If EPIC-0002 slice B2 has folded Job criteria into Job Preferences by then, the same values are read from there.
- Job Preferences rows exist for the Operator and for every invitee who finished Onboarding step 3 (EPIC-0002), and they hold remote, relocation and sponsorship-need values.
- LinkedIn content search accepts `AND`, `OR`, quotes and parentheses in `keywords`, as EPIC-0005's links already rely on for `OR` and `NOT`.
- Google Alerts honour `site:` with a path and several space-joined clauses, as EPIC-0005 Open question 3 assumes. If not, AC 7.1 still drops every item that is not a LinkedIn post or article.
- Hiring feed volume is similar to Stack post feeds: at most about 20 entries per feed per read.
- The existing paste form and the Hiring view's paste field can share one client component.
- (r2) EPIC-0002 slice D has not shipped when Phase 2 ships, so invitee pastes are stored as `waiting_to_be_checked` (D13). When slice D ships, AC 5.9 stops applying and invitee pastes are evaluated like the Operator's, with no Hiring-view change.
- (r2) The scheduled read can run once per active Candidate in that Candidate's scope (`TenantDatabase.eachCandidate`, architecture r2), sequentially, within the 6-hour gap between reads.

### Risks

- **Query length.** Four hiring phrases, three role phrases, eight technologies and three hint terms with `OR` operators may pass Google's 32-word query limit, so Google ignores the last clause. *Mitigation*: the hint clause is last, so it is the first to be dropped. The Architect measured 8 technologies over the limit, so hiring links use groups of 4 (D4, architecture r1 SA-1).
- **Apostrophe forms.** Posts often use a curly apostrophe ("we’re hiring"). If LinkedIn or Google do not fold it, the straight form misses some posts. *Mitigation*: "we are hiring", "now hiring" and "join our team" still match; adding the curly form is a one-line change.
- **Permitted use is unconfirmed.** Same as EPIC-0005: if Google's terms forbid automated reading of Alerts feeds, Phase 3 cannot be used. (r2) Each Candidate makes that check for their own feeds. *Mitigation*: Phases 1 and 2 need no record; Eve reads no Hiring Alert feed of a Candidate who has not recorded their own check (AC 6.3).
- **(r2) Two verification models.** Stack posts Alert feeds use one Operator-written record while Hiring Alert feeds use per-Candidate records, so an invitee may have working Hiring feeds while their Stack posts feeds wait on the Operator. *Mitigation*: Hiring copy never mentions the shared record or the Operator (AC 6.3); the follow-up epic aligns EPIC-0005 (D15, Future backlog).
- **False sense of vetting.** A Candidate may read a hiring post as an eligible job. *Mitigation*: AC 1.4 and the "not checked" label (AC 7.4); only Phase 2 checks anything, through the normal rules.
- **LinkedIn links pasted by mistake.** A Candidate pastes the post URL instead of the application link and gets an unsupported posting. *Mitigation*: AC 5.5 warning; the result is harmless and visible.
- **EPIC-0006 slips.** Phase 1 cannot read target families without it. *Mitigation*: Phase 2 can ship first with the view frame (see Phase ordering).

### Open questions

1. **Is automated reading of Google Alerts RSS feeds permitted?** *Blocking for enabling Phase 3 ingestion; non-blocking for building it.* Same question as EPIC-0005 Open question 1. *Resolved (r2, D14; supersedes D2's shared record).* Each Candidate reviews Google's terms and records their own permitted-use check in the Hiring view (AC 6.3, AC 6.6). It covers only that Candidate's Hiring Alert feeds. The shared EPIC-0005 record still covers Stack posts Alert feeds (D15). Phase 3 is built and tested with fixtures and reads no Candidate's feeds until that Candidate records their check.
2. **Do Hiring Alert feeds share EPIC-0005's 10-feed limit or get their own?** *Non-blocking; decided in this PRD (AC 6.2), owner may overturn.* *Recommended answer*: their own limit of 10 per Candidate.
3. **Which Role family does the daily summary show?** *Non-blocking.* *Recommended answer*: the first target family in display order (AC 4.1). Showing every family is backlog.
4. **Do the hiring queries fit LinkedIn and Google length limits at 8 technologies per group?** *Resolved (D4, architecture r1 SA-1).* The Google query passes 32 words at 8, so hiring links use groups of 4 technologies, keeping the clause order of AC 3.2. 40 terms give 10 groups. `buildStackSearchGroups` keeps 8.
5. **Does Phase 1 wait for EPIC-0006 to merge?** *Blocking for Phase 1 start only.* *Recommended answer*: yes. Building against the 9-family schema would mean redoing the phrase table and the family choice. If EPIC-0006 is delayed, ship Phase 2 first.
6. **Should "Check this job" refuse linkedin.com URLs instead of warning?** *Non-blocking.* *Recommended answer*: warn and allow (AC 5.5), so both paste forms reach the same server result.
7. **(r2) Should EPIC-0005 Stack posts Alert feeds move to per-Candidate records too?** *Resolved provisionally (D15); owner may overturn.* No change in this epic; logged as a follow-up epic. EPIC-0007 does not depend on it.
8. **(r2) Should the Operator's existing EPIC-0005 record be copied into their Hiring feed record?** *Resolved provisionally (D16); owner may overturn.* No. Everyone, the Operator included, records their own check once.

### Orchestrator notes

- **Copywriter runs: yes.** New user-visible strings: view labels, the search-hint statement (AC 1.4), family choice label, "Any technology" group label, empty states (AC 3.7, 7.5), the "Check this job" help and LinkedIn warning (AC 5.1, 5.5), the "not checked" label (AC 7.4), (r2) the "you have not recorded your check" panel, the Record and Update actions, the dialog title, help, success toast and error text (AC 6.3, 6.6), none of which may name the Operator or a shared record, (r2) the hidden and waiting result lines already exist (AC 5.8, 5.9: reuse EPIC-0006 B7 and the posting status wording), the Hiring Alerts instruction (AC 3.6) and the email parts (AC 4, 9).
- **Public routes changed: no.** The Hiring view is inside the signed-in dashboard. SEO skips.
- **Enabled roles**: defaults only. Growth, Data Analyst, Pentester and Release Manager are not requested.
- **Phasing**: three slices, each shippable alone; Phase 3 last (see Phase ordering and slicing).

### Cost reporting

Mode: `reporting_only`. Whole-feature estimate: **Estimate unavailable**. No model pricing or token telemetry is available in this environment, and earlier epics recorded no actual costs to calibrate against. Run cost of the shipped feature: zero spend for Phases 1 and 3 by design (AC 10.2); Phase 2 spends what any pasted-link evaluation spends today, under the existing ceilings.

### TL;DR for downstream agents

EPIC-0007 adds a "Hiring" view to the EPIC-0005 Stack posts page (URL state `?view=hiring`; the practitioner view is unchanged) so each Candidate can find LinkedIn hiring announcements that fit their saved settings, in three phases that ship separately. Phase 1 builds links and never fetches them: a pure function beside `buildStackSearchGroups` in `packages/contracts/src/stack-search-links.ts` combines a fixed hiring clause (`"we're hiring" OR "we are hiring" OR "now hiring" OR "join our team"`), the phrases of one target Role family from a fixed table (chosen in the page URL, default the first target family in EPIC-0006 display order), Frameworks then Technologies in groups of up to 4 (10 groups at the 40-term maximum), and hint terms from Job Preferences (`"remote"`, `"relocation"`, `"visa sponsorship"`). It produces, per group, a LinkedIn content-search link (`AND`-joined, past week, newest first), a Google `site:linkedin.com/posts` link (`tbs=qdr:w`) and a copyable Google Alerts string, with no `NOT hiring` or `-hiring -job`. The page says these are hints that cannot check pay, hours or sponsorship; when no links are on screen (Phase 2 alone, or no family with phrases), "Check this job" carries that caveat instead (`C-HP-CHECK-HELP-SOLO`), and the daily summary shows the links for one family. Phase 2 adds a "Check this job" field that posts to the existing `POST /v1/job-postings/links` unchanged (origin `pasted_link`), so every rule, pause, cap and Activation Gate behaviour applies; a linkedin.com URL gets a client-side warning and is otherwise handled as today (stored, no fetch, `unsupported_application_system`). (r2) EPIC-0006 hiding rules apply ("Saved, but hidden: {reason}"), an invitee's paste shows "Waiting to be checked" at once until EPIC-0002 slice D, and every pasted link and posting is the pasting Candidate's own; nobody validates another user's links (D10 to D13). Phase 3 adds per-Candidate Hiring Alert feeds (own limit of 10, listed apart from Alert feeds, all EPIC-0005 feed rules), gated by (r2, D14) each Candidate's own permitted-use record (date and basis), which every Candidate records and updates in the Hiring view; registration, reads and the Hiring posts summary for a Candidate need that Candidate's own record, the Operator's record is not copied (D16), and EPIC-0005's shared Operator-written record is unchanged and governs Stack posts only (D15, follow-up epic). It also adds a "Hiring posts" list labelled not checked, never ranked, never turned into Job Postings or Applications, with no AI call or spend; each row offers "Check this job" only through a link the Candidate pastes. Eve never requests linkedin.com or Google search pages, which tests assert. Phase 1 waits for EPIC-0006 to merge, and Phase 3 reads a Candidate's Hiring Alert feeds only after that Candidate records their own permitted-use check.
