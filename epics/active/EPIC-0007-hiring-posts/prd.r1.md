# EPIC-0007 Hiring posts: PRD (r1)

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
- EPIC-0002 A1 tenancy is merged: `alert_feed`, `stack_post` and `stack_post_run` are Candidate data under forced RLS, unique per `(candidate_id, …)`. `alert_feed_verification` stays a shared singleton that only the Operator writes (A1 r5 K6). `ALERT_FEED_LIMIT = 10` applies per Candidate.
- `POST /v1/job-postings/links` (`pasteJobLinkRequestSchema`, `{ url }`, max 2,048) runs `checkPastedLink` then `ingestPastedLink`. A known URL returns `created: false` with no network read. A Greenhouse, Lever or Ashby URL is resolved through that system's public API. Any other URL is stored with origin `pasted_link` and no fetch, and the pre-filter then skips it as `unsupported_application_system`. Job pages are never fetched, so a pasted linkedin.com URL causes no request to LinkedIn.
- `job_preferences` (migration `0018`) holds per-Candidate `remoteAccepted`, `relocationAccepted` and `sponsorshipNeededForRelocation`. The Operator's version 1 has all three set to true. Rules do not read these rows until EPIC-0002 slice B1.
- `roleFamilySchema` on `main` has 9 families. EPIC-0006 (branch `epic-0006/role-relevance`, not yet merged) grows it to 13 and adds target Role families and a seniority floor to each Candidate's Job criteria.

### Problem statement

The Candidate looks for hiring announcements on LinkedIn, such as "We're hiring a frontend engineer, React and TypeScript, remote". These posts often appear days before a role reaches an employer board, or never reach one. Today the Candidate has to build those searches by hand, and Eve's Stack posts page (EPIC-0005) excludes them on purpose: its links add `NOT hiring` and `-hiring -job` because hiring posts are noise in a practitioner reading list. Eve already stores everything a good hiring search needs: the Candidate's target Role families (EPIC-0006), Frameworks and Technologies (EPIC-0004 Job criteria), and remote, relocation and sponsorship preferences (EPIC-0002 Job Preferences). Eve still cannot read LinkedIn. LinkedIn's terms restrict automated access, and EPIC-0001 deferred LinkedIn as a Job Source for that reason. This epic adds a separate **Hiring** view next to Stack posts, in three phases that each ship on their own. Phase 1 builds hiring search links from saved data and never fetches them. Phase 2 lets the Candidate paste the application link from a hiring post into the existing pasted-link flow, so every normal check runs. Phase 3 reads the Candidate's Google Alerts feeds for hiring queries into a list kept apart from Stack posts. The practitioner view does not change.

### Goals

- Phase 1: the Hiring view shows LinkedIn content-search links, Google `site:linkedin.com/posts` links and copyable Google Alerts query strings. Each combines hiring phrases, role title phrases from one target Role family, a group of up to 4 Frameworks and Technologies, and eligibility hint terms. The links change on the next page load after any of those settings change. The daily summary carries the same links for one Role family.
- Phase 2: from the Hiring view, the Candidate pastes an application link in one step. It goes through the existing pasted-link flow unchanged, so Eligibility, Match, Role family, keyword and technology checks, the Activation Gate and the daily cap all apply as they do today.
- Phase 3: once permitted use is verified, Eve reads the Candidate's Hiring Alert feeds on the EPIC-0005 schedule and lists the LinkedIn posts they find, newest first, labelled as not checked. These items are never ranked, never become Job Postings or Applications by themselves, and cause no AI call and no spend.
- In every phase Eve makes zero requests to linkedin.com or to Google search, results or redirect pages. Automated tests prove it.
- The Stack posts view, its links, its feeds and its posts behave exactly as before.

### Non-goals

- Any automated access to linkedin.com (posts, jobs, profiles, search, sign-in, the API), any third-party LinkedIn API or scraper, and fetching Google search or results pages.
- AI classification, summaries or scoring of hiring posts, search results or snippets. No paid search API.
- A new evaluation path. A hiring post never becomes a Job Posting except when the Candidate pastes an application link into the existing flow.
- Changes to the practitioner Stack posts view, the daily cap, Activation Gate rules, ranking or Role Preference.
- Saving which Role family the Hiring view shows, editing the role phrase table in the UI, or reading role phrases from the Career Profile.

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

### Target users

Every Candidate on the installation, each with their own data (EPIC-0002 A1). The primary persona is the Operator: a senior frontend and hands-on technical lead engineer in Nigeria, open to remote work or relocation with visa sponsorship, with a stack such as React, TypeScript, Next.js and NestJS. They read LinkedIn on a laptop, follow up personally on promising hiring posts, and want Eve to do what it already does well, which is check a real job against their rules once they find the application link. They accept a few minutes of setup in Google Alerts. They do not want hiring posts mixed into their practitioner reading list.

### User stories

1. As a Candidate, I want Eve to build LinkedIn and Google hiring searches from my target Role families, frameworks, technologies and remote or relocation preferences so that I can open a fresh search for "we're hiring" posts in one click.
2. As a Candidate, I want to switch the Hiring view between my target Role families so that I can search for one kind of role at a time.
3. As a Candidate, I want copyable Google Alerts query strings for those hiring searches so that I can create matching alerts without writing the operators myself.
4. As a Candidate, I want the hiring searches in my daily summary email so that I can open them without visiting the dashboard.
5. As a Candidate, I want the page to tell me plainly that these searches cannot check pay, hours or sponsorship so that I do not mistake a search result for an eligible job.
6. As a Candidate, I want to paste the application link from a hiring post into the Hiring view so that Eve checks that job with my normal rules and handles it like any other pasted link.
7. As a Candidate, I want to register Google Alerts feeds for my hiring queries, kept apart from my Stack posts feeds, so that Eve collects new hiring posts for me on a schedule.
8. As a Candidate, I want a list of the hiring posts those feeds find, clearly marked as not checked, so that I choose which ones to follow up without thinking Eve vetted them.
9. As a Candidate, I want to start "Check this job" from a hiring post by pasting its application link so that following up takes one step.
10. As a Candidate, I want none of this to contact LinkedIn, spend money, use AI or apply to anything by itself so that it stays inside my existing rules and budget.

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
- [ ] 5.3 Every existing outcome of that endpoint is shown with the existing messages and behaviour: empty link (`job_link_empty`) and invalid link (`job_link_invalid`) as field errors; `created: false` as an already-stored posting; a new posting with its current status. Each success links to the posting's detail page. The input is kept on failure and cleared on success.
- [ ] 5.4 Hosts that are not Greenhouse, Lever or Ashby behave exactly as they do today when pasted: stored with no fetch and skipped as `unsupported_application_system`, shown with the existing copy and Manual Application route.
- [ ] 5.5 When the trimmed URL's host is `linkedin.com` or a subdomain of it, the view shows a warning before sending, in the Copywriter's words: Eve cannot read LinkedIn, so this link will be saved as not supported; paste the employer's application link if the post has one. The Candidate can send it anyway. The warning is client-side only. The API behaviour is unchanged (AC 5.4).
- [ ] 5.6 Pasting from the Hiring view behaves the same as pasting anywhere else for: the global pause and cost-ceiling pause (CONTEXT.md, "Links pasted during a global pause…"), duplicate prevention, same-company review, the daily cap, the Activation Gate and its samples, spend and the spend ceilings, and any per-Candidate guard on `main` at build time (for example EPIC-0006's non-Operator paste wait). An automated test pastes the same URL through both forms and compares the stored result.
- [ ] 5.7 A pasted linkedin.com URL causes no outbound request to any linkedin.com host. A test asserts it.

#### Phase 3: Hiring Alert feeds

**6. Registration and reading**

- [ ] 6.1 The "Hiring Alert feeds" section registers Google Alerts RSS feeds the Candidate made from the hiring query strings. Hiring Alert feeds are stored and listed separately from EPIC-0005 Alert feeds: they never appear under Stack posts, and Stack posts Alert feeds never appear here. A feed URL may be registered in one list or the other for a Candidate, not both; a URL already registered in the other list is refused with a message that names that list.
- [ ] 6.2 **Cap.** Each Candidate can register up to 10 Hiring Alert feeds, separate from the 10 Alert feeds EPIC-0005 allows. An 11th is refused with a message that names the limit of 10.
- [ ] 6.3 **Verification.** Registration and reading use the same shared permitted-use verification record as EPIC-0005 (`alert_feed_verification`, written only by the Operator). Without it, the Candidate cannot register a Hiring Alert feed (the same refusal as EPIC-0005 AC 3.3) and Eve reads none. No second verification record is added. Until the Operator records it, the section explains, in the Copywriter's words, that the Operator has not confirmed reading these feeds is permitted.
- [ ] 6.4 EPIC-0005 feed rules apply unchanged to Hiring Alert feeds: the URL pattern and length (AC 4.2), the optional label of up to 60 characters (AC 4.1), duplicate refusal within the list (AC 4.3), one registration fetch with the same failure reasons (AC 4.4), the fixed read times 02:00, 08:00, 14:00 and 20:00 WAT with one GET per feed per run (AC 4.5), per-feed status and failure display (AC 4.6), bounded retries (AC 4.7), removal (AC 4.8), the path-restricted allowlist, no redirects followed, timeout and size cap (AC 6.1 to 6.3), the global pause rule for scheduled reads and registration (AC 6.6), and URL privacy and masking (AC 7.4).
- [ ] 6.5 Hiring Alert feeds, Hiring posts and their read runs are Candidate data under the same RLS as `alert_feed` and `stack_post` (EPIC-0002 A1). A Candidate never sees, reads, counts or removes another Candidate's Hiring Alert feeds or Hiring posts.

**7. Hiring posts: what is kept and shown**

- [ ] 7.1 EPIC-0005 AC 5.1 to 5.5 and 5.7 apply: target read from the `google.com/url` `url` parameter without a request; only `https` targets on `linkedin.com` or a subdomain with a path starting `/posts/` or `/pulse/` are kept; canonical URL; the same stored fields; plain-text title and snippet with the same caps; the same published-date fallback. De-duplication is by canonical URL within the Candidate's Hiring posts only. The same LinkedIn URL may exist as a Stack post and as a Hiring post.
- [ ] 7.2 Matched technologies are computed as in EPIC-0005 AC 5.6 and fixed at first store. They are shown for reading only and never order, score or filter the list.
- [ ] 7.3 Retention: after each read run, Eve deletes the Candidate's Hiring posts first seen more than 90 days ago, then the oldest beyond the newest 2,000. Hiring post retention never deletes Stack posts, and Stack post retention never deletes Hiring posts.
- [ ] 7.4 The "Hiring posts" list shows items newest first by published date, ties by first-seen time, 50 per page with next and previous controls. Each row shows the title as a link to the canonical URL, the date in WAT, the matched technologies, a 2-line snippet (also at 375px), the source feed label, and a "not checked" label in the Copywriter's words. That label must not reuse EPIC-0006's "Not checked yet" posting status wording, because a Hiring post is not a posting.
- [ ] 7.5 Empty states in the Copywriter's words: no verification yet; verified but no Hiring Alert feeds (points to AC 3.6); feeds registered but no Hiring posts yet.

**8. Check this job from a Hiring post**

- [ ] 8.1 Each Hiring post row has a "Check this job" control. It opens a URL field for that row, empty. Eve never fills it with the LinkedIn URL and never fetches the post to find a link.
- [ ] 8.2 Submitting follows AC 5.2 to 5.7 exactly. Nothing about the Hiring post changes, and no link between the Hiring post and the resulting posting is stored (backlog).

**9. Hiring posts in the daily summary**

- [ ] 9.1 When the verification exists, the daily summary's "Stack posts" section gains a "Hiring posts" part after the AC 4.1 part: up to 10 new Hiring posts, newest first, each with title as link, date, matched technologies and the "not checked" label, no snippet; a remaining-count line with a link to the Hiring view when more than 10 are new; and every Hiring Alert feed whose last read failed, with label and reason. "New" uses the same boundary as EPIC-0005 AC 8.2. Titles are escaped and capped as untrusted text (EPIC-0005 AC 8.4).
- [ ] 9.2 The plain-text summary line adds the count of new Hiring posts, separate from the count of new Stack posts.

**10. Separation and limits (all phases)**

- [ ] 10.1 A Hiring post never becomes a Job Posting, Job Source, Application or Activation Gate sample, never counts toward the daily cap, and is never ranked. No discovery, evaluation, ranking or submission code reads Hiring posts or Hiring Alert feeds. The only route from a hiring post to a Job Posting is the Candidate pasting a link (AC 5, AC 8).
- [ ] 10.2 Phases 1 and 3 make no AI call and record no spend. A cost-ceiling pause does not stop them. Phase 2 spends only what the existing pasted-link evaluation spends, under the existing ceilings.
- [ ] 10.3 Eve never requests any linkedin.com URL or any Google search, results or redirect page. An automated test asserts that across page load, link building, pasting from the Hiring view, Hiring Alert feed registration, scheduled reads and the daily summary, the only outbound hosts are the allowlist, the existing ATS public APIs (Phase 2 only, as today) and the existing notification sender.
- [ ] 10.4 EPIC-0005's existing tests for Stack posts, and the existing tests for discovery, ranking, submission and notifications, pass unchanged apart from the daily summary additions in AC 4 and AC 9.
- [ ] 10.5 Tests use fixtures and stubs only: no live Google, LinkedIn, ATS, Gmail or Anthropic calls.

### Phase ordering and slicing

- **Phase 1 (Hiring links)**: AC 1 to 4. Ships alone. Depends on EPIC-0006 being merged (target Role families and the 13 family keys). No migration.
- **Phase 2 (Check this job)**: AC 5. Ships alone after Phase 1, or before it if the Hiring view frame (AC 1.1 to 1.3) ships with it. Front-end only, plus tests. No contract change.
- **Phase 3 (Hiring Alert feeds)**: AC 6 to 9. Ships last. Needs a migration and contract additions. It can be built and merged with ingestion idle; it reads nothing in production until the shared verification exists (Open question 1).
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
9. **One verification record for both kinds.** Both read the same Google Alerts service under the same terms. A second record would ask the Operator the same question twice.
10. **A URL in one feed list only.** Reading the same feed into both lists would duplicate every item and double the reads.
11. **Email shows one family.** The summary has no page state. The first target family in display order is the Candidate's most preferred kind of role.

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

### Risks

- **Query length.** Four hiring phrases, three role phrases, eight technologies and three hint terms with `OR` operators may pass Google's 32-word query limit, so Google ignores the last clause. *Mitigation*: the hint clause is last, so it is the first to be dropped. The Architect measured 8 technologies over the limit, so hiring links use groups of 4 (D4, architecture r1 SA-1).
- **Apostrophe forms.** Posts often use a curly apostrophe ("we’re hiring"). If LinkedIn or Google do not fold it, the straight form misses some posts. *Mitigation*: "we are hiring", "now hiring" and "join our team" still match; adding the curly form is a one-line change.
- **Permitted use is unconfirmed.** Same as EPIC-0005: if Google's terms forbid automated reading of Alerts feeds, Phase 3 cannot be enabled. *Mitigation*: Phases 1 and 2 need no verification; Phase 3 reads nothing without it.
- **False sense of vetting.** A Candidate may read a hiring post as an eligible job. *Mitigation*: AC 1.4 and the "not checked" label (AC 7.4); only Phase 2 checks anything, through the normal rules.
- **LinkedIn links pasted by mistake.** A Candidate pastes the post URL instead of the application link and gets an unsupported posting. *Mitigation*: AC 5.5 warning; the result is harmless and visible.
- **EPIC-0006 slips.** Phase 1 cannot read target families without it. *Mitigation*: Phase 2 can ship first with the view frame (see Phase ordering).

### Open questions

1. **Is automated reading of Google Alerts RSS feeds permitted?** *Blocking for enabling Phase 3 ingestion; non-blocking for building it.* Same question as EPIC-0005 Open question 1. *Recommended answer*: the Operator reviews Google's terms once and records the shared verification; it covers Alert feeds and Hiring Alert feeds. Until then Phase 3 is built and tested with fixtures and reads nothing.
2. **Do Hiring Alert feeds share EPIC-0005's 10-feed limit or get their own?** *Non-blocking; decided in this PRD (AC 6.2), owner may overturn.* *Recommended answer*: their own limit of 10 per Candidate.
3. **Which Role family does the daily summary show?** *Non-blocking.* *Recommended answer*: the first target family in display order (AC 4.1). Showing every family is backlog.
4. **Do the hiring queries fit LinkedIn and Google length limits at 8 technologies per group?** *Resolved (D4, architecture r1 SA-1).* The Google query passes 32 words at 8, so hiring links use groups of 4 technologies, keeping the clause order of AC 3.2. 40 terms give 10 groups. `buildStackSearchGroups` keeps 8.
5. **Does Phase 1 wait for EPIC-0006 to merge?** *Blocking for Phase 1 start only.* *Recommended answer*: yes. Building against the 9-family schema would mean redoing the phrase table and the family choice. If EPIC-0006 is delayed, ship Phase 2 first.
6. **Should "Check this job" refuse linkedin.com URLs instead of warning?** *Non-blocking.* *Recommended answer*: warn and allow (AC 5.5), so both paste forms reach the same server result.

### Orchestrator notes

- **Copywriter runs: yes.** New user-visible strings: view labels, the search-hint statement (AC 1.4), family choice label, "Any technology" group label, empty states (AC 3.7, 7.5), the "Check this job" help and LinkedIn warning (AC 5.1, 5.5), the "not checked" label (AC 7.4), the verification-missing explanation (AC 6.3), the Hiring Alerts instruction (AC 3.6) and the email parts (AC 4, 9).
- **Public routes changed: no.** The Hiring view is inside the signed-in dashboard. SEO skips.
- **Enabled roles**: defaults only. Growth, Data Analyst, Pentester and Release Manager are not requested.
- **Phasing**: three slices, each shippable alone; Phase 3 last (see Phase ordering and slicing).

### Cost reporting

Mode: `reporting_only`. Whole-feature estimate: **Estimate unavailable**. No model pricing or token telemetry is available in this environment, and earlier epics recorded no actual costs to calibrate against. Run cost of the shipped feature: zero spend for Phases 1 and 3 by design (AC 10.2); Phase 2 spends what any pasted-link evaluation spends today, under the existing ceilings.

### TL;DR for downstream agents

EPIC-0007 adds a "Hiring" view to the EPIC-0005 Stack posts page (URL state `?view=hiring`; the practitioner view is unchanged) so each Candidate can find LinkedIn hiring announcements that fit their saved settings, in three phases that ship separately. Phase 1 builds links and never fetches them: a pure function beside `buildStackSearchGroups` in `packages/contracts/src/stack-search-links.ts` combines a fixed hiring clause (`"we're hiring" OR "we are hiring" OR "now hiring" OR "join our team"`), the phrases of one target Role family from a fixed table (chosen in the page URL, default the first target family in EPIC-0006 display order), Frameworks then Technologies in groups of up to 4 (10 groups at the 40-term maximum), and hint terms from Job Preferences (`"remote"`, `"relocation"`, `"visa sponsorship"`). It produces, per group, a LinkedIn content-search link (`AND`-joined, past week, newest first), a Google `site:linkedin.com/posts` link (`tbs=qdr:w`) and a copyable Google Alerts string, with no `NOT hiring` or `-hiring -job`. The page says these are hints that cannot check pay, hours or sponsorship; when no links are on screen (Phase 2 alone, or no family with phrases), "Check this job" carries that caveat instead (`C-HP-CHECK-HELP-SOLO`), and the daily summary shows the links for one family. Phase 2 adds a "Check this job" field that posts to the existing `POST /v1/job-postings/links` unchanged (origin `pasted_link`), so every rule, pause, cap and Activation Gate behaviour applies; a linkedin.com URL gets a client-side warning and is otherwise handled as today (stored, no fetch, `unsupported_application_system`). Phase 3 adds per-Candidate Hiring Alert feeds (own limit of 10, listed apart from Alert feeds, same shared Operator verification and all EPIC-0005 feed rules) and a "Hiring posts" list labelled not checked, never ranked, never turned into Job Postings or Applications, with no AI call or spend; each row offers "Check this job" only through a link the Candidate pastes. Eve never requests linkedin.com or Google search pages, which tests assert. Phase 1 waits for EPIC-0006 to merge, and Phase 3 ingestion stays idle until the Operator records the permitted-use verification.
