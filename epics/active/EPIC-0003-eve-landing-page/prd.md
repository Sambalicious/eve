# EPIC-0003 PRD: Eve landing page (r1)

r1: records the Candidate's answers to Open questions 1 to 5 and the approved headline from the copy deck.

Page strings: `copy-deck.md` is the authoritative source. Where this PRD quotes copy, the copy deck wins.

### Problem statement

Eve has no public front door. Anyone who opens the root URL today lands on the sign-in page, because `/` redirects to `/dashboard` and every route except sign-in needs a session (`apps/web/src/app/router/routes.tsx`). That works for the owner. It fails the people EPIC-0002 is built for. A person the Operator plans to invite gets a link and sees a Google button with no explanation of what Eve is, what it will do with their career data, or why they can't just sign up. The Candidate who wants to show Eve to a friend has to open their own dashboard, full of their own Applications. Eve's real selling point is restraint: it applies only where Eligibility holds, writes only from the Career Profile, caps itself at five a day, and stops when an answer belongs to the person. A sign-in screen can't say any of that. This epic adds one public landing page in `apps/web` that explains Eve in under a minute, shows its day in a short product animation, states plainly that access is by invite, and sends invitees to sign in. It matters now because EPIC-0002 invites are about to go out, and the first thing an invitee sees should be accurate.

### Goals

- A first-time visitor can say what Eve does, that it never invents claims, that it applies at most five times a day, and that access is by invite only, after reading the hero and one scroll. Checked by the Candidate reading the page aloud to two people who have not seen Eve.
- Every product claim on the page traces to a shipped capability in CONTEXT.md or an accepted EPIC-0001 or EPIC-0002 criterion. Zero invented metrics, testimonials, logos or features.
- The page meets WCAG 2.2 AA, LCP under 2.5 s on a mid-range phone, CLS under 0.05, and holds 60 fps through the hero animation.
- The page looks and moves like Eve. It uses DESIGN.md tokens, type and ledger rules with no new colours or faces, and its motion follows the purposeful, fast, ease-out rules below.
- Signed-in Candidates who open `/` still reach their dashboard without an extra click.

### Non-goals

- Self sign-up, a waitlist form, a request-invite form, payments or pricing. Access stays Operator invite only (EPIC-0002 non-goals). Section 6 carries one `mailto:` contact link and nothing else (Open question 1).
- A marketing site. No blog, docs, changelog, pricing, careers or second marketing page. One page, plus the existing public Privacy page.
- Analytics, tracking pixels, third-party scripts, cookie banners, or any cookie beyond the existing session cookie.
- Video, GIF or Lottie hero media, testimonials, customer or employer logos, and usage numbers. The Candidate chose no real numbers (Open question 3).
- Changes to sign-in, Onboarding, the dashboard or the Privacy page content, apart from the routing changes in AC 10.

### Future backlog

- **Request-invite or waitlist form.** 📌 POST-LAUNCH. A short form that lets a visitor ask the Operator for an invite.
  - Why it was deferred: EPIC-0002 rules out a waitlist, and a form means storing a stranger's email with a retention policy and abuse handling.
  - Why it's worth picking up: if invites spread by word of mouth, the Operator gets a queue instead of scattered messages.
  - Rough prerequisite: the Candidate's answer to Open question 1, a retention rule, rate limiting, and a Privacy page update.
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
  6. How access works: Eve is invite-only; the person who runs this installation invites a Google account; there is no sign-up and no waitlist; a visitor without an invite can email the person who runs Eve through a `mailto:` link to the operator email from deploy config, and the line is omitted when no address is configured; invited people sign in with Google. Followed by the closing "Sign in" button.
  7. Footer: wordmark, a link to `/privacy`, and nothing else that implies other pages.
- [ ] 1.3 At most one filled (primary) button is visible in the viewport at any scroll position. The header button is never filled.
- [ ] 1.4 Every "Sign in" control goes to `/sign-in`. The only other outbound action is the section 6 `mailto:` link. No control on the page offers sign-up, a waitlist, a request-invite form, pricing or payment.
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
- [ ] 6.9 Link and button names are specific ("Sign in", "How access works", "Replay animation", "Privacy").
- [ ] 6.10 `lang="en"` is set. The page honours reduced transparency and more contrast as DESIGN.md requires.
- [ ] 6.11 axe reports zero serious or critical violations in both themes, and a manual pass with VoiceOver on macOS and iOS reads the page in a sensible order.

**7. Performance** (US4)

- [ ] 7.1 LCP is under 2.5 s for a signed-out visitor on mid-range mobile: Lighthouse mobile preset (Slow 4G, 4x CPU slowdown), median of 5 runs against a production build.
- [ ] 7.2 CLS is under 0.05 over the full load, hero sequence and a scroll to the footer. Motion, font loading and reveals cause no layout shift.
- [ ] 7.3 A Chrome performance trace at 4x CPU slowdown shows no dropped frames from page work during the hero sequence or scroll reveals, and no long task over 50 ms after LCP.
- [ ] 7.4 No video, GIF, Lottie or autoplaying media. Images, if any, are SVG or modern formats with explicit dimensions.
- [ ] 7.5 The landing route loads no dashboard page code before LCP. The existing `preloadPages()` call does not run for signed-out visitors until after LCP.
- [ ] 7.6 The landing route's own JavaScript is at most 50 KB gzipped, excluding the shared React, router and query runtime. Total compressed transfer for first load is at most 400 KB. No new animation library is added unless the Architect shows it fits this budget.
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
- [ ] 9.3 `/` and `/privacy` are indexable. `/sign-in` and every session-only route send `noindex`. A `robots.txt` allows `/` and `/privacy`.
- [ ] 9.4 The favicon is the existing `favicon.svg`. Social preview copy passes AC 2.

**10. Routing** (US5, US9)

- [ ] 10.1 A request to `/` with a valid session redirects to `/dashboard` with history replace, so Back does not return to `/`.
- [ ] 10.2 A request to `/` without a session, or with an expired one, shows the landing page. It never redirects to sign-in, and an expired session shows no error.
- [ ] 10.3 A signed-in Candidate never sees the hero for more than one frame before the redirect, and the signed-out LCP target in AC 7.1 still holds. The Architect chooses the mechanism.
- [ ] 10.4 The same page is also served at `/about` with no redirect, so a signed-in Candidate can show it. On `/about`, the header button reads "Open dashboard" for a signed-in Candidate and "Sign in" otherwise.
- [ ] 10.5 Every other session-only route keeps its current behaviour: without a session it goes to `/sign-in` with `next`.
- [ ] 10.6 `/sign-in` and `/privacy` link back to `/` through the Eve wordmark.

### Assumptions

- The page is client-rendered inside the existing Vite app. Prerendering `/` at build time is open to the Architect if AC 7.1 or AC 9.1 needs it.
- The landing page addresses the reader as the person Eve would work for ("you"). It does not tell the owner's personal story or name Nigeria, because EPIC-0002 makes Eligibility rules per Candidate.
- "USD 50 monthly cost ceiling" refers to the installation-wide ceiling (EPIC-0002 D2). The page does not mention per-Candidate ceilings or that invitees pay nothing beyond "no payments".
- "Pause switch" in copy means the Candidate's own pause, which stops all of their automation. The Operator's global pause is not explained on the page.
- `/about` (AC 10.4) is added because the redirect in AC 10.1 would otherwise stop US5 for a signed-in Candidate. If the Candidate prefers to demo from a private window, AC 10.4 can be dropped.
- The headline is "Applies for you. Asks instead of guessing.", approved by the Candidate in the copy deck (Open question 2).
- Motion rules are Emil Kowalski's design-engineering rules as summarised in the brief and the `animate`, `review-animations` and `animation-performance` skills. DESIGN.md wins where they disagree.
- Inspiration comes from `inspiration.md`: a centred Jitter-style hero with a product frame below, Mora-style ruled numbered steps, a mymind-style promise list for section 4, and a Dovetail-style short data statement before the closing button.

### Open questions

1. **Show a contact link or a waitlist?** **Answered: email link, no waitlist.** Option (b): section 6 shows "No invite? You can email the person who runs Eve at {operator_email}." as a `mailto:` link. The address comes from deploy config. If none is configured, the line is omitted. No form, no waitlist; the request-invite backlog item stays out of scope.
2. **Which headline?** **Answered: "Applies for you. Asks instead of guessing."** The Candidate approved it in the copy deck. It replaces option A, whose "Asks before it guesses" implied Eve guesses after asking. The subhead is now "Eve finds roles you can be hired for and writes resumes from your record. At most five applications a day."
3. **Show the owner's real numbers?** **Answered: no real numbers.** No figure from the owner's account appears on the page, in the meta tags or in the social image. The fictional frame data stays, under its "Example" label.
4. **Which domain?** **Open. To be decided before release.** It sets the canonical URL, `og:url`, the social image URL and `robots.txt`. Blocking for AC 9.2 and release, not for build.
5. **Release now with fewer claims, or wait?** **Answered: build now, release after EPIC-0002 invite sign-in ships.** The page is built with the full claim set. It goes to the production domain only once EPIC-0002 invite sign-in (slice C, claim K-INVITE) is live; AC 2.2 still applies to every other claim in the design spec's claims table.

### TL;DR for downstream agents

EPIC-0003 adds one public landing page to `apps/web` at `/`, rendered without the app shell like the public Privacy page. Signed-in Candidates who open `/` are redirected to `/dashboard`, and `/about` serves the same page with no redirect for demos. The page explains Eve in seven ledger-ruled sections: header, hero, how it works, when Eve stops and asks, limits you control, how access works, and footer. The headline is "Applies for you. Asks instead of guessing." and all strings come from `copy-deck.md`. Its only actions are "Sign in" to `/sign-in`, a jump to the invite-only explanation, and a `mailto:` link to the operator in section 6 (omitted when no address is configured), with no sign-up, waitlist or pricing. The one eye-catching moment is a hero product frame built from HTML and SVG with fictional data. It plays Eve's day once in under 5 seconds and has a Replay button: a posting found, Eligibility ticked, a strong Match, a resume line beside its Career Profile fact, Confirmed, then an email. Motion uses only transform and opacity with custom ease-out curves, 150 to 400 ms steps and 30 to 80 ms staggers, and no scale from 0. Scroll reveals are 300 ms or less and play once. Everything is static under reduced motion. Every claim traces to a shipped capability in a claims table, with no invented numbers, testimonials or logos. The page must meet WCAG 2.2 AA, LCP under 2.5 s on Lighthouse mobile, CLS under 0.05, 60 fps, a 50 KB route JS budget and no third-party requests, across 360, 768 and 1280 px, using DESIGN.md tokens and type only. Decided: no real numbers, and build now with release after EPIC-0002 invite sign-in ships. Still open: the domain, to be decided before release.
