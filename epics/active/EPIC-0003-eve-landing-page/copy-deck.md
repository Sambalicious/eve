### Voice and tone

Eve's page speaks the way the app does: calm, exact and trustworthy (DESIGN.md). It reads like a careful colleague explaining what they will and won't do. No chat-assistant voice, no exclamation marks, no "we", no "AI-powered". Eve is "it". The reader is "you".

| Adjective | Do | Don't |
|---|---|---|
| Calm | "It's a ceiling, not a target." | "Apply to hundreds of jobs on autopilot!" |
| Exact | "Up to five automatic Applications a day." | "A handful of smart applications every day." |
| Trustworthy | "It never invents skills, metrics, dates, titles or qualifications." | "Your AI wingman will make you shine." |

How tone shifts:

- **Success.** State the fact and its evidence, then stop. "Confirmed by confirmation page." No celebration.
- **Error.** Cause, then the next action. The page has one: a visitor without an invite. "Without an invite, sign-in won't let you in." followed by the email link. Never blame the visitor.
- **Empty.** Not applicable. The page is static and has no empty, loading or error states. Sign-in errors belong to `/sign-in` and EPIC-0002.
- **Destructive confirmation.** Not applicable. The page has no destructive action.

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
| Invite | invite; "invite-only"; "by invite" | invitation code, access request, waitlist, beta | |
| Sign in | Sign in (button), sign-in (noun) | log in, sign up, join, get started | The only action besides the access link and the contact email. |

### Copy deck

Keys follow `screen.element.state`. Every key maps to one design-spec copy ID (C-LAND-*). Claim IDs (K-*) refer to design-spec section 3.3. No EPIC-0003 Gherkin exists, so the Gherkin column reads "none" for every row. Rows marked **Changed** differ from design-spec section 3.1; rows marked **New** have no design-spec ID yet.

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
| landing.access.contact_note | Paragraph | default | No invite? You can email the person who runs Eve at {contact_link}. | 100 | none | **New**, proposed C-LAND-ACCESS-CONTACT. K-INVITE. `{contact_link}` renders `landing.access.contact_link`. No form, no waitlist. |
| landing.access.contact_link | Inline link | default | Text: `{operator_email}`. Href: `mailto:{operator_email}` | 64 | none | **New**, proposed C-LAND-ACCESS-CONTACT. `{operator_email}` comes from deploy config, never hard-coded. If it is unset, omit `contact_note` entirely rather than show a broken link. |
| landing.access.signed_invite | Paragraph | default | Got an invite? Sign in with the Google account it was sent to. | 140 | none | C-LAND-ACCESS-3. K-INVITE. |
| landing.access.data_line | Muted line | default | Eve sends career data to an AI provider only after you approve that provider and its terms. The {privacy_link} has the details. | 150 | none | C-LAND-ACCESS-DATA. K-AI. |
| landing.access.privacy_link | Inline link to `/privacy` | default | Privacy page | 16 | none | C-LAND-ACCESS-DATA link text. |
| landing.access.cta | Closing filled button | signed out | Sign in | 12 | none | C-LAND-ACCESS-CTA. K-INVITE. |
| landing.access.cta_dashboard | Closing filled button | `/about` with a session | Open dashboard | 16 | none | C-LAND-HDR-DASH reused (design-spec open question 5). |

#### Footer

| Key | Screen/Component | State | Copy | Char limit | Gherkin ID (if any) | Notes |
|---|---|---|---|---|---|---|
| landing.footer.privacy | Footer link | default | Privacy | 12 | none | C-LAND-FOOT-PRIVACY. |

Words that never appear on the page, the frame or the meta tags (design spec 3.1): sign up (as an action), join, waitlist (except "no waitlist"), free, trial, pricing, plan, team, interview guaranteed, faster, save time, LinkedIn, Workday, browser extension, testimonials, logos, and any count or percentage outside the labelled frame.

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
| landing.a11y.contact_link | Mailto link, accessible name | Email {operator_email} | Only if the visible text is not the address itself. With the recommended visible text (the address), no `aria-label` is needed. |
| landing.meta.og_image_alt | Social preview image alt | The Eve wordmark above the line "Applies for you. Asks instead of guessing." | See Page meta. |

Hidden from assistive tech, no text needed: the hero frame (`aria-hidden`, `inert`), the frame strip dots, the "Paused" label, every Lucide icon in section 4 and on buttons (decorative, text sits beside each), the hero `ArrowDown`, and the footer outline wordmark SVG.

### Gherkin conflicts

**None.** EPIC-0003 has no Gherkin `.feature` files yet. When the Gherkin Spec Writer adds them, scenarios that assert visible text should reference the keys above. Any wording a scenario fixes differently becomes a `BLOCKER[gherkin]` at that point.

Conflicts with the design spec (not Gherkin, recorded for the Designer and PM):

1. **Headline.** C-LAND-H1 changes from "Applies for you. Asks before it guesses." to "Applies for you. Asks instead of guessing." This also changes C-LAND-META-TITLE, the K-ASK "Exact copy" cell in the claims table (3.3), the h1 shown in the 2.3 layout diagram, the PRD AC 9.1 default title and the social preview image text. The Candidate still chooses (PRD open question 2).
2. **Subhead.** C-LAND-SUB is 33 words; the copywriter format caps subheads at 20. The new subhead drops "When an answer is yours to give, it stops and asks" because the headline now says it, and changes "sends up to five applications" to "At most five applications a day". The K-ELIG, K-DOCS and K-CAP cells in 3.3 need the new wording. The 2.3 diagram's 3-line subhead becomes 2 lines at 1280px, which moves the frame up about 27px.
3. **Contact link.** The design spec has no contact link, following PRD open question 1 default (a). The binding decision here is option (b): a `mailto:{operator_email}` link in section 6, with no form and no waitlist. It needs a design-spec ID (proposed C-LAND-ACCESS-CONTACT), a claims-table mapping (K-INVITE) and a keyboard-order entry between the section 6 paragraphs and the Privacy page link. The hero note stays without the link to keep the hero to one action and one jump.
4. **C-LAND-STOPS-1.** Changed to "A required question with no Approved Answer yet" to use the glossary term and match the app's Blocked reason.
5. **Missing IDs.** "Status" (frame label), the wordmark's "Eve, home" name and the og:image alt have no C-LAND IDs. Proposed IDs are in the Notes column.

### TL;DR for downstream agents

The copy deck lives at `epics/active/EPIC-0003-eve-landing-page/copy-deck.md`. Keys are authoritative: Frontend references `landing.*` keys, and each key names its design-spec C-LAND-* ID and claim IDs. Five strings differ from design-spec section 3.1 and wait on the Candidate and Designer: the headline ("Applies for you. Asks instead of guessing."), the meta and og title that follow it, the 20-word subhead, the first Blocked reason, and the new section 6 contact line with `landing.access.contact_link` (`mailto:{operator_email}`, from deploy config; omit the line if the address is unset). The hero frame uses only the fictional Quillmoor example; no number from the owner's account appears anywhere. No string is pending a Gherkin decision, because EPIC-0003 has no Gherkin yet. QA checks every claim against the claims table in design-spec 3.3; K-INVITE is unshipped and blocks production release.
