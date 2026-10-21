r3 (2026-10-21): revised from `copy-deck.r2.md` for `design-spec.r3.md`. Fills the 6 new slots: three hero fragment labels (`landing.hero.fragment_*`), the dialog toaster region name (`landing.request.toast_region_label`), and two app-wide toast names (`app.toast.region_label`, `app.toast.close_label`). The five dialog errors and `landing.request.retry` now render in a Sonner toast; their wording is unchanged and only their Screen/Component cells change. Every other string is unchanged. No illustration needs alt text: design-spec.r3 makes every illustration and fragment `aria-hidden`.

r1 (2026-10-21): revised from `copy-deck.md` (r0) for `design-spec.r2.md` and `prd.r2.md`. Adds the section 6 request lead-in and button, the 29 `landing.request.*` dialog slots, the Operator email for the `access_request` outbox kind, and the dashboard alert for unsent requests (AC 11.16, OQ7). Retires `landing.access.contact_note`, `landing.access.contact_link` and `landing.a11y.contact_link`. Every approved r0 string is unchanged.

### Voice and tone

Eve's page speaks the way the app does: calm, exact and trustworthy (DESIGN.md). It reads like a careful colleague explaining what they will and won't do. No chat-assistant voice, no exclamation marks, no "we", no "AI-powered". Eve is "it". The reader is "you".

| Adjective | Do | Don't |
|---|---|---|
| Calm | "It's a ceiling, not a target." | "Apply to hundreds of jobs on autopilot!" |
| Exact | "Up to five automatic Applications a day." | "A handful of smart applications every day." |
| Trustworthy | "It never invents skills, metrics, dates, titles or qualifications." | "Your AI wingman will make you shine." |

How tone shifts:

- **Success.** State the fact and its evidence, then stop. "Confirmed by confirmation page." No celebration. The request dialog's success says who will see the request and nothing more: no reply promise, no reply time, no list, no position. Fake success (honeypot, too fast, coalesced, mailer unconfigured) uses the same words, so the visitor can't tell them apart.
- **Error.** Cause, then the next action. Never blame the visitor. On the page: "Without an invite, sign-in won't let you in." followed by the request lead-in and button (r1, replaces the email link). In the dialog, a field error says what the field needs ("Enter an email like name@example.com"). A send error says what happened and, when retrying can work, leaves the action to the "Try again" button so the words don't appear twice. A rate limit says when to come back and offers no retry button, because retrying now fails again.
- **Empty.** Not applicable. The page is static. The dialog has no empty state, only an empty form. Sign-in errors belong to `/sign-in` and EPIC-0002.
- **Destructive confirmation.** Not applicable. Closing the dialog discards typed values with no confirmation (AC 11.27).
- **Operator-facing text** (the access-request email and the dashboard alert). Same voice, addressed to the Operator as "you". It names the visitor by their email address and states facts the Operator needs to act: what arrived, when, and that Eve hasn't written to the visitor.

### Glossary

The page addresses the Candidate as "you". Capitalised terms match CONTEXT.md and the app's labels (PRD AC 2.8), so an invitee sees the same words after sign-in.

| Term | Use | Avoid | Notes |
|---|---|---|---|
| Candidate | "you" on the page; "Candidate" in specs and meta | user, applicant, account, member | Never printed on the page. |
| Career Profile | Career Profile | master resume, bio, profile (alone) | The only source of claims in documents. |
| Approved Answer | Approved Answer | default answer, saved response | Used in the first Blocked reason. |
| Job Posting | posting (short form in running text) | listing, ad, opening, job ad | "posting" is the app's short form; never "listing". |
| Job Source | "employer job boards", "remote job boards", "any link you paste" | feed, scraper, crawler | No board is named (AC 2.6). |
| Application System | Greenhouse, Lever and Ashby, in plain text | ATS, portal, logos | Only in step 01 and the frame meta line. |
| Eligibility | Eligibility; "roles you can be hired for" | fit, qualify, qualification | Rules: location, sponsorship, pay, hours, industry. |
| Unverified | Unverified | unknown, maybe, unclear | A rule the posting doesn't address. |
| Match | Match; "Strong core Match" | score, fit, rating | Separate from Eligibility. |
| Tailored Documents | Tailored Documents; "resume and cover letter" | custom CV, version, AI resume | Step 03 title uses the term. |
| Application | Application | submission (for the whole record) | Capitalised when it means the record. Lowercase "applications" only in the generic subhead phrase "five applications a day". |
| Confirmed Submission | Confirmed Submission | applied, sent, success | Needs evidence: confirmation page, application ID or confirmation email. |
| Blocked Application | Blocked Application; "marks it Blocked" | error, stuck, failed | Nine reasons, all in section 4. |
| Activation Gate | Activation Gate | onboarding, trial, setup | Five complete sample Applications plus the Career Profile. |
| Daily cap | daily cap; "up to five", "at most five" | quota, target, limit of five per day as a goal | Always framed as a ceiling. |
| Pause | Pause; "one switch stops all of your automation" | kill switch, emergency stop | |
| Cost ceiling | cost ceiling; "running costs" | price, plan, fee, free | It is the installation's running cost, not the reader's. |
| Outcome | "replies from employers" | status, result | The reader records them; Eve reads no inbox. |
| Operator | "the person who runs this installation" | admin, owner, team, we | The page never says "Operator". |
| Invite | invite; "invite-only"; "by invite" | invitation code, waitlist, beta | r1: "access request" moves to its own row. |
| Request access | "Request access" (button and dialog title); "request" (noun) in the dialog and to the Operator | join, apply, sign up, get on the list, waitlist, application (for the request) | r1. A private message to the Operator, never a list or a queue. "Application" stays reserved for job Applications. In specs and the Operator email: "access request". |
| Send request | "Send request" (button), "Sending request" (in flight) | submit, send, apply | r1. Same verb in both states. |
| Note | Note; "Note (optional)" | message, comment, cover letter, reason | r1. The optional free-text field, max 500 characters. |
| Visitor | "you" in the dialog; "the visitor" and their email address in the Operator email | user, lead, prospect, applicant, Candidate | r1. A visitor is not a Candidate until invited. |
| Operator | "the person who runs Eve" on the page and in the dialog; "you" in the Operator email and dashboard alert | admin, owner, team, we | r1. Page and dialog never say "Operator". "the person who runs this installation" stays in the approved `landing.access.invite`; new strings use the shorter "the person who runs Eve", which the PRD (AC 11.3) uses. |
| Email (setup) | "email isn't set up" | SMTP, mailer, outbox, Gmail app password | r1. Dashboard alert only. The existing `C-NOTIFY-1` keeps its own Gmail wording. |
| Sign in | Sign in (button), sign-in (noun) | log in, sign up, join, get started | r1: the page's actions are Sign in, the access jumps, Privacy and Request access. |

### Copy deck

Keys follow `screen.element.state` and are the design-spec r2 copy-slot IDs (the C-LAND-* IDs in the Notes column are retired in r2 and kept only for traceability to r0). Claim IDs (K-*) refer to the design-spec r2 claims table. r0 rows keep their r0 Gherkin column ("none"); the r2 design spec maps them to scenarios in its Copy slots table. r1 rows read "none yet" because `access-contact.feature` and `page-structure.feature` still describe the retired `mailto:` line (see Conflicts). Rows marked **Changed** differ from design-spec section 3.1 (r0); rows marked **r1** are new in this revision.

#### Page meta

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| landing.meta.title | `<title>` | default | Eve, the job assistant that asks instead of guessing | 60 | none | C-LAND-META-TITLE. K-ASK. **Changed** to follow the recommended headline (52 chars). Must be in the initial HTML (AC 9.1). |
| landing.meta.og_title | `og:title`, `twitter:title` | default | Eve, the job assistant that asks instead of guessing | 60 | none | C-LAND-META-TITLE. K-ASK. Same as the title. |
| landing.meta.description | `<meta name="description">` | default | Eve finds roles you can be hired for, writes resumes from your own record and applies up to five times a day. Access is by invite. | 155 | none | C-LAND-META-DESC. K-ELIG, K-DOCS, K-SUBMIT, K-CAP, K-INVITE. 131 chars. Unchanged. |
| landing.meta.og_description | `og:description`, `twitter:description` | default | Eve finds roles you can be hired for, writes resumes from your own record and applies up to five times a day. Access is by invite. | 155 | none | C-LAND-META-DESC. Same string as the meta description. |
| landing.meta.og_image_alt | `og:image:alt`, `twitter:image:alt` | default | The Eve wordmark above the line "Applies for you. Asks instead of guessing." | 120 | none | No design-spec ID. **New**, proposed C-LAND-META-IMG-ALT. K-SUBMIT, K-ASK. |

#### Public header

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| landing.skip.link | Skip link | focused | Skip to content | 24 | none | C-LAND-SKIP. |
| landing.header.access_link | Header text link | default | How access works | 18 | none | C-LAND-HDR-LINK. Hidden below 360px. Header link itself is design-spec open question 1. |
| landing.header.sign_in | Header outline button | signed out | Sign in | 12 | none | C-LAND-HDR-SIGNIN. K-INVITE. Goes to `/sign-in`. |
| landing.header.dashboard | Header outline button | `/about` with a session | Open dashboard | 16 | none | C-LAND-HDR-DASH. Goes to `/dashboard`. |

#### Hero

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| landing.hero.headline | Hero `h1` | default | Applies for you. Asks instead of guessing. | 48 | none | C-LAND-H1. K-SUBMIT, K-ASK. **Changed** from headline A. 42 chars, fits the 2-line (1280, 768) and 3-line (360) layouts sized for A's 40 chars. See Launch copy. |
| landing.hero.subhead | Hero subhead | default | Eve finds roles you can be hired for and writes resumes from your record. At most five applications a day. | 120 | none | C-LAND-SUB. K-ELIG, K-DOCS, K-CAP. 106 chars. **Changed**: 20 words, down from 33, to meet the 20-word subhead limit. The "stops and asks" clause now lives in the headline. |
| landing.hero.cta | Hero filled button | signed out | Sign in | 12 | none | C-LAND-CTA. K-INVITE. |
| landing.hero.cta_dashboard | Hero filled button | `/about` with a session | Open dashboard | 16 | none | C-LAND-HDR-DASH reused (design-spec open question 5). |
| landing.hero.access_link | Hero text link to `#access` | default | How access works | 18 | none | C-LAND-CTA-ACCESS. Trailing `ArrowDown` icon is decorative. |
| landing.hero.note | Muted line under buttons | default | Access is by invite only. There is no sign-up. | 60 | none | C-LAND-HERO-NOTE. K-INVITE, K-NOSIGNUP. Unchanged. |
| landing.hero.fragment_eligibility | Hero fragment F1 chip, `aria-hidden` | ≥ 1024px, after frame scene 2 | Passes Eligibility | 20 (3 words) | none yet (hero-frame.feature r2) | **r3.** 18 chars, 2 words. K-ELIG. The app's own phrase ("passes Eligibility", `entities/job-posting/model/copy.ts`). Not "Eligibility met": the frame shows Hours as Unverified, so not every rule is Met. |
| landing.hero.fragment_match | Hero fragment F2 chip, `aria-hidden` | all widths, after frame scene 3 | Strong core Match | 18 (3 words) | none yet | **r3.** 17 chars. K-MATCH. Same string as `landing.frame.match_badge`; render from that key. |
| landing.hero.fragment_confirmed | Hero fragment F3 stamp, `aria-hidden` | ≥ 768px, after frame scene 5 | Confirmed Submission | 20 (2 words) | none yet | **r3.** 20 chars, at the limit. K-CONFIRM. Same string as `landing.frame.status_confirmed`; render from that key. Claims nothing the frame doesn't show. |

#### Hero product frame (fictional example data only)

All frame strings describe a made-up person and job, sit under the visible "Example" strip, and are not product metrics. No figure from the owner's account appears anywhere on the page.

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| landing.frame.label | Frame strip | always visible | Example. Made-up company and role. | 40 | none | C-LAND-FRAME-LABEL. |
| landing.frame.role | Posting block | end state | Senior Frontend Engineer | 32 | none | C-LAND-F-ROLE. Fictional. |
| landing.frame.company | Posting block | end state | Quillmoor | 20 | none | C-LAND-F-COMPANY. Fictional; QA re-checks the name. |
| landing.frame.requisition | Posting block, mono | end state | QM-2047 | 10 | none | C-LAND-F-REQ. |
| landing.frame.meta | Posting block | end state | Remote, EMEA · USD 4,800 to 6,200 a month · Found on Ashby | 64 | none | C-LAND-F-META. Wraps at 360px. |
| landing.frame.eligibility_title | Eligibility block label | end state | Eligibility | 16 | none | C-LAND-F-ELIG-TITLE. |
| landing.frame.rule_location | Rule row | end state | Location / Met | 24 | none | C-LAND-F-RULES. Badge label from `entities/job-posting/model/copy.ts`. |
| landing.frame.rule_sponsorship | Rule row | end state | Sponsorship / Not applicable | 32 | none | C-LAND-F-RULES. Hidden below 768px. |
| landing.frame.rule_pay | Rule row | end state | Pay / Met | 24 | none | C-LAND-F-RULES. |
| landing.frame.rule_hours | Rule row | end state | Hours / Unverified | 24 | none | C-LAND-F-RULES. K-UNVER. |
| landing.frame.rule_industry | Rule row | end state | Industry / Met | 24 | none | C-LAND-F-RULES. Hidden below 768px. |
| landing.frame.match_badge | Match block | end state | Strong core Match | 24 | none | C-LAND-F-MATCH. K-MATCH. |
| landing.frame.match_line | Match block | end state | 4 of 5 core responsibilities backed by a fact (80%). | 64 | none | C-LAND-F-MATCH-LINE. Fictional; design-spec open question 3. |
| landing.frame.fact_label | Resume block | end state | From your Career Profile | 32 | none | C-LAND-F-FACT-LABEL. |
| landing.frame.fact | Resume block quote | end state | Led the move of a checkout app from Angular to React and cut the bundle from 1.4 MB to 610 KB. | 110 | none | C-LAND-F-FACT. Fictional. |
| landing.frame.line_label | Resume block | end state | In the tailored resume | 32 | none | C-LAND-F-LINE-LABEL. |
| landing.frame.line | Resume block quote, four chunks | end state | Led a checkout rebuild / in React, / cutting the bundle / from 1.4 MB to 610 KB. | 90 | none | C-LAND-F-LINE. K-DOCS. Same facts and numbers as the fact, new wording. Slashes mark chunk breaks, not visible text. |
| landing.frame.status_label | Status block label | end state | Status | 12 | none | Design spec 4.2 markup string with no ID. **New**, proposed C-LAND-F-STATUS-LABEL. |
| landing.frame.status_prepared | Status badge | start state | Prepared for you | 24 | none | C-LAND-F-STATUS-1. Hidden in the end state. |
| landing.frame.status_confirmed | Status badge | end state | Confirmed Submission | 24 | none | C-LAND-F-STATUS-2. K-CONFIRM. |
| landing.frame.evidence | Status block | end state | Confirmed by confirmation page | 40 | none | C-LAND-F-EVIDENCE. K-CONFIRM. |
| landing.frame.mail_from | Email card | end state | Eve | 8 | none | C-LAND-F-MAIL-FROM. |
| landing.frame.mail_time | Email card | end state | 10:42 | 5 | none | C-LAND-F-MAIL-TIME. Tabular figures. |
| landing.frame.mail_subject | Email card | end state | Applied: Senior Frontend Engineer at Quillmoor (QM-2047) | 80 | none | C-LAND-F-MAIL-SUBJECT. K-EMAIL. One line, ellipsis. Matches the real E1 subject format. |
| landing.frame.mail_preheader | Email card | end state | Your Application was submitted and the employer's receipt is confirmed. | 110 | none | C-LAND-F-MAIL-PRE. K-EMAIL, K-CONFIRM. Two lines max. |
| landing.frame.replay | Ghost button, visible text | motion allowed | Replay | 10 | none | C-LAND-REPLAY. Hidden under reduced motion. |
| landing.frame.paused | Muted label beside Replay | paused by hover | Paused | 10 | none | C-LAND-PAUSED. `aria-hidden`. |

#### Section 3: How Eve works

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| landing.steps.title | Section `h2` | default | How Eve works | 32 | none | C-LAND-STEPS-TITLE. |
| landing.steps.step_1_title | Step 01 `h3` | default | Find postings | 32 | none | C-LAND-STEP-1-T. K-DISC. |
| landing.steps.step_1_body | Step 01 sentence | default | Eve reads employer job boards on Greenhouse, Lever and Ashby, remote job boards, and any link you paste. | 220 | none | C-LAND-STEP-1-B. K-DISC, K-PASTE. |
| landing.steps.step_2_title | Step 02 `h3` | default | Check Eligibility and Match | 32 | none | C-LAND-STEP-2-T. K-ELIG. |
| landing.steps.step_2_body | Step 02 sentence | default | It checks each posting against your rules for location, sponsorship, pay, hours and industry, then against your Career Profile. Rules a posting doesn't address are marked Unverified. | 220 | none | C-LAND-STEP-2-B. K-ELIG, K-UNVER, K-MATCH. |
| landing.steps.step_3_title | Step 03 `h3` | default | Write Tailored Documents | 32 | none | C-LAND-STEP-3-T. K-DOCS. |
| landing.steps.step_3_body | Step 03 sentence | default | It writes a resume and cover letter for each role from your Career Profile alone. It can reorder and rephrase your facts. It never invents skills, metrics, dates, titles or qualifications. | 220 | none | C-LAND-STEP-3-B. K-DOCS. |
| landing.steps.step_4_title | Step 04 `h3` | default | Apply | 32 | none | C-LAND-STEP-4-T. K-SUBMIT. |
| landing.steps.step_4_body | Step 04 sentence | default | It fills in the form and submits it, at most five times a day. An Application counts as a Confirmed Submission only with evidence such as a confirmation page or an application ID. | 220 | none | C-LAND-STEP-4-B. K-SUBMIT, K-CAP, K-CONFIRM. |
| landing.steps.step_5_title | Step 05 `h3` | default | Report by email | 32 | none | C-LAND-STEP-5-T. K-EMAIL. |
| landing.steps.step_5_body | Step 05 sentence | default | You get an email for every Confirmed Submission and every Blocked Application, with links to the exact documents and answers used. | 220 | none | C-LAND-STEP-5-B. K-EMAIL. |

#### Section 4: When Eve stops and asks

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| landing.stops.title | Section `h2` | default | When Eve stops and asks | 32 | none | C-LAND-STOPS-TITLE. K-ASK. |
| landing.stops.intro | Section intro | default | Some answers belong to you. When Eve reaches one, it pauses that Application, marks it Blocked and emails you. It doesn't guess. | 200 | none | C-LAND-STOPS-INTRO. K-ASK, K-BLOCKED, K-EMAIL. |
| landing.stops.reason_answer | List item | default | A required question with no Approved Answer yet | 70 | none | C-LAND-STOPS-1. K-BLOCKED. **Changed** from "A required question you haven't answered yet" to use the glossary term and the app's Blocked reason. |
| landing.stops.reason_login | List item | default | A login to an employer site | 70 | none | C-LAND-STOPS-2. K-BLOCKED. |
| landing.stops.reason_verification | List item | default | Email verification | 70 | none | C-LAND-STOPS-3. K-BLOCKED. |
| landing.stops.reason_captcha | List item | default | A CAPTCHA | 70 | none | C-LAND-STOPS-4. K-BLOCKED. |
| landing.stops.reason_assessment | List item | default | An assessment or test | 70 | none | C-LAND-STOPS-5. K-BLOCKED. |
| landing.stops.reason_declaration | List item | default | A declaration you would have to sign | 70 | none | C-LAND-STOPS-6. K-BLOCKED. |
| landing.stops.reason_personal_data | List item | default | A request for personal data, such as bank details or an ID number | 70 | none | C-LAND-STOPS-7. K-BLOCKED. |
| landing.stops.reason_same_company | List item | default | A second application at the same company | 70 | none | C-LAND-STOPS-8. K-BLOCKED. |
| landing.stops.reason_form | List item | default | A form it can't finish | 70 | none | C-LAND-STOPS-9. K-BLOCKED. |
| landing.stops.close | Line after the list | default | Eve doesn't create accounts, solve CAPTCHAs, take assessments or sign declarations for you. | 110 | none | C-LAND-STOPS-CLOSE. K-NEVER. |

#### Section 5: Limits you control

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| landing.limits.title | Section `h2` | default | Limits you control | 32 | none | C-LAND-LIMITS-TITLE. |
| landing.limits.intro | Left-column intro | default | Nothing goes out on its own until you've checked Eve's work. | 80 | none | C-LAND-LIMITS-INTRO. K-GATE. |
| landing.limits.cap_term | `dt` | default | Daily cap | 20 | none | C-LAND-LIMIT-1-T. K-CAP. |
| landing.limits.cap_value | `dd` | default | Up to five automatic Applications a day. It's a ceiling, not a target. | 120 | none | C-LAND-LIMIT-1-B. K-CAP. |
| landing.limits.gate_term | `dt` | default | Activation Gate | 20 | none | C-LAND-LIMIT-2-T. K-GATE. |
| landing.limits.gate_value | `dd` | default | You approve your Career Profile and five complete sample Applications before Eve sends anything by itself. | 120 | none | C-LAND-LIMIT-2-B. K-GATE. |
| landing.limits.pause_term | `dt` | default | Pause | 20 | none | C-LAND-LIMIT-3-T. K-PAUSE. |
| landing.limits.pause_value | `dd` | default | One switch stops all of your automation until you turn it back on. | 120 | none | C-LAND-LIMIT-3-B. K-PAUSE. |
| landing.limits.cost_term | `dt` | default | Cost ceiling | 20 | none | C-LAND-LIMIT-4-T. K-COST. |
| landing.limits.cost_value | `dd` | default | Running costs are capped at USD 50 a month. Paid automation pauses before that limit is crossed. | 120 | none | C-LAND-LIMIT-4-B. K-COST. |
| landing.limits.outcome_term | `dt` | default | Outcomes | 20 | none | C-LAND-LIMIT-5-T. K-OUTCOME. |
| landing.limits.outcome_value | `dd` | default | You record replies from employers yourself. Eve doesn't read your inbox. | 120 | none | C-LAND-LIMIT-5-B. K-OUTCOME. |

#### Section 6: How access works

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| landing.access.title | Section `h2` | default | How access works | 32 | none | C-LAND-ACCESS-TITLE. Focus target after the in-page jump. |
| landing.access.invite | Paragraph | default | Eve is invite-only. The person who runs this installation invites people by their Google account email. | 140 | none | C-LAND-ACCESS-1. K-INVITE (unshipped, blocks release). |
| landing.access.no_signup | Paragraph | default | There's no sign-up form and no waitlist. Without an invite, sign-in won't let you in. | 140 | none | C-LAND-ACCESS-2. K-NOSIGNUP. |
| landing.access.request_note | Paragraph 3, beside the button | always (mailer state never changes it) | No invite? Ask the person who runs Eve. They decide on invites. | 70 (12 words) | none yet | **r1**, replaces `contact_note`. K-INVITE. 63 chars, 12 words. Lead-in to the button; ends without a link and doesn't repeat "Request access". No reply promise, no time. |
| landing.access.request_button | Outline button, opens S2 | always | Request access | 16 | none yet | **r1**, replaces `contact_link`. PRD AC 1.2, 6.9, 11.1. Never filled. Must equal `landing.request.title`. |
| landing.access.signed_invite | Paragraph | default | Got an invite? Sign in with the Google account it was sent to. | 140 | none | C-LAND-ACCESS-3. K-INVITE. |
| landing.access.data_line | Muted line | default | Eve sends career data to an AI provider only after you approve that provider and its terms. The {privacy_link} has the details. | 150 | none | C-LAND-ACCESS-DATA. K-AI. |
| landing.access.privacy_link | Inline link to `/privacy` | default | Privacy page | 16 | none | C-LAND-ACCESS-DATA link text. |
| landing.access.cta | Closing filled button | signed out | Sign in | 12 | none | C-LAND-ACCESS-CTA. K-INVITE. |
| landing.access.cta_dashboard | Closing filled button | `/about` with a session | Open dashboard | 16 | none | C-LAND-HDR-DASH reused (design-spec open question 5). |

#### Request access dialog (S2), r1

All rows are **r1**. Word counts exclude placeholders. `{privacy_link}` renders `landing.request.privacy_link` plus the sr-only `landing.request.privacy_link_new_tab`. Plural messages use ICU MessageFormat with `count` as a number, never string concatenation.

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| landing.request.title | Dialog header title | every state | Request access | 32 | none yet | PRD AC 11.1. Equals `landing.access.request_button`. |
| landing.request.close_label | Close icon button, sr-only name | every state | Close | 12 | none yet | Same word as `success_close`. |
| landing.request.intro | First body line, `aria-describedby` | idle, submitting, errors | Your request goes to the person who runs Eve. They decide who gets an invite. | 90 (16 words) | none yet | K-INVITE, K-REQUEST. 77 chars, 15 words. No reply promise, no list. Hidden in the success state. |
| landing.request.email_label | Email field label | always | Email | 12 | none yet | PRD AC 11.28. |
| landing.request.email_placeholder | Email field placeholder | field empty | name@example.com | 32 | none yet | Reserved example domain (RFC 2606). Same address as the format error, so the hint and the fix agree. |
| landing.request.email_error_required | Inline field error | submit with empty email | Enter your email address. | 48 (8 words) | none yet | 4 words. |
| landing.request.email_error_format | Inline field error | fails AC 11.5 after trimming | Enter an email like name@example.com | 48 (8 words) | none yet | PRD AC 11.7 verbatim. No trailing period, matching the PRD. |
| landing.request.email_error_too_long | Inline field error | over 254 chars after trimming | Email is too long. Use a shorter address. | 48 (8 words) | none yet | 8 words. No number. |
| landing.request.note_label | Note field label | always | Note (optional) | 20 | none yet | PRD AC 11.28. |
| landing.request.note_hint | Helper under the note | count below 400 | Who you are, or how you heard about Eve. | 60 (10 words) | none yet | 9 words. Doesn't repeat "optional". |
| landing.request.note_counter | Remaining count | count 400 to 500 | `{count, plural, one {# character left} other {# characters left}}` | 24 (3 words) | none yet | Renders "100 characters left" to "1 character left" to "0 characters left". `count` = 500 minus code points after trimming (Designer note to Architect, item 6). Not live. |
| landing.request.note_counter_over | Over count, destructive | count above 500 | `{count, plural, one {# character too many} other {# characters too many}}` | 28 (4 words) | none yet | "1 character too many". `count` = code points minus 500. |
| landing.request.note_error_too_long | Inline field error | submit with note over 500 | Keep the note to 500 characters or fewer. | 48 (8 words) | none yet | 8 words. **Differs from PRD AC 11.7** ("Keep the note under 500 characters"), because 500 is allowed and "under 500" says 499. See Conflicts, item 4. |
| landing.request.honeypot_label | Hidden field label | always in DOM, `aria-hidden` | Leave this field empty | 28 (5 words) | none yet | 4 words. No email, name, company, website, url or phone. People and assistive tech never reach it. |
| landing.request.privacy_notice | Notice above the actions | form | Eve stores only your email and note, for 90 days, and uses them only to reply. Your IP address is hashed and kept 24 hours to limit abuse. {privacy_link} | 170 (20 words) | none yet | K-RETAIN. 28 words plus the link, 144 chars before it. **Over the 20-word budget**; see Conflicts, item 1. Matches prd.r2 AC 11.20 and 11.21: only the email and note (plus the received time and delivery status, which the Privacy page lists), 90 days, only to reply, IP hashed and deleted after 24 hours. No "we" (voice rule), so it doesn't reuse the AC 11.21 sentence. |
| landing.request.privacy_link | Inline link to `/privacy`, new tab | form | Privacy | 12 | none yet | PRD AC 11.21. `target="_blank" rel="noopener"`. |
| landing.request.privacy_link_new_tab | sr-only suffix inside the link | form | , opens in a new tab | 24 (5 words) | none yet | Accessible name "Privacy, opens in a new tab". Leading comma and space are part of the string. |
| landing.request.cancel | Ghost button | idle, errors, submitting | Cancel | 12 | none yet | PRD AC 11.1. |
| landing.request.submit | Filled button | idle, errors | Send request | 16 | none yet | PRD AC 11.1. |
| landing.request.submit_pending | Filled button, progressive label | submitting | Sending request… | 18 | none yet | Same verb as `submit`. The ellipsis character (U+2026) follows the app's in-flight labels ("Saving…", "Approving…"). Shares a grid cell with `submit` so the width doesn't change. |
| landing.request.success_heading | Success heading | 2xx, real or fake | Request sent | 24 (4 words) | none yet | PRD AC 11.3, first sentence, without the period because it's a heading. |
| landing.request.success_body | Success body | 2xx, real or fake | The person who runs Eve will see it. | 60 (12 words) | none yet | PRD AC 11.3, second sentence. K-REQUEST. 8 words. No reply promise, no reply time, no list, position or count. True when the mailer is unconfigured, because the request waits and sends later (AC 11.16). Fake success (honeypot, under 3 s, coalesced, mailer unconfigured) shows these exact strings. |
| landing.request.success_close | Outline button | success | Close | 12 | none yet | Same word as `close_label`. |
| landing.request.error_network | Dialog toast, destructive, persistent, with action (r3; was alert panel) | no response, 15 s timeout, 5xx | Couldn't send your request. What you typed is still here. | 70 (12 words; 2 lines at 324px) | none yet | **r3:** toast id `request-access-send`; wording unchanged, fits 2 lines. 10 words. Says what happened and that values are kept; the action sits on `landing.request.retry`, so "Try again" appears once. **Differs from PRD AC 11.4** ("Couldn't send your request. Try again."); see Conflicts, item 3. |
| landing.request.retry | Toast action button (r3; was outline `sm` button in the panel) | network error, chunk load error | Try again | 12 | none yet | **r3:** only on the `error_network` and `error_load` toasts. Pressing it dismisses the toast. Resends the same values (or re-imports the chunk). |
| landing.request.error_rate_ip | Dialog toast, warning, persistent, no action (r3; was alert panel) | 429 `rate_limited_ip` | Too many requests from this network. Try again later. | 70 (12 words; 2 lines at 324px) | none yet | **r3:** toast id `request-access-send`. PRD AC 11.8 verbatim. 9 words. "Try again" appears once, because this panel has no button. |
| landing.request.error_rate_global | Dialog toast, warning, persistent, no action (r3; was alert panel) | 429 `rate_limited_global` | Eve can't take more requests today. Try again tomorrow. | 70 (12 words; 2 lines at 324px) | none yet | **r3:** toast id `request-access-send`. PRD AC 11.9 verbatim. 9 words. Distinct from the per-IP message: it names the day, not the network. "Today" ends at 00:00 UTC (01:00 WAT); the copy doesn't name the hour. |
| landing.request.error_rejected | Dialog toast, destructive, persistent, no action (r3; was alert panel) | other 4xx (403 Origin, 413, unknown field) | This page couldn't send your request. Reload the page and send it again. | 80 (14 words; 3 lines at 324px) | none yet | **r3:** toast id `request-access-send`. 72 chars fits in 2 lines, within the 3-line budget; no shortening needed. 13 words. No internal code. Reload is the one useful step; the page has no `mailto:`. |
| landing.request.error_load | Dialog toast, destructive, persistent, with action (r3; was alert panel) | lazy chunk failed | The request form couldn't load. | 48 (10 words; 2 lines at 324px) | none yet | **r3:** toast id `request-access-load`. 5 words. Paired with `landing.request.retry`. Nothing technical. |
| landing.request.toast_region_label | Dialog toaster `containerAriaLabel`, A only | dialog open, with or without a toast | Problems sending | 3 words | none yet | **r3.** 2 words. Names the region by what appears in it. Not "Notifications". Read when a screen-reader user lists landmarks or enters the region. |

#### App toasts (Sonner, app-wide), r3

Accessible names only; no visible text. Every existing toast message keeps its wording (design-spec.r3 F10).

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| app.toast.region_label | App toaster `containerAriaLabel`, A only | every page with the app toaster | Messages | 2 words | none (EPIC-0001 shell Gherkin r-next) | **r3.** Replaces Sonner's default "Notifications". |
| app.toast.close_label | Close button name on every toast, app and dialog, A only | toast visible | Close message | 3 words | none | **r3.** Replaces the hardcoded "Close toast" in `shared/ui/toast.tsx`. Names what closes, without the jargon word "toast". The X icon is decorative. |

#### Operator email: `access_request` outbox kind, r1

Sent only to `NOTIFY_TO`, never to the visitor (AC 11.17, 11.18). Plain text; the note is inserted as text and never as HTML. No sign-in link, no IP address, no Operator address in any visitor-facing place. Times use the slice 6 WAT format, for example `21 Oct 2026, 14:05 WAT`. Placeholders: `{visitor_email}` is the validated, trimmed address as typed; `{note}` is the stored note; `{count}` is the number of requests coalesced into this email (AC 11.19).

| Key | Part | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| email.access_request.subject | Subject | always | Eve access request from {visitor_email} | 300 | none yet | PRD AC 11.18 verbatim. Same subject when coalesced, so it threads. |
| email.access_request.reply_to | `Reply-To` header | always | {visitor_email} | 254 | none yet | Not visible copy. Lets the Operator reply from their mail client. |
| email.access_request.intro | Body line 1 | always | {visitor_email} asked for access to Eve. | 300 | none yet | |
| email.access_request.note_heading | Body label | always | Note | 8 | none yet | |
| email.access_request.note_none | Body, under the label | note empty | No note. | 12 | none yet | |
| email.access_request.received | Body line | single request | Received {received_time_wat} | 40 | none yet | |
| email.access_request.coalesced | Body line, replaces `received` | `count` of 2 or more | `{count} requests from this address in 24 hours. Notes are below, oldest first.` | 90 | none yet | `count` is always 2 or more here, so no plural form. Each note follows as `{n}. {received_time_wat}` on one line, then the note, or `No note.`. |
| email.access_request.coalesced_capped | Body line, after the notes | more than 5 notes | Only the first 5 notes are included. | 40 | none yet | AC 11.19 caps appended notes at 5. |
| email.access_request.no_email_sent | Body line | always | Eve hasn't emailed {visitor_email}. Replying to this message goes to them. | 300 | none yet | States that the visitor got nothing from Eve, not even a confirmation, and how to answer. |
| email.access_request.footer | Body, last line | always | You get this because your server's NOTIFY_TO setting points to this address. | 90 | none yet | Names the setting so the Operator can change it. |

Assembled single-request body:

```
{visitor_email} asked for access to Eve.

Note
{note}

Received {received_time_wat}

Eve hasn't emailed {visitor_email}. Replying to this message goes to them.

You get this because your server's NOTIFY_TO setting points to this address.
```

Assembled coalesced body (`count` = 3):

```
{visitor_email} asked for access to Eve.

3 requests from this address in 24 hours. Notes are below, oldest first.

1. 21 Oct 2026, 14:05 WAT
{note 1}

2. 21 Oct 2026, 16:40 WAT
No note.

3. 22 Oct 2026, 09:12 WAT
{note 3}

Eve hasn't emailed {visitor_email}. Replying to this message goes to them.

You get this because your server's NOTIFY_TO setting points to this address.
```

#### Dashboard alert: unsent access requests, r1

Shown on Home under the Automation status card, beside `C-NOTIFY-1`, using the same warning alert. Per prd.r2 OQ7 (confirmed), it shows to every signed-in session until EPIC-0002 adds an Operator role; then only to the Operator. It shows a count only, never a visitor's email or note (AC 11.23). It goes away when no access request is waiting or failed.

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| dashboard.access_requests.title_waiting | Alert title | mailer unconfigured, ≥1 waiting row | Access requests are waiting | 40 | none yet | |
| dashboard.access_requests.text_waiting | Alert text | mailer unconfigured | `{count, plural, one {# access request is waiting because email isn't set up.} other {# access requests are waiting because email isn't set up.}} Eve stored them and sends them once Gmail is set up in the server's environment. Eve deletes unsent requests after 90 days.` | 260 | none yet | Contains the PRD AC 11.16 sentence with the count folded in. Gives the fix and the 90-day deadline (AC 11.20). |
| dashboard.access_requests.title_failed | Alert title | ≥1 access-request email failed every attempt | An access request email didn't send | 40 | none yet | Follows `C-NOTIFY-1` "An email didn't send". |
| dashboard.access_requests.text_failed | Alert text | failed | `{count, plural, one {# access request couldn't be emailed to you from your Gmail account.} other {# access requests couldn't be emailed to you from your Gmail account.}} The requests are stored, but Eve won't try those emails again. Check the Gmail app password in the server's environment.` | 260 | none yet | Failed rows are never resent (AC 11.15), so the copy says so instead of implying a later send. When both states apply, show `waiting` only: fixing the setup is the first step. |

#### Operator email: `access_request_cap` outbox kind, r2

Resolves architecture.r1 `BLOCKER[copywriter]` (cap alert). Sent once per UTC day to `NOTIFY_TO` only, on the first refusal after 50 accepted requests (AC 11.9, architecture.r1 7.8). Plain text, no HTML, no link, no `Reply-To`. It carries no visitor data: no email, note, IP or count of refused requests. Placeholders: `{cap_date}` is the row's `wat_day` (the UTC date of the cap), formatted `21 Oct 2026`; `{limit}` is the configured global cap (default 50, a deploy setting per prd.r2). `{reset_time_wat}` is fixed at `01:00 WAT` (00:00 UTC).

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| email.access_request_cap.subject | Subject | always | Eve reached its daily limit of access requests on {cap_date} | 90 | request-access.feature:678 | Names the date so each day's alert is distinct in the inbox. |
| email.access_request_cap.intro | Body line 1 | always | Eve accepted {limit} access requests on {cap_date} (UTC), the most it takes in one day. | 120 | request-access.feature:678 | `limit` is always 2 or more, so no plural form. |
| email.access_request_cap.refused | Body line 2 | always | Further requests that day were refused. Those visitors saw "Eve can't take more requests today. Try again tomorrow." | 140 | request-access.feature:655 | Quotes `landing.request.error_rate_global` exactly; render from that key, not a copy. |
| email.access_request_cap.stored | Body line 3 | always | The {limit} accepted requests are stored and reach you as usual. Refused requests were not stored. | 120 | none yet | Refused requests are dropped before storage (architecture.r1 7.4, step 5). |
| email.access_request_cap.reset | Body line 4 | always | Requests open again at {reset_time_wat} (00:00 UTC). | 60 | request-access.feature:672 | |
| email.access_request_cap.no_action | Body line 5 | always | You don't need to do anything. | 40 | none yet | The limit is a deploy setting; the copy doesn't suggest changing it. |
| email.access_request_cap.footer | Body, last line | always | You get this because your server's NOTIFY_TO setting points to this address. | 90 | none yet | Same string as `email.access_request.footer`. |

Assembled body (`cap_date` = 21 Oct 2026, `limit` = 50):

```
Subject: Eve reached its daily limit of access requests on 21 Oct 2026

Eve accepted 50 access requests on 21 Oct 2026 (UTC), the most it takes in one day.

Further requests that day were refused. Those visitors saw "Eve can't take more requests today. Try again tomorrow."

The 50 accepted requests are stored and reach you as usual. Refused requests were not stored.

Requests open again at 01:00 WAT (00:00 UTC).

You don't need to do anything.

You get this because your server's NOTIFY_TO setting points to this address.
```

#### Operator email: `access_request` additions, r2

Architecture.r1 7.9 numbers each coalesced note with its WAT time. r1 described that format only in a Notes cell; r2 gives it a key. Every r1 `email.access_request.*` string is unchanged, including `coalesced` ("{count} requests from this address in 24 hours. Notes are below, oldest first.").

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| email.access_request.coalesced_item | Body line before each note | `count` of 2 or more, first 5 notes | {n}. {received_time_wat} | 40 | none yet | `n` runs 1 to 5, oldest first. The note or `email.access_request.note_none` follows on the next line, then a blank line. Matches the r1 assembled coalesced body. |

#### Privacy page: access requests paragraph, r2

Resolves architecture.r1 `BLOCKER[copywriter]` (Privacy paragraph) and design-spec r2 K-RETAIN's missing paragraph. One heading and one paragraph added to `/privacy` (prd.r2 AC 11.21; the only Privacy page change in scope). Same four facts as `landing.request.privacy_notice`: only email and note stored, 90 days, used only to reply, IP hashed for 24 hours to limit abuse. Adds what AC 11.21 requires on this page: the request is emailed to the person who runs Eve, nothing goes to anyone else, and the visitor gets no email from Eve. No "we" (voice rule). K-RETAIN stays release-gated until the deletion job ships.

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| privacy.access_requests.heading | Privacy page section heading | default | Access requests | 30 | none yet | Same heading level as the page's other sections. |
| privacy.access_requests.body | Privacy page paragraph | default | When you request access from the home page, Eve stores only your email address and your note, with the time it arrived and whether it was emailed. It emails them to the person who runs this installation and to no one else. They are used only to reply to you, and Eve deletes them after 90 days. Eve doesn't email you, not even a confirmation; any reply comes from that person. Your IP address is hashed, kept 24 hours to limit abuse, then deleted. | 520 | none yet | AC 11.20, 11.21. "The time it arrived and whether it was emailed" is the received time and delivery status the r1 notice note promised the Privacy page would list. "This installation" matches the approved section 6 phrase; the page is read outside the dialog. |

#### Footer

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| landing.footer.privacy | Footer link | default | Privacy | 12 | none | C-LAND-FOOT-PRIVACY. |

Words that never appear on the page, the dialog, the frame or the meta tags (design spec 3.1): sign up (as an action), join, waitlist (except "no waitlist"), queue, list or position (for access requests), any reply time, free, trial, pricing, plan, team, interview guaranteed, faster, save time, LinkedIn, Workday, browser extension, testimonials, logos, and any count or percentage outside the labelled frame.

### Launch copy

The landing page is the launch surface. Growth is disabled, so this deck owns the headline.

**Recommended**

- Headline (7 words): **Applies for you. Asks instead of guessing.** Key `landing.hero.headline`, C-LAND-H1.
- Subheadline (20 words): Eve finds roles you can be hired for and writes resumes from your record. At most five applications a day. Key `landing.hero.subhead`, C-LAND-SUB.
- CTA (2 words): Sign in. Key `landing.hero.cta`, C-LAND-CTA. Secondary link: How access works.

Why this headline. It keeps option A's shape and rhythm, which the layout, the meta title and the frame story were built around. It fixes one word that made A untrue. "Asks before it guesses" implies Eve guesses after asking. CONTEXT.md says the opposite: "The assistant never guesses an answer". "Instead of" states the rule exactly. The first half carries the capability (K-SUBMIT), the second half carries the restraint (K-ASK), and the subhead adds Eligibility, the Career Profile and the cap. A visitor who reads only the hero meets three of the four PRD goal facts. The fourth, invite-only, sits in the note directly below the buttons.

**Shortlist**

Scored 1 to 5 on voice (calm, exact, trustworthy), truthfulness (matches a shipped claim with no implied extra) and memorability. Total out of 15.

| # | Headline | Words | Voice | Truth | Memory | Total | Claims | Note |
|---|---|---|---|---|---|---|---|---|
| 1 | Applies for you. Asks instead of guessing. | 7 | 5 | 5 | 4 | **14** | K-SUBMIT, K-ASK | Recommended. A with the "guesses" problem removed. |
| 2 | Applies for you. Asks before it guesses. (PRD A) | 7 | 5 | 3 | 5 | 13 | K-SUBMIT, K-ASK | Catchiest, but implies Eve eventually guesses. |
| 3 | Applies where you're eligible. Stops where you're needed. | 8 | 4 | 5 | 3 | 12 | K-ELIG, K-SUBMIT, K-ASK | Most exact. The parallel pair reads a little constructed. |
| 4 | Five careful applications a day. (PRD B) | 5 | 4 | 4 | 4 | 12 | K-CAP | Exact number. "Careful" names a feeling, not a mechanism. Leads with the limit, not what Eve does. |
| 5 | Applies from your record. Five a day, at most. | 9 | 5 | 5 | 2 | 12 | K-DOCS, K-SUBMIT, K-CAP | Fully true and calm. Reads like a spec line. |
| 6 | The job assistant that won't make things up. (PRD D) | 8 | 3 | 4 | 4 | 11 | K-DOCS | Defensive. Raises the fear of invented claims before saying what Eve does. "Job assistant" duplicates the meta title. |
| 7 | Every line on your resume, traced to your record. (PRD C) | 9 | 4 | 3 | 3 | 10 | K-DOCS | "Traced" suggests per-line provenance links in the product. No claim covers that. |

Rejected before scoring: "Your record, your rules, five a day" (forced rule of three) and anything with "AI", "autopilot" or "save time" (banned or untrue to the voice).

**Section copy.** Sections 3 to 6 use the strings in the Copy deck above, in page order: How Eve works, When Eve stops and asks, Limits you control, How access works.

### Accessibility text

| Key | Element | Text | Notes |
|---|---|---|---|
| landing.a11y.home_link | Header and footer wordmark link, `aria-label` | Eve, home | From design spec section 9. No C-LAND ID; **New**, proposed C-LAND-HOME-NAME. |
| landing.a11y.header_nav | Header `nav`, `aria-label` | Page | Design spec section 9. |
| landing.a11y.replay | Replay button, `aria-label` | Replay animation | C-LAND-REPLAY-NAME. Announced as "Replay animation, button". |
| landing.a11y.frame_summary | Visually hidden paragraph before the frame | Example with a made-up company. Eve finds a Senior Frontend Engineer posting at Quillmoor on Ashby. Location, pay and industry are met, sponsorship doesn't apply to a remote role, and hours are Unverified because the posting doesn't say. The posting is a strong core Match. A line in the tailored resume rephrases a fact from the Career Profile and keeps the same numbers. The Application becomes a Confirmed Submission, backed by a confirmation page, and Eve sends an email: "Applied: Senior Frontend Engineer at Quillmoor". | C-LAND-FRAME-SR, verbatim from design spec 4.7. K-DISC, K-ELIG, K-UNVER, K-MATCH, K-DOCS, K-CONFIRM, K-EMAIL. |
| landing.meta.og_image_alt | Social preview image alt | The Eve wordmark above the line "Applies for you. Asks instead of guessing." | See Page meta. |
| landing.access.request_button | Accessible name | Request access | r1. Visible text is the name; no `aria-label`. Has `aria-haspopup="dialog"`. |
| landing.request.title | Dialog `aria-labelledby` | Request access | r1. Announced as "Request access, dialog". |
| landing.request.intro | Dialog `aria-describedby` | Your request goes to the person who runs Eve. They decide who gets an invite. | r1. |
| landing.request.close_label | Close icon button name | Close | r1. `XIcon` is decorative. |
| landing.request.privacy_link + privacy_link_new_tab | Link accessible name | Privacy, opens in a new tab | r1. Suffix is sr-only inside the link. |
| landing.request.note_counter | In the note's `aria-describedby`, not live | e.g. "57 characters left" | r1. Read on focus only. |
| landing.request.honeypot_label | Hidden field label | Leave this field empty | r1. Field and label are `aria-hidden`, `tabindex="-1"`, off-screen. |
| status region | Polite live region text | Success only (r3): "Request sent. The person who runs Eve will see it." | r3: errors moved to the dialog toast and are no longer mirrored here, so each error is read once, from the toast. The heading and body join with ". ". |
| landing.request.toast_region_label | Dialog toaster region name | Problems sending | r3. Polite live region; each toast's text is announced once from here. |
| app.toast.region_label | App toaster region name | Messages | r3. Replaces Sonner's "Notifications". |
| app.toast.close_label | Toast close button name | Close message | r3. On every toast. Toast action buttons need no extra name: the visible "Try again" (`landing.request.retry`) is the name. |

Retired in r1: `landing.a11y.contact_link` (no `mailto:` link exists).

Hidden from assistive tech, no text needed: the hero frame (`aria-hidden`, `inert`), the frame strip dots, the "Paused" label, every Lucide icon in section 4 and on buttons (decorative, text sits beside each), the hero `ArrowDown`, the footer outline wordmark SVG, and (r1) the dialog's `CircleAlert`, `CircleCheck`, `Clock` and `WifiOff` icons. r3 adds: the toast tone icons, the toast close button's X, the hero gradient field, the four hero fragments (their chip labels are visible but `aria-hidden`), I-STEP-1 to I-STEP-5, I-STOPS, I-LIMITS, and the Stops icon discs. design-spec.r3 makes none of them meaningful, so none gets alt text or a name.

### Conflicts

**Gherkin.** Pending the Gherkin r1 revision (the Gherkin writer is revising in parallel). Until then these scenarios assert retired copy and fail by design against this deck:

- `BLOCKER[gherkin]: access-contact.feature` (whole file) asserts `landing.access.contact_note` "No invite? You can email the person who runs Eve at ops@eve.example.", the `mailto:` `landing.access.contact_link`, its accessible name, its omission when the address is unset, and "the page holds no text input, form or submit control" (line 94). Proposed: replace with request-access scenarios that assert `landing.access.request_note` "No invite? Ask the person who runs Eve. They decide on invites.", the outline button `landing.access.request_button` "Request access" between `no_signup` and `signed_invite`, the `landing.request.*` strings in this deck, and the absence of any `mailto:`. Reason: prd.r2 Open question 1 and AC 11.1.
- `BLOCKER[gherkin]: page-structure.feature:115` "The page offers only sign-in, in-page jumps, Privacy and the contact email as actions", with line 116 allowing `a "mailto:" address from deploy config` and line 117 forbidding "a request-invite form". Proposed: "The page offers only sign-in, in-page jumps, Privacy and Request access as actions"; every link goes to "/sign-in", "/", "/privacy" or "#access"; the one button that opens a dialog is "Request access"; no `mailto:` exists; no control offers sign-up, a waitlist, pricing or payment. Reason: prd.r2 AC 1.2, 11.1, 11.22.
- Unchanged and still valid: `truthfulness.feature:111` and `:116` ("waitlist" only as "no waitlist", "sign-up" only in the two approved strings). No r1 string uses either word.

**PRD wording.** Recorded for the PM. The deck uses the copy below; the PM confirms or reverts.

1. `BLOCKER[designer]: landing.request.privacy_notice` is 28 words plus the link, against a 20-word budget. The brief requires four facts (only email and note stored; 90 days; only to reply; IP hashed for 24 hours for abuse limits) plus the link, and no honest wording fits them in 20 words. Proposed: raise the budget to 30 words (about 3 lines at the 392px content width of the 440px panel), or move the IP sentence behind the Privacy link and keep the first sentence (16 words). The deck ships the full 28-word version because the brief requires the IP fact in the dialog.
2. `landing.request.privacy_notice` doesn't reuse AC 11.21's "We'll keep your email and note…" because the voice bans "we" (r0 voice rule; "we" also appears in the glossary Avoid column). It also adds the IP fact from AC 11.20. The PM updates AC 11.21's quoted sentence, or the Candidate allows "we" here.
3. `landing.request.error_network` is "Couldn't send your request. What you typed is still here." instead of AC 11.4's "Couldn't send your request. Try again." The retry button already says "Try again" (design-spec r2 open item), so the AC sentence would show those words twice. The PM updates AC 11.4.
4. `landing.request.note_error_too_long` is "Keep the note to 500 characters or fewer." instead of AC 11.7's "Keep the note under 500 characters". AC 11.6 allows exactly 500; "under 500" says 499. The PM updates AC 11.7, and the API's error text (if any) matches.
5. `landing.access.request_note` and `landing.request.intro` say "the person who runs Eve", not the approved section 6 phrase "the person who runs this installation". Both appear in section 6 a line apart. The shorter phrase matches AC 11.3 and the success body, and the referent is clear from the paragraph above. No change requested to the approved string.

Conflicts with the design spec carried from r0 (recorded for the Designer and PM; the r2 design spec has adopted 1, 2, 4 and 5):

1. **Headline.** C-LAND-H1 changes from "Applies for you. Asks before it guesses." to "Applies for you. Asks instead of guessing." This also changes C-LAND-META-TITLE, the K-ASK "Exact copy" cell in the claims table (3.3), the h1 shown in the 2.3 layout diagram, the PRD AC 9.1 default title and the social preview image text. The Candidate still chooses (PRD open question 2).
2. **Subhead.** C-LAND-SUB is 33 words; the copywriter format caps subheads at 20. The new subhead drops "When an answer is yours to give, it stops and asks" because the headline now says it, and changes "sends up to five applications" to "At most five applications a day". The K-ELIG, K-DOCS and K-CAP cells in 3.3 need the new wording. The 2.3 diagram's 3-line subhead becomes 2 lines at 1280px, which moves the frame up about 27px.
3. **Contact link.** Superseded in r1. The `mailto:` line is retired; section 6 has `landing.access.request_note` and the `landing.access.request_button` dialog trigger (design-spec r2, prd.r2 OQ1). The hero note stays without a request link, to keep the hero to one action and one jump.
4. **C-LAND-STOPS-1.** Changed to "A required question with no Approved Answer yet" to use the glossary term and match the app's Blocked reason.
5. **Missing IDs.** "Status" (frame label), the wordmark's "Eve, home" name and the og:image alt have no C-LAND IDs. Proposed IDs are in the Notes column.

**r3.** No new conflicts. Gherkin r2 must move the five error strings from "alert panel" to "toast" in `request-access.feature`; the strings themselves don't change, so this is not a copy conflict.

**r2.** Resolved: both architecture.r1 `BLOCKER[copywriter]` items. The cap alert is `email.access_request_cap.*`; the Privacy paragraph is `privacy.access_requests.*`. No new conflicts.

### TL;DR for downstream agents

The copy deck lives at `epics/active/EPIC-0003-eve-landing-page/copy-deck.r1.md` and supersedes r0. Keys are authoritative: Frontend references `landing.*`, `landing.request.*`, `email.access_request.*` and `dashboard.access_requests.*` keys, not prose. Every approved r0 string is unchanged, including the headline "Applies for you. Asks instead of guessing." Section 6 drops the `mailto:` line (`contact_note`, `contact_link` and `a11y.contact_link` are deleted) and adds `landing.access.request_note` plus the outline button "Request access". The dialog's 29 strings are in the S2 table. Fake success uses the exact real-success strings. The network panel says what happened, and only its button says "Try again". The two 429 panels have distinct copy and no retry button. The plural counters and dashboard alert texts are ICU messages with a numeric `count`. Backend owns the Operator email (`email.access_request.*`, plain text, Reply-To the visitor, WAT times, coalesced notes oldest first) and the alert's state logic. Pending decisions: `access-contact.feature` (whole file) and `page-structure.feature:115` still assert the retired `mailto:` copy until the Gherkin r1 lands. The PM must confirm three wording changes against prd.r2 ACs 11.4, 11.7 and 11.21. The Designer must accept the privacy notice's 28 words against a 20-word budget, or move the IP sentence behind the link. QA checks K-INVITE, K-REQUEST and K-RETAIN against the design-spec r2 claims table. K-INVITE and K-RETAIN are unshipped and block production release.

**r2 addendum.** copy-deck.r2.md supersedes r1; every r1 string is unchanged. New: `email.access_request_cap.*` (seven keys, plain text, no visitor data, quotes `landing.request.error_rate_global` from its key), `email.access_request.coalesced_item` (`{n}. {received_time_wat}`), and `privacy.access_requests.heading` and `.body` for `/privacy`. Backend owns the cap template (architecture.r1 7.9 `renderAccessRequestCap`); Frontend owns the Privacy paragraph. QA checks the Privacy body against AC 11.20 and 11.21. K-RETAIN stays release-gated until the 90-day deletion job ships.

**r3 addendum.** copy-deck.r3.md supersedes r2; every r2 string is unchanged. New: `landing.hero.fragment_eligibility` "Passes Eligibility", `landing.hero.fragment_match` "Strong core Match" and `landing.hero.fragment_confirmed` "Confirmed Submission" (the last two render from `landing.frame.match_badge` and `landing.frame.status_confirmed`); `landing.request.toast_region_label` "Problems sending"; `app.toast.region_label` "Messages"; `app.toast.close_label` "Close message". The five dialog errors and "Try again" render in the dialog toast with their approved wording; the status region now carries success only. No illustration gets alt text.
