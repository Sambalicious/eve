# EPIC-0005 Stack posts watch: PRD (r1)

### Revision r1

Applies the Candidate's decisions D-E5-1 to D-E5-8 (2026-10-21), which resolve the five Gherkin `BLOCKER[product-manager]` items and open question 4.

- D-E5-1, AC 4.4 and 6.2: registration failures use the same reasons as scheduled reads. A non-200 status is "Unexpected response". A redirect is "Redirected (not followed)".
- D-E5-2, AC 4.1 and 7.4: the masked URL is the last 6 digits of the whole URL with slashes ignored, so `/alerts/feeds/1/42` shows `…142`.
- D-E5-3, AC 8.2: "new" posts are those first seen after the last summary actually sent. With no summary ever sent, the past 24 hours.
- D-E5-4, AC 8.2 and 8.4: the email shows no snippets.
- D-E5-5, AC 7.4: the full feed URL appears only in the registration response. To change a URL, remove the feed and add it again.
- D-E5-6, AC 1.1: sidebar placement in the Work group after Documents, with the Newspaper icon.
- D-E5-7, AC 7.2: post rows keep a 2-line snippet at 375px.
- D-E5-8, AC 4.5: fixed read times 02:00, 08:00, 14:00 and 20:00 WAT. Open question 4 is closed.

### Problem statement

The Candidate wants to follow what working engineers say on LinkedIn about the frameworks and technologies they use. Eve already stores that stack as Job criteria (EPIC-0004 `job_criteria.frameworks` and `technologies`). Today the Candidate has to rebuild the same LinkedIn and Google searches by hand, and hiring posts and job ads crowd out the posts by people they want to read. Eve cannot read LinkedIn itself: LinkedIn's terms restrict automated access, and EPIC-0001 deferred LinkedIn as a Job Source for that reason (`prd.r4.md` "LinkedIn as a Job Source"). This epic adds two things that need no access to linkedin.com. First, Eve builds ready-to-open search links from the saved Job criteria. Second, Eve reads Google Alerts RSS feeds that the Candidate creates and registers, and keeps a short, plain-text list of the LinkedIn posts and articles those alerts find. Both appear on a new **Stack posts** page and in the daily summary email. It matters now because EPIC-0004 has just made the Candidate's stack a stored, edited value, so the searches can follow it without extra input.

### Goals

- The Stack posts page shows LinkedIn and Google search links built from the current Job criteria, and Google Alerts query strings the Candidate can copy. The links change as soon as the Job criteria change.
- After the Candidate records a permitted-use verification and registers at least one Alert feed, Eve reads each feed every 6 hours and lists new LinkedIn posts and articles, newest first, with the listed technologies each one mentions.
- The daily summary email carries a "Stack posts" section: the search links, up to 10 new Stack posts, and any Alert feed failures.
- Eve makes zero requests to linkedin.com or to Google search result pages, makes no AI calls and records no spend for this feature. Automated tests prove the first two.
- Nothing about Job Postings, Applications, discovery, ranking or the daily cap changes.

### Non-goals

- Any automated access to linkedin.com: fetching posts, profiles or search pages, signing in, posting, reacting, commenting, connecting or messaging.
- Fetching or scraping Google search result pages, or calling paid search APIs (Brave, SerpAPI, Google Programmable Search).
- Treating a Stack post as a Job Posting or a Job Source. A Stack post never enters ranking, Applications, Activation Gate samples or the daily cap.
- Creating Google Alerts for the Candidate. The Candidate creates them in Google Alerts and pastes the feed URLs.
- Per-Candidate Stack posts for several Candidates. The current schema has no `candidate_id`; this epic uses singleton rows like EPIC-0004. ADR 0009 (Proposed) and EPIC-0002 own multi-Candidate tenancy.

### Future backlog

- **Paid search API source** — Run the generated queries through Brave Search, SerpAPI or Google Programmable Search and list the results like Stack posts.
  - *Why it was deferred*: Each costs money against the USD 50 monthly ceiling, and each has terms that need a permitted-use check.
  - *Why it's worth picking up*: Results arrive without the Candidate creating alerts, and freshness filters are reliable.
  - *Rough prerequisite*: This epic's Stack posts store, a cost estimate per query, and the Slice 7 cost ceiling wired to the new spend.
- **Relevance ranking of Stack posts** — Order or score posts by how many listed technologies they mention, or with a cheap AI relevance check.
  - *Why it was deferred*: v1 has no data on volume or noise. An AI check adds spend.
  - *Why it's worth picking up*: Alerts can be noisy. A ranked list saves reading time.
  - *Rough prerequisite*: A few weeks of stored Stack posts and Candidate feedback on noise.
- **Hide and save actions** — Let the Candidate dismiss a post or save it for later, and read/unread state.
  - *Why it was deferred*: The list is short-lived (90 days) and v1 only needs to show what arrived.
  - *Why it's worth picking up*: It turns the list into a reading queue.
  - *Rough prerequisite*: This epic's list and canonical URL de-duplication.
- **Alias expansion in generated queries** — Add alias forms (for example "ReactJS" for "React") to the search links.
  - *Why it was deferred*: It lengthens queries past what LinkedIn and Google handle well, and the entered form is usually the common one.
  - *Why it's worth picking up*: It finds posts that use a different spelling.
  - *Rough prerequisite*: Measured query length limits on LinkedIn content search and Google.
- **Hiring-post filter on ingested items** — Drop alert items whose title or snippet reads as a hiring post ("we're hiring", "join our team").
  - *Why it was deferred*: Keyword rules misfire, and the generated queries already exclude "hiring" and "job".
  - *Why it's worth picking up*: Hiring posts are the main noise the Candidate wants gone.
  - *Rough prerequisite*: A labelled sample of stored Stack posts.
- **Other alert sources** — Accept feeds from other monitoring services, or alerts for non-LinkedIn sites such as dev.to or Hashnode.
  - *Why it was deferred*: Each host widens the allowlist and needs its own permitted-use check.
  - *Why it's worth picking up*: Good stack writing is not only on LinkedIn.
  - *Rough prerequisite*: This epic's Alert feed model and allowlist.
- **Stack posts per Candidate** — Move Alert feeds, verification and Stack posts under EPIC-0002's per-Candidate tenancy.
  - *Why it was deferred*: EPIC-0002 is planned, not built, and ADR 0009 is Proposed.
  - *Why it's worth picking up*: Each invitee has their own stack and alerts.
  - *Rough prerequisite*: EPIC-0002 slice A (tenancy) and Job criteria inside Job Preferences.

### Target users

The one Candidate of this installation (see CONTEXT.md): a senior frontend and hands-on technical lead engineer in Nigeria who works with a stack such as React, TypeScript, Next.js and NestJS. They use the dashboard on a laptop and read the daily summary email. They want to see what practitioners post about their stack, to keep current, find people worth following and spot teams that use it. They do not want job ads in this list; Eve's Postings page already covers jobs. They accept a few minutes of one-time setup in Google Alerts.

### User stories

1. As the Candidate, I want Eve to build LinkedIn and Google search links from my saved frameworks and technologies so that I can open a fresh search for stack posts in one click.
2. As the Candidate, I want copyable Google Alerts query strings built from the same criteria so that I can create matching alerts without writing the operators myself.
3. As the Candidate, I want to record that reading Google Alerts feeds is permitted, with the date and basis, before Eve reads any feed so that the feature follows the same permitted-use rule as every Job Source.
4. As the Candidate, I want to register my Google Alerts RSS feeds in Eve so that Eve reads them for me on a schedule.
5. As the Candidate, I want a list of the LinkedIn posts and articles those feeds find, newest first, with the technologies each one mentions so that I can choose what to read.
6. As the Candidate, I want the daily summary email to include the search links, new Stack posts and any feed failures so that I see them without opening the dashboard.
7. As the Candidate, I want the global pause to stop feed reading, and Eve never to contact LinkedIn or spend money on this feature so that it stays inside my existing rules and budget.
8. As the Candidate, I want Stack posts kept apart from Job Postings and Applications so that reading posts never changes what Eve applies to.

### Acceptance criteria

**1. Stack posts page**

- [ ] 1.1 The dashboard sidebar has an entry "Stack posts" in the Work group, directly after Documents, with the Newspaper icon. It opens a new page. The page has three sections in this order: "Search links", "Alert feeds" and "Posts".
- [ ] 1.2 The page is available only in the signed-in dashboard session, like the other pages. Every write (verification, register feed, remove feed) is a request with the CSRF token. Success shows a toast, and failure shows the API's error and keeps the Candidate's input.
- [ ] 1.3 All controls are keyboard operable and labelled. Validation errors are linked to their field and announced. Copy buttons announce success to screen readers. This follows DESIGN.md and the EPIC-0001 design spec.
- [ ] 1.4 Every link to linkedin.com or google.com on the page and in email opens in a new tab or window with `rel="noopener noreferrer"`. Eve's server never requests these URLs.

**2. Search links (part 1: build, never fetch)**

- [ ] 2.1 The terms are every entry in Job criteria Frameworks, then every entry in Technologies, each in the order saved and in the form the Candidate entered. EPIC-0004 AC 3.3 and 3.7 already make them unique after normalisation, so no term repeats.
- [ ] 2.2 Terms are split, in order, into groups of up to 8. At the EPIC-0004 maximum of 40 terms there are 5 groups. Each group gets its own set of links (AC 2.3 to 2.6) and is labelled by its terms, for example "React, TypeScript, Next.js".
- [ ] 2.3 Each term is wrapped in double quotes. Terms are joined with ` OR ` inside parentheses: `("Next.js" OR "NestJS")`. EPIC-0004 AC 3.1 allows no double quote in an entry, so no escaping of quotes is needed.
- [ ] 2.4 **LinkedIn content search.** Base `https://www.linkedin.com/search/results/content/`. Query parameters: `keywords` = the group expression followed by ` NOT hiring`; `sortBy` = `"date_posted"`; `datePosted` = `"past-week"`. Every parameter value is percent-encoded, so `C#`, `C++` and `CI/CD` survive. Example, before encoding: `keywords=("Next.js" OR "NestJS") NOT hiring&sortBy="date_posted"&datePosted="past-week"`.
- [ ] 2.5 **Google searches.** Two links per group, base `https://www.google.com/search`, with `q` percent-encoded and `tbs=qdr:w` (past week):
  - posts: `site:linkedin.com/posts ("Next.js" OR "NestJS") -hiring -job`
  - articles: `site:linkedin.com/pulse ("Next.js" OR "NestJS") -hiring -job`
- [ ] 2.6 **Google Alerts query strings.** Two plain-text strings per group, the same as the AC 2.5 `q` values (no URL, no `tbs`), each with a copy button. Next to them, the page links to `https://www.google.com/alerts` and says, in the Copywriter's words: create an alert with this query, set "Deliver to" to "RSS feed", then paste the feed URL under Alert feeds.
- [ ] 2.7 The page states that excluding hiring posts is a hint to LinkedIn and Google, not a guarantee, and that some results will still be hiring posts or job ads.
- [ ] 2.8 Links are built from the Job criteria stored at the time the page loads or the email renders. After a Job criteria save, the next load of the page and the next daily summary use the new terms. Changing Job criteria never changes stored Stack posts (AC 5.6) or registered feeds.
- [ ] 2.9 When both lists are empty, no links and no query strings are shown. The section shows an empty state that explains why and links to the Settings Job criteria section.
- [ ] 2.10 Building links makes no network request, no AI call, and writes nothing to the database.

**3. Permitted-use verification for Alert feeds**

- [ ] 3.1 The "Alert feeds" section starts with a verification record for Google Alerts feeds as a source: a date and a basis (free text, 1 to 500 characters after trimming), entered by the Candidate. It follows the Job Source pattern of `verified_on` and `verification_basis` (migration 0004): both are set together or neither is.
- [ ] 3.2 The date must be a real calendar date not after today in WAT. The API enforces the same rules and returns 400 `bad_request` with a field-level error otherwise.
- [ ] 3.3 Until a verification is recorded, the Candidate cannot register a feed (the API refuses with the existing `job_source_not_verified` error or an Architect-named equivalent), and Eve reads no feed. The page explains that verification is required and why.
- [ ] 3.4 Once recorded, the page shows the date and basis. The Candidate can update them. Removing a recorded verification is out of scope for v1; the Candidate stops reading by removing feeds (AC 4.8).

**4. Alert feeds (part 2: registration and reading)**

- [ ] 4.1 The Candidate can register up to 10 Alert feeds. Each has a URL and an optional label of up to 60 characters after trimming. Without a label, the page shows "Alert feed" with the masked URL (AC 7.4).
- [ ] 4.2 The URL is trimmed and then must match exactly `https://www.google.com/alerts/feeds/{digits}/{digits}`: scheme `https`, host `www.google.com`, path `/alerts/feeds/` followed by two runs of one or more ASCII digits separated by `/`, with no trailing slash, query string, fragment, user info or port. Anything else is refused with a field message, and the API enforces the same rule with 400 `bad_request`.
- [ ] 4.3 A URL already registered is refused with "This feed is already registered." An 11th feed is refused with a message that names the limit of 10.
- [ ] 4.4 Registration fetches the URL once. It succeeds only when the response is HTTP 200, within the size cap and timeout (AC 6.3), and parses as a feed (Atom, or RSS 2.0 if Google serves that). Otherwise nothing is stored and the Candidate sees a reason in plain words. Registration and scheduled reads use the same reasons:
  - not reachable: DNS failure, refused or reset connection;
  - "Unexpected response": any status other than 200 that is not a redirect, for example 404 or 500;
  - "Redirected (not followed)": a 3xx redirect (AC 6.2);
  - not a feed: a 200 response that does not parse as Atom or RSS 2.0;
  - too large: the response passes the size cap;
  - timed out: no complete response within the timeout.

  Items from a successful registration fetch are stored under AC 5, so no second request is needed.
- [ ] 4.5 Eve reads every registered feed every 6 hours, at fixed times 02:00, 08:00, 14:00 and 20:00 WAT (a fixed cron schedule), one GET per feed per run. The 20:00 run lands before the 21:00 daily summary. One feed's failure never stops the others.
- [ ] 4.6 For each feed the page shows the label, a masked URL (AC 7.4), when it was last read successfully, and the current failure if the last read failed: reason and time. A feed whose last read failed is marked failing until a later read succeeds.
- [ ] 4.7 Feed reads retry with the bounded backoff the board readers already use, then record the failure. A failed run does not re-run early; the next attempt is the next 6-hour run.
- [ ] 4.8 The Candidate can remove a feed. Eve stops reading it at once. Its Stack posts stay until retention removes them, and their source shows "Removed feed".
- [ ] 4.9 Registered feeds and the verification record are singleton-installation data, like Job criteria. No candidate identifier is added.

**5. Stack posts: what is kept**

- [ ] 5.1 For each feed entry, Eve finds the target URL. When the entry's link is a `https://www.google.com/url` redirect, the target is the value of its `url` query parameter, decoded, read from the link without requesting it. Otherwise the target is the entry's link itself. Eve never requests the target or the redirect.
- [ ] 5.2 An entry is kept only when its target is `https` on host `linkedin.com` or a subdomain of `linkedin.com`, and its path starts with `/posts/` (a post) or `/pulse/` (an article). Every other entry is ignored and not stored.
- [ ] 5.3 Canonical URL: `https://www.linkedin.com` plus the target path, with any trailing slash removed and no query string or fragment. Stack posts are de-duplicated by canonical URL across all feeds. A repeat sighting from the same or another feed stores nothing new and keeps the first source feed.
- [ ] 5.4 Each Stack post stores only: canonical URL, kind (post or article, from the path), title, snippet, published date, matched technologies, source feed, and when Eve first saw it. Nothing else from the feed or the target is stored.
- [ ] 5.5 Title and snippet are plain text: HTML tags removed (Google wraps matched words in `<b>`), entities decoded, whitespace collapsed, then capped at 300 characters for the title and 1,000 for the snippet. They are untrusted text: rendered as text, never as HTML, and never acted on.
- [ ] 5.6 Matched technologies are the Job criteria entries mentioned in the title or snippet, compared as whole tokens through the shared alias table (`normaliseTechnologyName` in `@eve/contracts`, as used by EPIC-0004 technology matching). "Java" does not match "JavaScript"; "ReactJS" matches "React". The list is fixed when the post is first stored. Later Job criteria edits do not re-match stored posts. A post with no match is kept and shows "No listed technology in the snippet" in the Copywriter's words.
- [ ] 5.7 Published date is the entry's published date, or its updated date when published is missing. When both are missing or unreadable, the first-seen time is used and the row says "Found" instead of "Posted".
- [ ] 5.8 Retention: after each read run, Eve deletes Stack posts first seen more than 90 days ago, then deletes the oldest beyond the newest 2,000. Removing a feed or changing Job criteria deletes nothing.

**6. Allowlist and outbound rules**

- [ ] 6.1 Feed reads and the registration fetch go only through a fixed allowlist entry: host `www.google.com`, `https`, path starting `/alerts/feeds/`. Any other host or path on `www.google.com` is refused before a request is made. Adding `www.google.com` to the existing board allowlist without the path restriction does not meet this AC.
- [ ] 6.2 Redirect responses are not followed. A redirect counts as a failed read, or a failed registration, with reason "Redirected (not followed)". Eve makes no request to the redirect's location.
- [ ] 6.3 Each read has a timeout and a response size cap no looser than the board readers' (`board-http.ts`). The Architect sets the values.
- [ ] 6.4 Eve never requests any linkedin.com URL or any Google search, results or redirect page. An automated test asserts that, across page load, link building, registration, scheduled reads and the daily summary, the only outbound hosts are the allowlist and the existing notification sender.
- [ ] 6.5 This feature makes no AI call and records no spend. A cost-ceiling pause does not stop it, because it has no paid step.
- [ ] 6.6 The global pause stops scheduled feed reads. A run that starts during the pause reads nothing and records that it was skipped. The single registration fetch (AC 4.4) is a Candidate action and still runs during a global pause, like pasted links (CONTEXT.md). After resume, reading continues at the next 6-hour run.
- [ ] 6.7 Tests use fixtures and stubs only: no live Google, LinkedIn, Gmail or Anthropic calls.

**7. Posts list**

- [ ] 7.1 The "Posts" section lists Stack posts newest first by published date (AC 5.7), ties broken by first-seen time, 50 per page with next and previous controls.
- [ ] 7.2 Each row shows the title as a link to the canonical URL (AC 1.4), the kind (post or article), the snippet (clamped to 2 lines, including at 375px), the date in WAT, the matched technologies, and the source feed label.
- [ ] 7.3 Empty states, each in the Copywriter's words: no verification yet (points to AC 3); verified but no feeds (points to AC 2.6 and 4.1); feeds registered but no posts yet.
- [ ] 7.4 Feed URLs are treated as private. The full URL appears only in the registration field and in the response to the request that registers that feed. No other API response returns it, including the feed list, so the dashboard never shows it again. To change a feed's URL, the Candidate removes the feed and registers the new URL. Logs, error messages, emails, the feed list and the posts list show only the label and the masked URL: the last 6 digits of the whole URL, slashes ignored. For `https://www.google.com/alerts/feeds/1/42` the masked URL is `…142`.

**8. Daily summary email**

- [ ] 8.1 The daily summary (`renderDailySummary`, sent only when `NOTIFY_DAILY_SUMMARY_ENABLED=1`) gains a "Stack posts" section after the existing sections and before "Spend". No new email kind and no new schedule are added.
- [ ] 8.2 The section holds, in order: the search links for each group (LinkedIn, Google posts, Google articles), built under AC 2.8; up to 10 new Stack posts, newest first, each with title (as link), date and matched technologies and no snippet; when more than 10 are new, a line with the remaining count and a link to the Stack posts page; and every feed whose last read failed, with its label and reason. A Stack post is new when it was first seen after the last daily summary that was actually sent. A summary that was disabled, skipped or failed to send does not move this boundary. When no summary has ever been sent, new means first seen in the 24 hours before the render.
- [ ] 8.3 With empty Job criteria the section shows the AC 2.9 explanation instead of links. With no new posts it says so. With no failing feeds it shows nothing about failures. Without a verification the posts and failures parts are left out.
- [ ] 8.4 The email shows no snippets. Titles in email are escaped and length-capped as untrusted text, like role and company today (`untrusted()` in `email-content.ts`).
- [ ] 8.5 The plain-text summary line at the end adds the count of new Stack posts.

**9. Separation from Job Postings and Applications**

- [ ] 9.1 A Stack post never becomes a Job Posting, Job Source, Application or Activation Gate sample, and never counts toward the daily cap. No discovery, evaluation, ranking or submission code reads Stack posts.
- [ ] 9.2 Alert feeds do not appear on the Job sources page, and Job Sources do not appear under Alert feeds.
- [ ] 9.3 Existing tests for discovery, ranking, submission and notifications pass unchanged, apart from the daily summary additions in AC 8.

### Decisions made

1. **Build links, never fetch them (part 1).** Opening a search in the Candidate's own browser is ordinary use of LinkedIn and Google. Eve fetching the same URLs would be automated access, which EPIC-0001 deferred and this scope forbids.
2. **Groups of up to 8 terms.** Long `OR` chains hit query length limits and dilute results. Eight keeps every link readable and gives at most 5 groups at the 40-term EPIC-0004 maximum.
3. **Entered form, no alias expansion.** Alias forms double the query length. The Candidate's own spelling is usually the common one. Alias expansion is in the backlog.
4. **`NOT hiring` on LinkedIn, `-hiring -job` on Google, past week, newest first.** These are the closest available hints to "posts by people, not job ads". The page says it is a hint (AC 2.7) rather than promising a filter Eve cannot enforce.
5. **Google Alerts feeds as the only ingestion path.** The Candidate creates the alerts in their own Google account, and Eve reads an RSS URL Google issues for that purpose. It costs nothing, needs no API key, and Eve never touches a results page. Paid APIs are in the backlog.
6. **Strict feed URL pattern and path-restricted allowlist.** A free-form URL field would let Eve fetch arbitrary hosts. Allowing all of `www.google.com` would let a bug reach search pages. The pattern plus the `/alerts/feeds/` path restriction closes both.
7. **Read the target from the redirect parameter, never follow it.** Following `google.com/url` would request a Google redirect page and then LinkedIn. Reading the `url` parameter gives the target with no request.
8. **Store only six fields plus first-seen time, plain text.** This keeps the list useful while holding as little third-party content as possible, and keeps untrusted HTML out of the dashboard and email.
9. **Technologies matched once, at fetch time.** It keeps rows stable and cheap. Re-matching 2,000 rows on every Job criteria save adds work for little value.
10. **Every 6 hours, 10 feeds, 90 days or 2,000 posts.** Google Alerts deliver at most "as it happens" and usually daily. Four reads a day catch new items quickly with at most 40 requests a day. The retention caps keep the table small.
11. **Verification is per source, before any read.** This matches CONTEXT.md ("Exact Job Sources are verified for permitted use before they are added") and EPIC-0001 AC 1 line 113. One record covers the source because every feed comes from the same service under the same terms.
12. **Registration fetch allowed during a global pause.** It is a single Candidate-initiated request, like a pasted link. Scheduled reads, the automation part, stop.
13. **Feed failures are shown, not alerted.** A failing feed appears on the page and in the daily summary. A separate email per failure would be noise for a reading feature.
14. **Singleton rows, no candidate identifier.** ADR 0009 is Proposed and the schema has none. This mirrors EPIC-0004.
15. **One failure vocabulary for registration and reads (r1, D-E5-1).** A non-200 status is "Unexpected response" and a redirect is "Redirected (not followed)", whether at registration or on a scheduled read. The Candidate sees the same reason for the same fault in both places.
16. **Mask with the last 6 digits of the whole URL (r1, D-E5-2).** Ignoring slashes gives 6 digits even when the final digit run is short, so every feed gets a mask of the same shape.
17. **"New" counts from the last summary actually sent, else 24 hours (r1, D-E5-3).** A skipped or failed send does not hide posts. The first summary after deploy shows one day of posts, not the whole table.
18. **No snippets in email (r1, D-E5-4).** Title, date and technologies are enough to choose what to open, and leaving snippets out shrinks the untrusted text in the email.
19. **Full feed URL only in the registration response (r1, D-E5-5).** A URL that is never returned again cannot leak through the dashboard. Remove and re-add covers the rare URL change.
20. **Sidebar placement and 2-line snippet (r1, D-E5-6, D-E5-7).** The entry sits in the Work group after Documents, away from Job sources (AC 9.2). The snippet keeps 2 lines at 375px because it is the reader's only evidence for choosing a post.
21. **Fixed read times (r1, D-E5-8).** 02:00, 08:00, 14:00 and 20:00 WAT. The 20:00 run feeds the 21:00 summary.

### Proposed glossary terms

The orchestrator owns the CONTEXT.md edit. This PRD does not change CONTEXT.md.

- **Stack post**: A LinkedIn post or article, found through an Alert feed, that Eve lists for the Candidate to read because it may mention their frameworks or technologies. Eve keeps only its link, title, snippet, date, matched technologies and source. It is never a Job Posting. _Avoid_: Lead, job post.
- **Alert feed**: A Google Alerts RSS feed the Candidate created and registered so Eve can list Stack posts. It is not a Job Source. _Avoid_: Job Source, scraper.

Note for the glossary edit: "Job Source" lists _Avoid_: Feed. "Alert feed" is a separate term, so "feed" alone stays ambiguous and should not be used for either.

### Assumptions

- There is one Candidate and singleton settings rows, as in EPIC-0004.
- The Job criteria lists from EPIC-0004 are the only input for terms. No separate Stack posts term list is added.
- Google Alerts can deliver to an RSS feed, and its feed URLs have the form `https://www.google.com/alerts/feeds/{digits}/{digits}`. Entries link through `https://www.google.com/url?...&url=...` redirects. Open question 2 confirms this with a fixture.
- Feed volume is small: 10 feeds, each with at most about 20 entries per read.
- Stack posts need no Career Profile data, so no AI provider approval or career-data rule applies.
- The existing daily summary job is the right delivery point. A Candidate who has not enabled it sees Stack posts only in the dashboard.

### Risks

- **Permitted use is unconfirmed.** If Google's terms do not permit automated reading of Alerts feeds, part 2 cannot be enabled. *Mitigation*: no feed is read without a recorded verification (AC 3.3); part 1 works without it.
- **Feed format drift.** Google may change the feed format or the redirect wrapper, and items would stop appearing. *Mitigation*: parse failures are shown per feed (AC 4.6) and in the daily summary (AC 8.2). Fixture tests pin the current format.
- **Noise.** Alerts and searches return hiring posts and off-topic content. *Mitigation*: the page says the exclusion is a hint (AC 2.7); filtering is in the backlog.
- **LinkedIn search parameters change.** LinkedIn may rename `sortBy` or `datePosted`. A link would then open an unsorted search, which still works. *Mitigation*: the URL builder is one function with tests, so a fix is one change.
- **Feed URL exposure.** A feed URL lets anyone read the Candidate's alert results. *Mitigation*: AC 7.4 limits where it appears.
- **Cost.** Reporting-only mode: this feature has no paid step, so its run cost is zero spend by design (AC 6.5). Build cost estimate unavailable: no pricing or usage telemetry in this environment.

### Open questions

1. **Is automated reading of Google Alerts RSS feeds permitted?** *Non-blocking for build; blocking for enabling ingestion.* The Candidate must review Google's terms and record the verification date and basis (AC 3) before any feed is read. Until then, part 2 is built and tested with fixtures but reads nothing in production.
2. **Exact feed format.** *Non-blocking for build; Architect resolves before backend work on AC 5.* Confirm with a saved real feed (sanitised to a fixture) that Google serves Atom, how entries are wrapped (`google.com/url` with a `url` parameter), which date fields exist, and how titles and snippets carry HTML. If entries link to LinkedIn directly, AC 5.1's fallback already covers it.
3. **Do Google Alerts honour `site:` with a path and `-` operators?** *Non-blocking.* If not, the copyable strings still work as broad alerts, and AC 5.2 drops everything that is not a LinkedIn post or article. The Copywriter may add a short note if the Architect's fixture shows non-LinkedIn items.
4. ~~**Clock times of the 6-hour runs.**~~ *Closed in r1 (D-E5-8).* Fixed at 02:00, 08:00, 14:00 and 20:00 WAT (AC 4.5).
6. ~~**Registration reasons, mask shape, first-summary boundary, snippets in email, where the full URL appears.**~~ *Closed in r1 (D-E5-1 to D-E5-5).* These were the Gherkin `BLOCKER[product-manager]` items. See AC 4.4, 6.2, 7.4, 8.2 and 8.4.
5. **Search links in email when there are 5 groups.** *Non-blocking.* Fifteen links make a long section. The Designer may collapse them into one line per group, as long as every link from AC 2.4 and 2.5 is present.

### Out of scope

- Any request to linkedin.com, including posts, profiles, search, sign-in and the public API. LinkedIn as a Job Source stays in the EPIC-0001 backlog.
- Fetching Google search, results or redirect pages; following `google.com/url` redirects.
- Paid search APIs (Brave, SerpAPI, Google Programmable Search) and any spend.
- Posting, reacting, commenting, connecting or messaging on LinkedIn.
- Creating or managing Google Alerts on the Candidate's behalf.
- AI summaries, relevance scoring or classification of Stack posts.
- Hide, save, read/unread or search within Stack posts.
- Turning a Stack post into a Job Posting, pasted link or Application.
- Multi-Candidate data and CONTEXT.md edits.

### TL;DR for downstream agents

EPIC-0005 adds a "Stack posts" page and a "Stack posts" daily summary section so the Candidate can follow LinkedIn posts by people (not job ads) about the frameworks and technologies in their EPIC-0004 Job criteria. Part 1 builds links and never fetches them: terms from Frameworks then Technologies, in groups of up to 8, become a LinkedIn content-search URL (`NOT hiring`, `sortBy="date_posted"`, `datePosted="past-week"`), two Google searches (`site:linkedin.com/posts` and `site:linkedin.com/pulse`, `-hiring -job`, `tbs=qdr:w`) and two copyable Google Alerts query strings. Empty criteria show an explanatory state, and the page says excluding hiring posts is a hint, not a guarantee. Part 2 lets the Candidate register up to 10 Google Alerts RSS feeds matching only `https://www.google.com/alerts/feeds/{digits}/{digits}`. Registration is allowed only after a source-level permitted-use verification (date and basis) and is validated by one fetch, with the same failure reasons as reads (non-200 is "Unexpected response", a redirect is "Redirected (not followed)"). Feeds are read at 02:00, 08:00, 14:00 and 20:00 WAT through an allowlist restricted to `www.google.com/alerts/feeds/`, with no redirects followed. Eve keeps only LinkedIn `/posts/` and `/pulse/` targets, read from the `google.com/url` `url` parameter without requesting it. It stores canonical URL, kind, plain-text title and snippet, published date, matched technologies (whole-token, alias-aware via `normaliseTechnologyName`, fixed at fetch time), source feed and first-seen time, de-duplicated by canonical URL and kept for 90 days or 2,000 items, listed newest first with a 2-line snippet. The full feed URL appears only in the registration response; everywhere else shows the label and the last 6 digits of the whole URL (slashes ignored). The page sits in the sidebar Work group after Documents. The daily summary shows the links, up to 10 new posts (first seen after the last summary sent, else the past 24 hours; title, date and technologies, no snippet) and any failing feeds. The global pause stops scheduled reads. Eve never requests linkedin.com or Google results pages, makes no AI calls, records no spend, and never turns a Stack post into a Job Posting or Application. Data is singleton rows with no candidate identifier. r1 applies decisions D-E5-1 to D-E5-8. Open questions: whether reading Google Alerts feeds is permitted (blocks enabling ingestion, not build), and the exact feed format, which the Architect confirms with a fixture. Proposed glossary terms: "Stack post" and "Alert feed" (CONTEXT.md edit owned by the orchestrator).
