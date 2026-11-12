# EPIC-0003 PRD: Eve landing page (r2)

r2 (2026-10-21): applies the Candidate's binding decision of 2026-10-21 11:27 WAT: "I don't like the idea of mailto. Collect the user email in a dialog using an API and mail it to me in the background instead." The section 6 `mailto:` line is replaced by a "Request access" dialog that posts to a new public endpoint, and the backend emails the Operator through the EPIC-0001 slice 6 notification outbox and Gmail SMTP sender. Changed: problem statement, goals, non-goals, backlog (the r1 request-invite item is now in scope; two new items replace it), user stories US10 to US12, AC 1.2 section 6, AC 1.4, AC 7.6, AC 9.3, new area 11 (request access, AC 11.1 to 11.30), assumptions, Open question 1, new Open questions 6 and 7, and the TL;DR. Everything else is r1. This revision resolves `BLOCKER[product-manager]` in `architecture.md` (request-access form conflicts with the approved PRD). Design spec, copy deck, `access-contact.feature`, `page-structure.feature` and the architecture need their own revisions before build (see Open questions).

r1: records the Candidate's answers to Open questions 1 to 5 and the approved headline from the copy deck.

Page strings: `copy-deck.md` is the authoritative source. Where this PRD quotes copy, the copy deck wins.

### Problem statement

Eve has no public front door. Anyone who opens the root URL today lands on the sign-in page, because `/` redirects to `/dashboard` and every route except sign-in needs a session (`apps/web/src/app/router/routes.tsx`). That works for the owner. It fails the people EPIC-0002 is built for. A person the Operator plans to invite gets a link and sees a Google button with no explanation of what Eve is, what it will do with their career data, or why they can't just sign up. The Candidate who wants to show Eve to a friend has to open their own dashboard, full of their own Applications. Eve's real selling point is restraint: it applies only where Eligibility holds, writes only from the Career Profile, caps itself at five a day, and stops when an answer belongs to the person. A sign-in screen can't say any of that. This epic adds one public landing page in `apps/web` that explains Eve in under a minute, shows its day in a short product animation, states plainly that access is by invite, sends invitees to sign in, and lets someone without an invite ask the Operator for access from a small dialog. (r2) That request reaches the Operator's inbox without the visitor ever seeing the Operator's address. It matters now because EPIC-0002 invites are about to go out, and the first thing an invitee sees should be accurate.

### Goals

- A first-time visitor can say what Eve does, that it never invents claims, that it applies at most five times a day, and that access is by invite only, after reading the hero and one scroll. Checked by the Candidate reading the page aloud to two people who have not seen Eve.
- Every product claim on the page traces to a shipped capability in CONTEXT.md or an accepted EPIC-0001 or EPIC-0002 criterion. Zero invented metrics, testimonials, logos or features.
- The page meets WCAG 2.2 AA, LCP under 2.5 s on a mid-range phone, CLS under 0.05, and holds 60 fps through the hero animation.
- The page looks and moves like Eve. It uses DESIGN.md tokens, type and ledger rules with no new colours or faces, and its motion follows the purposeful, fast, ease-out rules below.
- Signed-in Candidates who open `/` still reach their dashboard without an extra click.
- (r2) A visitor without an invite can send the Operator a request in under 30 seconds, and the Operator receives it as one email, with no address of theirs ever sent to a browser and no request lost when the mailer is down.

### Non-goals

- Self sign-up, a waitlist, payments or pricing. Access stays Operator invite only (EPIC-0002 non-goals). (r2) The "Request access" dialog is a private message to the Operator, not a waitlist: no public list, no position, no counts, no automatic invite, and no auto-reply email to the visitor (AC 11.17). No `mailto:` link appears anywhere on the page.
- (r2) An Operator inbox or console view for access requests. The Operator reads requests in their email and replies from their own mail client. Stored requests have no dashboard list in v1 (backlog).
- A marketing site. No blog, docs, changelog, pricing, careers or second marketing page. One page, plus the existing public Privacy page.
- Analytics, tracking pixels, third-party scripts, cookie banners, or any cookie beyond the existing session cookie.
- Video, GIF or Lottie hero media, testimonials, customer or employer logos, and usage numbers. The Candidate chose no real numbers (Open question 3).
- Changes to sign-in, Onboarding, the dashboard or the Privacy page content, apart from the routing changes in AC 10 and (r2) two additions: one Privacy page paragraph on access requests (AC 11.21) and one Operator-only dashboard alert (AC 11.16).

### Future backlog

- **Access requests in the Operator console.** 📌 POST-LAUNCH. (r2, replaces the r1 "request-invite form" item, which is now in scope as area 11.) A list of stored access requests in the EPIC-0002 Operator console, with "Invite" and "Dismiss" actions.
  - Why it was deferred: the Operator's inbox already holds each request, and the console is not built yet.
  - Why it's worth picking up: one click from request to invite, and a record of who asked when an email gets buried.
  - Rough prerequisite: EPIC-0002 Operator console shipped, and the 90-day retention in AC 11.20 kept.
- **Reply confirmation to the visitor.** 📌 POST-LAUNCH. An optional email to the visitor confirming their request arrived.
  - Why it was deferred: the app would send mail to an address nobody has verified, which lets anyone use Eve to mail a stranger (AC 11.17).
  - Why it's worth picking up: visitors get a record that they asked.
  - Rough prerequisite: a verification step (a link the visitor clicks first) and a band in the EPIC-0002 400-a-day email cap.
- **Live aggregate numbers.** 📌 POST-LAUNCH. A small ledger row of real counts, such as Confirmed Submissions this month or postings checked today.
  - Why it was deferred: no approved figures exist, and counts across Candidates touch EPIC-0002's isolation rules.
  - Why it's worth picking up: real numbers are more convincing than any sentence, and Eve's honesty makes them credible.
  - Rough prerequisite: slices 5 to 7 shipped, a server-side aggregate that exposes no single Candidate's data, and Candidate approval.
- **Interactive walkthrough.** 📌 POST-LAUNCH. A step-through of the Activation Gate sample review using fictional data, controlled by the visitor.
  - Why it was deferred: the hero animation covers the story at a fraction of the build and performance cost.
  - Why it's worth picking up: the sample review is where trust is earned, and seeing a fact beside its quote explains truthfulness better than copy.
  - Rough prerequisite: slice 5 (Activation Gate) shipped and stable UI to copy from.
- **Privacy-respecting page analytics.** 📌 POST-LAUNCH. Cookieless, first-party counts of visits and Sign in clicks.
  - Why it was deferred: v1 adds no tracking, and the audience is a handful of invitees.
  - Why it's worth picking up: shows whether invitees reach sign-in or drop off at the access section.
  - Rough prerequisite: a decision on hosting it on the VPS within the USD 50 ceiling, and a Privacy page line.
- **Localised copy.** 📌 POST-LAUNCH. The page in a second language.
  - Why it was deferred: the app itself is English only.
  - Why it's worth picking up: invitees may not all read English first.
  - Rough prerequisite: app-wide i18n.
- **Per-route social images.** 📌 POST-LAUNCH. Distinct Open Graph images for the landing and Privacy pages.
  - Why it was deferred: one static image covers the shared link that matters.
  - Why it's worth picking up: a better preview when the Privacy page is shared on its own.
  - Rough prerequisite: the domain (Open question 4) and prerendered per-route HTML.

### Target users

**Prospective invitee.** Someone the Operator knows, usually a software engineer looking for remote or relocation work. They got a link in a chat message, often open it on a phone, and give it about thirty seconds. They want to know what Eve will do in their name, what it won't do, what it costs them (nothing), and how to get in.

**The Candidate showing Eve to someone.** The owner, on a laptop or a phone, sitting next to a friend or on a call. They want a clean page that tells the story without exposing their own Applications, and an animation they can replay while they talk.

**The Operator.** The same owner wearing the EPIC-0002 hat. They send the link with invites. They want the page to stop "can I sign up?" messages, to never promise something Eve doesn't do, and to cost nothing to run.

### User stories

Prospective invitee
- US1. As a prospective invitee, I want to understand what Eve does in one screen so that I can decide whether to accept the invite.
- US2. As a prospective invitee, I want to see what Eve will never do with my name and data so that I can trust it to apply for me.
- US3. As a prospective invitee, I want to know that access is by invite and how to sign in so that I don't look for a sign-up form that doesn't exist.
- US4. As a prospective invitee on a phone, I want the page to load fast and read well so that I don't give up before the point lands.

Candidate showing Eve
- US5. As the Candidate, I want a shareable page that shows Eve's day without my real data so that I can demo it to a friend.
- US6. As the Candidate, I want to replay the product animation so that I can talk through each step.

Operator
- US7. As the Operator, I want the page to state the invite-only rule plainly so that people stop asking how to sign up.
- US8. As the Operator, I want every claim on the page to be true to the shipped product so that no invitee is misled.
- US9. As the Operator, I want signed-in Candidates who open `/` to land on their dashboard so that the landing page never gets in their way.
- US11. (r2) As the Operator, I want each access request emailed to me in the background, without my address on the page, so that I get requests without inviting spam to my inbox.
- US12. (r2) As the Operator, I want the request endpoint limited, filtered and bounded in cost so that a script cannot flood my inbox, exhaust the email cap or spend the monthly ceiling.

Prospective visitor without an invite (r2)
- US10. As a visitor without an invite, I want to leave my email and a short note in a dialog so that the person who runs Eve can decide whether to invite me.

### Acceptance criteria

Criteria are numbered by area. Each area lists the stories it covers.

**1. Page structure and sections** (US1, US2, US3, US5, US7)

- [ ] 1.1 The page renders at `/` for visitors without a session, outside the app shell (no sidebar, no app header, no inset panel), like the public Privacy page from EPIC-0002.
- [ ] 1.2 Sections appear in this order, each separated by one hairline ledger rule and none boxed in a card:
  1. Header: the Eve wordmark (Bricolage Grotesque) and a "Sign in" outline or ghost button.
  2. Hero: one `h1` headline, a one- or two-sentence subhead, the primary "Sign in" button, a secondary "How access works" link that jumps to section 6, and the hero product frame (AC 3).
  3. How it works: four or five numbered steps in hairline-ruled columns, each with a short verb-first title and one sentence: find postings, check Eligibility and Match, write Tailored Documents, apply, report by email.
  4. When Eve stops and asks: the situations that make a Blocked Application, in plain words (an unanswered question, a login, email verification, a CAPTCHA, an assessment, a declaration, a personal data request, a same-company check, a form it can't finish).
  5. Limits you control: up to five Applications a day, the Activation Gate with five approved samples, one pause switch, the USD 50 monthly cost ceiling, and Outcomes recorded by hand.
  6. How access works: Eve is invite-only; the person who runs this installation invites a Google account; there is no sign-up and no waitlist; (r2) a visitor without an invite can ask the person who runs Eve for access through a "Request access" ghost or outline button that opens the dialog in area 11; invited people sign in with Google. Followed by the closing "Sign in" button. The "Request access" button is never filled (AC 1.3) and always shows, whether or not the mailer is configured (AC 11.15).
  7. Footer: wordmark, a link to `/privacy`, and nothing else that implies other pages.
- [ ] 1.3 At most one filled (primary) button is visible in the viewport at any scroll position. The header button is never filled.
- [ ] 1.4 (r2) Every "Sign in" control goes to `/sign-in`. The only other action that leaves the page's content is the section 6 "Request access" button, which opens the dialog in area 11. The page holds no `mailto:` link and no form outside that dialog. No control offers sign-up, a waitlist, pricing or payment.
- [ ] 1.5 The page uses only DESIGN.md tokens, faces and radii: white ground, cool mono neutrals, cobalt only on the primary action, focus and links, Bricolage Grotesque for the wordmark and display headings, Geist for everything else. No new colour, gradient, shadow on content or typeface.
- [ ] 1.6 Text sits in a column no wider than 760px. The hero frame and step columns use up to 1120px.
- [ ] 1.7 Any oversized decorative wordmark or background graphic is `aria-hidden`, reserves its space, and does not move after first paint.
- [ ] 1.8 The page follows the existing light and dark theme tokens per the stored theme or system preference. It adds no theme toggle. Both themes pass AC 6.

**2. Copy truthfulness** (US2, US8)

- [ ] 2.1 The design spec includes a claims table. Every product claim on the page has a row with the exact copy, the CONTEXT.md rule or accepted EPIC-0001 or EPIC-0002 criterion it rests on, and whether that capability is shipped. QA checks each row against the shipped app.
- [ ] 2.2 The page is not deployed to the production domain while any claim in the table is unshipped. Each unshipped claim is either removed or the release waits (see Open question 5).
- [ ] 2.3 Allowed claims, in substance: discovery from employer boards on Greenhouse, Lever and Ashby and from remote job boards; Eligibility and Match checked before applying; Tailored Documents written only from the Career Profile, which never invent skills, metrics, dates, titles or qualifications; up to five automatic Applications a day; an Activation Gate of five approved sample Applications before anything is sent automatically; an email for every Confirmed Submission and Blocked Application; a pause switch that stops all automation; a USD 50 monthly cost ceiling with paid automation pausing before it is crossed; Outcomes recorded by the person, not read from their inbox; Eve stops and asks whenever an answer, login or judgment belongs to the person.
- [ ] 2.4 The page never states or implies self sign-up, a waitlist, a free trial, a price, a team plan, browser handoff, CAPTCHA solving, account creation by Eve, inbox reading, auto-replies, LinkedIn, or Application Systems other than Greenhouse, Lever and Ashby.
- [ ] 2.5 The page shows no metrics, counts, success rates, testimonials, quotes, customer logos, employer logos or press mentions. Greenhouse, Lever and Ashby appear as plain text, not logos. No real numbers appear (Open question 3).
- [ ] 2.6 The page names no specific remote board unless that board is active in production on the release date. "Remote job boards" is the default wording.
- [ ] 2.7 Copy does not promise interviews, offers, response rates or time saved.
- [ ] 2.8 Domain terms match the app's labels (for example "Blocked", "Confirmed", "Activation Gate") so an invitee sees the same words after sign-in.
- [ ] 2.9 Copy is plain and specific, with no em dashes, hype words or rule-of-three padding, and passes the unslop checklist.

**3. Hero product animation** (US1, US5, US6)

- [ ] 3.1 The hero frame is a simplified, muted rendering of Eve's UI built from HTML, CSS and inline SVG. It is not a screenshot, video, GIF, Lottie file or canvas.
- [ ] 3.2 The frame plays Eve's day in this order:
  1. A Job Posting row appears.
  2. Eligibility rules tick to met one by one. At least one rule may show Unverified, to reflect the real product.
  3. A strong core Match label appears.
  4. A tailored resume line appears next to the Career Profile fact it came from.
  5. The Application status changes to Confirmed.
  6. A notification email arrives.
- [ ] 3.3 All data in the frame is fictional and labelled as an example. No real employer, person or posting name appears.
- [ ] 3.4 The sequence starts after first paint, once the frame is at least half in the viewport. It plays once per page load and rests on its final frame. It reaches the final frame within 5 seconds of starting, so it needs no pause control under WCAG 2.2.2.
- [ ] 3.5 A ghost "Replay" button below or beside the frame restarts the sequence from its first state. Pressing it mid-sequence restarts cleanly with no overlapping or stacked animations.
- [ ] 3.6 If the tab is hidden while the sequence runs, it jumps to the final frame or pauses and resumes. It never plays unseen and then snaps.
- [ ] 3.7 Each step animates only `transform` and `opacity`. No animation of width, height, top, left, margin, box-shadow, filter, clip-path or stroke offsets.
- [ ] 3.8 Each step lasts 150 to 400 ms. Grouped items (Eligibility rows, resume words) stagger 30 to 80 ms.
- [ ] 3.9 Easing is a custom ease-out curve: DESIGN.md's `cubic-bezier(0.25, 1, 0.5, 1)` or a stronger ease-out recorded in the design spec. No ease-in, no default `ease`, no linear motion, no bounce or overshoot.
- [ ] 3.10 No element scales from 0. Scale entrances start at 0.9 or above. The email enters from the edge it appears to come from, with a matching transform origin.
- [ ] 3.11 The frame reserves its final size from first paint. Nothing around it moves while it plays.
- [ ] 3.12 The headline and subhead, not the frame, are the LCP element. The headline is painted at full opacity in the first frame.

**4. Scroll reveals** (US1, US4)

- [ ] 4.1 Sections 3 to 6 reveal once when they enter the viewport, with opacity from 0 to 1 and a translateY of 8 to 16px. They never hide again on scroll up.
- [ ] 4.2 Each reveal lasts 300 ms or less, with items inside a section staggered 30 to 80 ms and a total stagger per section under 400 ms.
- [ ] 4.3 Reveals use the same ease-out curve as AC 3.9 and animate only transform and opacity.
- [ ] 4.4 Content is fully visible if the observer is unavailable, a script fails, or the page is printed. The hidden start state applies only once the reveal code is running and motion is allowed.
- [ ] 4.5 Sections already in the viewport on load, or reached through the "How access works" link or a URL hash, show at once with no delayed reveal.
- [ ] 4.6 Buttons keep DESIGN.md press feedback (scale 0.97, 75 ms in, 150 ms out). The header border fades in only when content scrolls under it.
- [ ] 4.7 No parallax, scroll-jacking, scroll-linked scrubbing, smooth-scroll override or custom cursor.

**5. Reduced motion** (US4, US6)

- [ ] 5.1 With `prefers-reduced-motion: reduce`, the hero frame renders its final state at once with no sequence.
- [ ] 5.2 Under reduced motion, the Replay button is hidden, or it plays the steps as plain opacity crossfades of 150 ms or less with no movement. The design spec picks one.
- [ ] 5.3 Under reduced motion, scroll reveals are off and all content is visible on load.
- [ ] 5.4 Under reduced motion, press feedback drops the scale and keeps the colour change. The theme crossfade is instant.
- [ ] 5.5 Turning the preference on while the page is open takes effect without a reload.

**6. Accessibility, WCAG 2.2 AA** (US1, US3, US4)

- [ ] 6.1 Landmarks: one `header`, one `main`, one `footer`. Each section is a labelled `region`. A skip link moves focus to `main`.
- [ ] 6.2 One `h1` (the headline), with section headings in order and no skipped levels.
- [ ] 6.3 The animated frame is `aria-hidden`, and its meaning is also available as text: the How it works steps, or a visually hidden description next to it. No information exists only in motion. The animation triggers no live-region announcements.
- [ ] 6.4 Text contrast is at least 4.5:1, large text 3:1, and UI boundaries and focus indicators 3:1, in both themes. This includes muted text and text inside the hero frame that conveys meaning.
- [ ] 6.5 Every control is reachable and operable by keyboard in visual order, with a visible `--ring` focus indicator that is never hidden by the sticky header (2.4.11).
- [ ] 6.6 Targets are at least 24 by 24 CSS px (2.5.8) and grow to 40 to 44px on coarse pointers, per DESIGN.md.
- [ ] 6.7 The page reflows with no horizontal scrolling at 320 CSS px wide and at 400% zoom on a 1280px viewport (1.4.10). Text spacing overrides (1.4.12) clip nothing.
- [ ] 6.8 Status in the hero frame uses icon plus text, never colour alone.
- [ ] 6.9 Link and button names are specific ("Sign in", "How access works", "Replay animation", "Privacy", and (r2) "Request access").
- [ ] 6.10 `lang="en"` is set. The page honours reduced transparency and more contrast as DESIGN.md requires.
- [ ] 6.11 axe reports zero serious or critical violations in both themes, and a manual pass with VoiceOver on macOS and iOS reads the page in a sensible order.

**7. Performance** (US4)

- [ ] 7.1 LCP is under 2.5 s for a signed-out visitor on mid-range mobile: Lighthouse mobile preset (Slow 4G, 4x CPU slowdown), median of 5 runs against a production build.
- [ ] 7.2 CLS is under 0.05 over the full load, hero sequence and a scroll to the footer. Motion, font loading and reveals cause no layout shift.
- [ ] 7.3 A Chrome performance trace at 4x CPU slowdown shows no dropped frames from page work during the hero sequence or scroll reveals, and no long task over 50 ms after LCP.
- [ ] 7.4 No video, GIF, Lottie or autoplaying media. Images, if any, are SVG or modern formats with explicit dimensions.
- [ ] 7.5 The landing route loads no dashboard page code before LCP. The existing `preloadPages()` call does not run for signed-out visitors until after LCP.
- [ ] 7.6 The landing route's own JavaScript is at most 50 KB gzipped, excluding the shared React, router and query runtime. Total compressed transfer for first load is at most 400 KB. No new animation library is added unless the Architect shows it fits this budget. (r2) The request-access dialog code (UI, validation and submit) is a separate chunk loaded on first open, or on hover or focus of the "Request access" button, never before LCP. It counts against neither number above, and stays at most 15 KB gzipped beyond the shared runtime and the existing dialog primitive in `apps/web/src/shared/ui/dialog.tsx`. The dialog opens within 300 ms of the press on the AC 7.1 throttled profile, showing its frame at once while the chunk loads.
- [ ] 7.7 Fonts are the existing self-hosted Geist and Bricolage Grotesque. Font swap causes no layout shift, using a metric-matched fallback or preloading.
- [ ] 7.8 The page makes no third-party requests.

**8. Responsive layout** (US4, US5)

- [ ] 8.1 The layout is checked at 360, 768 and 1280 px widths, with no horizontal scroll, clipped text or overlapping elements at any width from 320 to 1440 px.
- [ ] 8.2 At 360 px: one column, the hero frame below the text and simplified to fit (fewer rows allowed, same six-step story), steps stacked with hairlines between them, and the primary button full width or at least 44px tall.
- [ ] 8.3 At 768 px: the hero stays stacked, and steps may form two columns.
- [ ] 8.4 At 1280 px: the hero is centred with the frame directly below the text, and steps sit in one row of hairline-ruled columns.
- [ ] 8.5 The hero sequence and reveals meet AC 3 and AC 4 at all three widths, and the frame's reserved size never causes shift on rotation or resize.

**9. SEO and meta basics** (US1, US5)

- [ ] 9.1 The initial HTML response for `/` contains the title "Eve, the job assistant that asks instead of guessing" (C-LAND-META-TITLE), a meta description under 160 characters, `lang="en"`, and the theme-color tags. Link-preview scrapers that don't run JavaScript see them.
- [ ] 9.2 Open Graph and Twitter card tags (title, description, a 1200 by 630 static image in DESIGN.md style, type `website`) are in the initial HTML. `og:url` and the canonical link use the domain from Open question 4.
- [ ] 9.3 `/` and `/privacy` are indexable. `/sign-in` and every session-only route send `noindex`. A `robots.txt` allows `/` and `/privacy`. (r2) It disallows the request-access endpoint path.
- [ ] 9.4 The favicon is the existing `favicon.svg`. Social preview copy passes AC 2.

**10. Routing** (US5, US9)

- [ ] 10.1 A request to `/` with a valid session redirects to `/dashboard` with history replace, so Back does not return to `/`.
- [ ] 10.2 A request to `/` without a session, or with an expired one, shows the landing page. It never redirects to sign-in, and an expired session shows no error.
- [ ] 10.3 A signed-in Candidate never sees the hero for more than one frame before the redirect, and the signed-out LCP target in AC 7.1 still holds. The Architect chooses the mechanism.
- [ ] 10.4 The same page is also served at `/about` with no redirect, so a signed-in Candidate can show it. On `/about`, the header button reads "Open dashboard" for a signed-in Candidate and "Sign in" otherwise.
- [ ] 10.5 Every other session-only route keeps its current behaviour: without a session it goes to `/sign-in` with `next`.
- [ ] 10.6 `/sign-in` and `/privacy` link back to `/` through the Eve wordmark.

**11. Request access dialog and endpoint** (r2; US10, US11, US12)

Dialog and submit
- [ ] 11.1 Pressing "Request access" in section 6 opens a modal dialog titled "Request access". It holds a required email field, an optional note field, the privacy notice (AC 11.21), a primary "Send request" button and a "Cancel" control. While the dialog is open, its "Send request" is the only filled button in view (AC 1.3 holds).
- [ ] 11.2 The dialog posts to one new public endpoint, proposed `POST /v1/public/access-requests`. It needs no sign-in, reads no session, sets no cookie and works the same for signed-in and signed-out visitors. It is the only unauthenticated write in the API. The Architect fixes the path and contract.
- [ ] 11.3 On acceptance the dialog swaps its form for a calm success state: "Request sent. The person who runs Eve will see it." (exact copy in the copy deck). It promises no reply and no reply time, and says nothing about a list, a position or a count. A "Close" button returns focus to the "Request access" button.
- [ ] 11.4 While the request is in flight, "Send request" shows the existing button spinner, is disabled, and a second press sends nothing. A network failure or 5xx keeps the typed values and shows an inline error with a retry: "Couldn't send your request. Try again." No value is lost on any error.

Validation
- [ ] 11.5 Email is required, trimmed, at most 254 characters, and must match one address with a local part, `@` and a domain with a dot. It may not contain whitespace, `<`, `>`, quotes, commas, semicolons, CR or LF. The client checks on blur and submit, and the server repeats every check and is authoritative.
- [ ] 11.6 The note is optional plain text, at most 500 characters after trimming, with a live remaining count shown from 400 characters. The server strips control characters except line breaks, rejects more than 500 characters, and never renders the note as HTML anywhere.
- [ ] 11.7 The server rejects a body with unknown fields, a non-string value, or a total size over 4 KB, with `400` and a field-level error code. Errors name the field and say how to fix it ("Enter an email like name@example.com", "Keep the note under 500 characters"). Validation errors never echo the submitted value back in the response body.

Abuse limits
- [ ] 11.8 Per IP: at most 3 accepted requests per rolling hour and 10 per rolling 24 hours. The IP is the client address as seen behind the VPS reverse proxy, taken only from the trusted proxy header. A request over the limit gets `429` with `Retry-After`, and the dialog shows "Too many requests from this network. Try again later." with the typed values kept.
- [ ] 11.9 Global: at most 50 accepted requests per UTC day across all visitors. Past that, the endpoint returns `429` to everyone until 00:00 UTC, the dialog shows "Eve can't take more requests today. Try again tomorrow.", and the Operator gets one alert email for that day (it counts toward AC 11.24's band like any other request email).
- [ ] 11.10 Spam protection uses no third-party service, script or captcha. The form carries a honeypot field hidden from people and assistive tech (`aria-hidden`, `tabindex="-1"`, off-screen, `autocomplete="off"`). A submission with the honeypot filled gets the normal success response and is neither stored nor emailed.
- [ ] 11.11 A submission sent less than 3 seconds after the dialog opened gets the normal success response and is neither stored nor emailed. The server enforces this; a client-reported elapsed time alone is not enough. The Architect picks the mechanism (for example a short-lived signed token issued when the dialog opens).
- [ ] 11.12 Silently dropped submissions (AC 11.10, 11.11) count toward the per-IP limit in AC 11.8 so a bot can't probe faster by tripping them.

Origin and CSRF
- [ ] 11.13 The endpoint accepts only `POST` with `Content-Type: application/json`, so a cross-site HTML form can't send it without a CORS preflight. It sends no CORS allow headers, so browsers refuse cross-origin calls.
- [ ] 11.14 The endpoint requires an `Origin` header equal to the configured public origin (`PUBLIC_ORIGIN`). Missing or different Origin gets `403` with the handler not run. Because the endpoint uses no cookie or session, the existing `x-csrf-token` guard does not apply; this Origin rule and AC 11.13 replace it for this one route only. Every other state-changing route keeps the token check.

Mailer and delivery
- [ ] 11.15 An accepted request is stored, then a `notification_outbox` row of a new kind (proposed `access_request`) is written in the same transaction. The existing slice 6 sender delivers it through Gmail SMTP with the same retry schedule (1, 5, 15, 60 minutes, at most 5 attempts) and never resends a sent or failed row. The HTTP response never waits on SMTP.
- [ ] 11.16 When the mailer is unconfigured, the request is still stored and its outbox row waits, and the visitor sees the same success state. Decision: store and show success, because the request is safely kept and will be sent once the mailer is configured, and showing an error would tell the visitor to retry something that already worked. The Operator sees a dashboard alert, shown only to the Operator: "Access requests are waiting because email isn't set up." with the waiting count. The same alert appears when an access-request email fails every attempt. Rows still waiting when their request reaches the 90-day limit (AC 11.20) are deleted unsent.
- [ ] 11.17 The visitor receives no email of any kind. Eve sends access-request mail only to the Operator. Reason: the visitor's address is unverified, and mailing it would let anyone use Eve's Gmail account to send mail to a stranger, hurt the sender's reputation and spend the email cap.
- [ ] 11.18 The Operator email goes to the existing `NOTIFY_TO` server setting. Its subject is "Eve access request from {visitor email}". The body holds the visitor email, the note as plain text, and the received time in WAT. `Reply-To` is the validated visitor email so the Operator can reply from their mail client. No link in it signs the Operator in, and it carries no IP address.
- [ ] 11.19 Requests from the same email (compared case-insensitively after trimming) within 24 hours of the first request coalesce into one Operator email. If that email is not yet sent, later notes are appended to it in order, up to 5 notes. If it was already sent, later requests are stored but send no new email until 24 hours have passed. The visitor sees the same success state either way and cannot tell whether a request was coalesced.

Privacy and secrecy
- [ ] 11.20 Stored per request: the email, the note, the received time and the outbox delivery status. IP addresses are kept only as keyed hashes for rate limiting and are deleted after 24 hours. Requests are deleted 90 days after receipt by a daily job, including any outbox row for them. Backups follow ADR 0004 (at most 30 more days).
- [ ] 11.21 The dialog shows a short notice above "Send request": "We'll keep your email and note for 90 days and use them only to reply to you. Privacy" with a link to `/privacy` that opens in a new tab, so typed values survive. The Privacy page gains one paragraph stating the same facts, that requests are emailed to the Operator, and that nothing is shared with anyone else.
- [ ] 11.22 The Operator's email address never reaches the browser: not in the HTML, the JS bundle, the prerendered page, an API response, an error message or a header. A build-time test checks the built output and the endpoint responses for the `NOTIFY_TO` value and for any `mailto:`.
- [ ] 11.23 Access requests are installation data, not Candidate data. Only the Operator sees them, by email. No Candidate screen shows them and no Candidate export includes them.

Cost bound
- [ ] 11.24 Access-request emails count toward the EPIC-0002 limit of 400 emails per rolling 24 hours in band 4, beside the daily summary, so they are the first held and never crowd out Blocked or Confirmed emails. A held access-request email is dropped as that rule says; its request stays stored. Before EPIC-0002 slice F ships, the slice 6 sender applies the global cap in AC 11.9 only.
- [ ] 11.25 Each sent access-request email records a spend entry of kind `email` against the installation's USD 50 monthly ceiling at the configured per-email price (USD 0 for Gmail SMTP today). During a global cost pause, requests are still stored, and their emails wait like other paid work. With AC 11.8, 11.9 and 11.24, the worst case is 50 stored requests and at most 51 emails a day, with no AI call and no paid service.

Dialog accessibility
- [ ] 11.26 The dialog uses the existing `apps/web/src/shared/ui/dialog.tsx` primitive: `role="dialog"`, `aria-modal="true"`, labelled by its title and described by its intro line. Focus moves to the email field on open, Tab and Shift+Tab stay inside the dialog, and the page behind is inert.
- [ ] 11.27 Escape, "Cancel", the close button and a click on the backdrop close the dialog and return focus to "Request access". Closing with typed values discards them with no confirmation; the note is short.
- [ ] 11.28 Each field has a visible label ("Email", "Note (optional)"), `autocomplete="email"` and `type="email"` on the email field, and `aria-describedby` for its hint and error. On a failed submit, focus moves to the first invalid field, which gets `aria-invalid="true"`. Server and network errors and the success state are announced through one polite live region. The dialog meets AC 6.4 to 6.7 and works at 320 px and 400% zoom, scrolling inside itself when taller than the viewport.

Dialog motion
- [ ] 11.29 The dialog enters with opacity 0 to 1 and scale 0.96 to 1 from its centre over 200 ms, and the backdrop fades in over the same time, using the AC 3.9 ease-out curve and only transform and opacity. It exits faster, in 150 ms, with opacity and scale to 0.98. The form-to-success swap is a 150 ms crossfade with no height jump; the dialog reserves the taller of the two heights. Opening mid-exit or closing mid-entry reverses from the current state with no snap.
- [ ] 11.30 Under reduced motion the dialog and backdrop appear and disappear at once (or with an opacity fade of 150 ms or less and no scale), and the success swap is instant. Opening the dialog does not restart or pause rules from AC 3 and AC 4 beyond what the inert page requires.

### Assumptions

- The page is client-rendered inside the existing Vite app. Prerendering `/` at build time is open to the Architect if AC 7.1 or AC 9.1 needs it.
- The landing page addresses the reader as the person Eve would work for ("you"). It does not tell the owner's personal story or name Nigeria, because EPIC-0002 makes Eligibility rules per Candidate.
- "USD 50 monthly cost ceiling" refers to the installation-wide ceiling (EPIC-0002 D2). The page does not mention per-Candidate ceilings or that invitees pay nothing beyond "no payments".
- "Pause switch" in copy means the Candidate's own pause, which stops all of their automation. The Operator's global pause is not explained on the page.
- `/about` (AC 10.4) is added because the redirect in AC 10.1 would otherwise stop US5 for a signed-in Candidate. If the Candidate prefers to demo from a private window, AC 10.4 can be dropped.
- The headline is "Applies for you. Asks instead of guessing.", approved by the Candidate in the copy deck (Open question 2).
- Motion rules are Emil Kowalski's design-engineering rules as summarised in the brief and the `animate`, `review-animations` and `animation-performance` skills. DESIGN.md wins where they disagree.
- (r2) The request endpoint lives in `apps/api` and reuses the slice 6 outbox, sender and env keys (`GMAIL_SMTP_USER`, `GMAIL_SMTP_APP_PASSWORD`, `NOTIFY_TO`, `PUBLIC_ORIGIN`). It adds one table, one outbox kind and one migration, numbered after whatever EPIC-0002 has merged by then.
- (r2) The limits in AC 11.8 and 11.9 (3 per hour, 10 per day per IP, 50 per day overall) assume a handful of real requests a week. They are deploy settings with these defaults so the Operator can tune them without a release.
- (r2) The VPS reverse proxy sets a trusted client-IP header. If it doesn't, AC 11.8 falls back to the global cap only, and the Architect flags it.
- (r2) Gmail SMTP has no per-email charge today, so the spend entry in AC 11.25 records USD 0. It exists so the ceiling stays correct if the sender changes.
- Inspiration comes from `inspiration.md`: a centred Jitter-style hero with a product frame below, Mora-style ruled numbered steps, a mymind-style promise list for section 4, and a Dovetail-style short data statement before the closing button.

### Open questions

1. **Show a contact link or a waitlist?** **(r2) Answered: request-access dialog, no waitlist.** The Candidate replaced the r1 `mailto:` answer on 2026-10-21 11:27 WAT: "I don't like the idea of mailto. Collect the user email in a dialog using an API and mail it to me in the background instead." Section 6 has a "Request access" button and dialog (area 11). The Operator's address never reaches the browser. No waitlist, no public list, no auto-reply.
2. **Which headline?** **Answered: "Applies for you. Asks instead of guessing."** The Candidate approved it in the copy deck. It replaces option A, whose "Asks before it guesses" implied Eve guesses after asking. The subhead is now "Eve finds roles you can be hired for and writes resumes from your record. At most five applications a day."
3. **Show the owner's real numbers?** **Answered: no real numbers.** No figure from the owner's account appears on the page, in the meta tags or in the social image. The fictional frame data stays, under its "Example" label.
4. **Which domain?** **Open. To be decided before release.** It sets the canonical URL, `og:url`, the social image URL and `robots.txt`. Blocking for AC 9.2 and release, not for build.
5. **Release now with fewer claims, or wait?** **Answered: build now, release after EPIC-0002 invite sign-in ships.** The page is built with the full claim set. It goes to the production domain only once EPIC-0002 invite sign-in (slice C, claim K-INVITE) is live; AC 2.2 still applies to every other claim in the design spec's claims table. (r2) The request endpoint ships with the page; it does not wait for anything beyond slice 6, which is built.
6. (r2) **Are the default limits right?** 3 per hour and 10 per day per IP, 50 per day overall, 500-character note, 90-day retention, 24-hour coalescing. **Non-blocking.** These are the PRD defaults; the Candidate can change them before release, and AC 11.8 and 11.9 make the limits deploy settings.
7. (r2) **Should the Operator dashboard alert (AC 11.16) wait for the EPIC-0002 role model?** Until EPIC-0002 slice A ships, the only signed-in person is the Operator, so the alert shows to every session. **Non-blocking.** The Architect places the alert beside `C-NOTIFY-1` and gates it on the Operator role once that role exists.

### TL;DR for downstream agents

EPIC-0003 adds one public landing page to `apps/web` at `/`, rendered without the app shell like the public Privacy page. Signed-in Candidates who open `/` are redirected to `/dashboard`, and `/about` serves the same page with no redirect for demos. The page explains Eve in seven ledger-ruled sections: header, hero, how it works, when Eve stops and asks, limits you control, how access works, and footer. The headline is "Applies for you. Asks instead of guessing." and all strings come from `copy-deck.md`. Its only actions are "Sign in" to `/sign-in`, a jump to the invite-only explanation, and (r2) a "Request access" button in section 6 that opens a lazy-loaded dialog (email required, note up to 500 characters), with no sign-up, waitlist, pricing or `mailto:`. The dialog posts to one new public JSON endpoint with no session, guarded by an exact Origin check, per-IP (3 an hour, 10 a day) and global (50 a day) limits, a honeypot and a 3-second minimum fill time, and no captcha or third-party service. Accepted requests are stored for 90 days and queued as a new `access_request` kind on the slice 6 outbox, which emails the Operator at `NOTIFY_TO` with Reply-To set to the visitor; repeat requests from one email within 24 hours coalesce, the visitor gets no email, the Operator's address never reaches the browser, and an unconfigured mailer still stores the request, shows the visitor success and raises an Operator dashboard alert. These emails sit in band 4 of the EPIC-0002 400-a-day cap and record email spend against the USD 50 ceiling. The one eye-catching moment is a hero product frame built from HTML and SVG with fictional data. It plays Eve's day once in under 5 seconds and has a Replay button: a posting found, Eligibility ticked, a strong Match, a resume line beside its Career Profile fact, Confirmed, then an email. Motion uses only transform and opacity with custom ease-out curves, 150 to 400 ms steps and 30 to 80 ms staggers, and no scale from 0. Scroll reveals are 300 ms or less and play once. Everything is static under reduced motion. Every claim traces to a shipped capability in a claims table, with no invented numbers, testimonials or logos. The page must meet WCAG 2.2 AA, LCP under 2.5 s on Lighthouse mobile, CLS under 0.05, 60 fps, a 50 KB route JS budget and no third-party requests, across 360, 768 and 1280 px, using DESIGN.md tokens and type only. Decided: no real numbers, and build now with release after EPIC-0002 invite sign-in ships. Still open: the domain, to be decided before release.

## Candidate answers (2026-10-21 12:32 WAT)
- OQ6 confirmed: per IP 3 an hour and 10 a day, 50 a day globally; note at most 500 characters; requests kept 90 days (IP hashes 24 hours); repeats from one email within 24 hours coalesce into one Operator email.
- OQ7 confirmed: until EPIC-0002 adds an Operator role, the unsent-request alert shows to every signed-in session (today only the Operator).
- Orchestrator ruling (2026-10-21 13:01): copy-deck.r1 wording replaces the PRD sample strings in AC 11.4 (the network error doesn't repeat "Try again"), AC 11.7 ("500 characters or fewer") and AC 11.21 (no "we"; adds the IP fact). The copy deck is authoritative for strings. AC 11.29's scale is 0.97.
