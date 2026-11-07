# EPIC-0011 idea: Simplify Eve

Source: the owner (builder) said, 2026-11-07: "Eve is overly complicated and it's going to be difficult for users to use it. Even I, the builder, don't understand some things on the app." They pointed at Jobmate (usejobmate.com) and Dossier (github.com/AienTech/dossier) as simpler references.

## Problem
A new Eve user meets about 20 concepts before value. Eight of them (global pause, monthly cost ceiling, Activation Gate, samples, daily cap, automatic on/off, Job Sources, Apply anyway) are only needed for automatic submission. Setup asks for an AI-provider approval, Career Profile approval, existing applications, Approved Answers, Job Sources approval, then about 14 preference fields, before the first useful result. The nav has 14 items in 4 groups. A posting can read Checking, Waiting to be checked, Not checked yet, Skipped, Excluded or Couldn't be checked; an application has about 12 more words (Blocked, Uncertain, Held for your review, and so on). Stack posts has three modes (search links, alert feeds, hiring posts) plus a separate permitted-use record before any feed runs.

## What the references do
- Jobmate: sign up, install the extension, upload a resume. On a job page, click Auto-fill, review a list of answers with their source, Fill form. Tailored resume and cover letter, tracker board and job feed are optional. Free plan has monthly limits.
- Dossier: one profile; paste a posting, see how you match, get a tailored resume and cover letter that only use profile facts (gaps are shown, never invented), refine in a chat, track on a board from draft to offer. Optional job agent that "never sends or applies".

## Owner direction (scope for this epic)
1. Front door: "Paste a job, get a match score plus tailored resume and cover letter" (Eve already does this; EPIC-0010 added pasted descriptions). The home screen centres on it.
2. Onboarding cut to two steps: sign in, upload resume. Everything else becomes an optional "Improve your results" list.
3. Hide automation by default behind an "Advanced: automatic applying" switch (off): Activation Gate, Blocked and Uncertain submissions, global pause, daily cap, cost ceiling. Approved Answers stay as the auto-submit setting for now. Do NOT hide discovery: Stack posts and Job Sources are job discovery, not automation; they must stay reachable.
4. Cut status words to about five for postings and for applications, in plain language.
5. Merge discovery into one "Find jobs" screen: search links and Hiring posts first; alert feeds, the permitted-use step and employer-list approval moved under a "Set up alerts" section with plain wording.
6. A simple board for tracking applications (draft, applied, interview, offer).
- Out of scope here (separate epic after this one): a Chrome extension that fills application forms from the approved profile and answers, with a review list and no auto-submit.
- Owner has NOT decided whether auto-submit stays hidden or is removed. Treat it as hidden/frozen, not deleted.

## Constraints
- Nothing deleted: hiding is reversible; data, contracts and gates for automatic submission keep working when the switch is on.
- Existing users keep their settings and data; no one loses access to a screen they use today without a visible way back.
- Mandatory gates (QA, Security, independent code review) apply.

## Evidence files
Scratchpad (read-only reference): /private/tmp/claude-501/-Users-sambalicious-Desktop-codes-job-assistant/5e231c57-79d4-4ee0-a713-c61ad0a593ff/scratchpad/ has web-routes.txt only; the Eve UI map is in the Eve source under apps/web/src (routes: app/router/routes.tsx; nav: components/app-shell/ui/app-sidebar.tsx; setup checklist: components/setup-checklist/model/setup-items.ts; statuses: entities/job-posting/model/copy.ts, entities/application/model/copy.ts, submission-copy.ts; settings: pages/settings/ui/settings-page.tsx).
