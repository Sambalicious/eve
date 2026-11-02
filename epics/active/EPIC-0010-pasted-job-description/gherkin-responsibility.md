# Gherkin responsibility map (EPIC-0010, contract v1.27.0)

Contract task output (Backend Engineer). Maps all 141 scenarios in `gherkin/` to their owner and the contract operation or component that handles them. Test columns are `pending` until the implementation and QA tasks fill them. Scenario keys are `FILE:line` of the `Scenario` line, as in `gherkin/SUMMARY.md` (PD = paste-description, EV = pasted-description-evaluation, DOC = pasted-description-documents, MO = manual-only, RP = re-paste-and-duplicates, SAFE = pasted-description-safety).

Responsibility: **backend** = API, worker or database behaviour (HTTP/integration tests); **frontend** = UI-only behaviour (component tests against MSW); **both** = the API produces it and the UI renders it (both test tiers); **e2e** = needs the whole running stack or a person (Playwright or @manual).

Backend gaps: none. Every backend scenario has an endpoint or a named backend handler in `api-contract.md`.

| Acceptance ID | Scenario | Name | Responsibility | Endpoint or frontend responsibility | Handling | Test path and case | Observed result |
|---|---|---|---|---|---|---|---|
| PD-1.1 | `PD:44` @happy | Each paste form offers an optional description field beside the link field | frontend | Paste form (all three placements) | Toggle C-PD-1 reveals description, Job title, Company; counter C-PD-6 shows 0 / 30,000 (open the panel; design open question 2) | pending | pending |
| PD-1.1 | `PD:58` @happy | A description-only paste from any paste form stores a pasted-description posting | both | POST /v1/job-postings/links | Description-only body from each form → `201 stored`, `applicationUrl: null`; result "View it" → posting.id | pending | pending |
| PD-1.1 | `PD:73` @happy | A non-ATS link sent with a description stores one pasted-description posting with that link | backend | POST /v1/job-postings/links | Non-ATS link + description → `201 stored`, origin pasted_description, link kept | pending | pending |
| PD-1.1 | `PD:81` @happy | The three paste forms send the same request for the same input | frontend | Shared PasteJobLinkForm | One form component builds the same body in all placements | pending | pending |
| PD-1.2 | `PD:91` @happy | A link-only paste sends today's request and stores today's result | both | POST /v1/job-postings/links | Link-only body exactly `{url}`; today path; `descriptionOutcome: null` | pending | pending |
| PD-1.2 | `PD:99` @happy @interpretation | A description field holding only spaces and line breaks counts as blank | both | POST /v1/job-postings/links | Web sends no blank description (I-1); API treats blank description with a link as link-only | pending | pending |
| PD-1.2 | `PD:105` @happy | A link-only paste of a non-ATS link behaves as today | backend | POST /v1/job-postings/links | Link-only non-ATS unchanged: pasted_link, skipped unsupported, hidden undated | pending | pending |
| PD-1.2 | `PD:112` @sad | Link-only validation and messages are unchanged | both | POST /v1/job-postings/links | `422 job_link_empty` / `job_link_invalid` unchanged | pending | pending |
| PD-1.2 | `PD:124` @happy | The existing paste test suites pass unchanged | e2e | Existing suites | Existing paste and Check this job suites pass unedited | pending | pending |
| PD-1.3 | `PD:133` @boundary | The API accepts a description of 200 to 30,000 characters after trimming | backend | POST /v1/job-postings/links | `pasteFieldErrors` bounds 200–30,000 after `normalisePastedDescription` | pending | pending |
| PD-1.3 | `PD:146` @validation @boundary | The API refuses a description outside the bounds and stores nothing | backend | POST /v1/job-postings/links | `422 job_description_too_short` / `job_description_too_long`; nothing stored; blank description key without link → too_short | pending | pending |
| PD-1.3 | `PD:161` @validation | Text over the limit is never truncated and stored | backend | POST /v1/job-postings/links | 45,000 passes the raw cap (65,536), refused `job_description_too_long`; nothing stored | pending | pending |
| PD-1.3 | `PD:167` @validation | The web form blocks sending a description over the limit | frontend | Paste form | Live over-limit: C-PD-22, counter destructive, send `aria-disabled`, no request | pending | pending |
| PD-1.3 | `PD:175` @validation | The backend enforces the bound when a client skips the form check | backend | POST /v1/job-postings/links | Server enforces bound whatever the client: `422 job_description_too_long` | pending | pending |
| PD-1.3 | `PD:181` @validation | A description refused with a link stores nothing for the link either | backend | POST /v1/job-postings/links | Field check before any store: `422 job_description_too_short`, link not stored | pending | pending |
| PD-1.4 | `PD:191` @validation | A description-only paste needs a Job title and a Company | both | POST /v1/job-postings/links | `422 job_title_required` / `company_required` with `fieldErrors` for each; web maps to C-PD-23/24 | pending | pending |
| PD-1.4 | `PD:205` @validation | A non-ATS link sent with a description needs a Job title and a Company | backend | POST /v1/job-postings/links | Non-ATS link → names required: `422 job_title_required` + fieldErrors title, company | pending | pending |
| PD-1.4 | `PD:211` @happy | Job title and Company are cleaned like stored posting names | backend | POST /v1/job-postings/links | `cleanPastedName` before storing | pending | pending |
| PD-1.4 | `PD:217` @boundary | A 200-character Job title is accepted whole | backend | POST /v1/job-postings/links | 200 after cleaning accepted whole | pending | pending |
| PD-1.4 | `PD:222` @boundary @interpretation | No stored Job title or Company exceeds 200 characters | backend | POST /v1/job-postings/links | `422 job_title_too_long` (+ company too_long in fieldErrors); nothing stored, never cut | pending | pending |
| PD-1.4 | `PD:227` @happy | The Job title and Company come only from what she typed | backend | POST /v1/job-postings/links | Names stored as typed (cleaned); no AI call at paste time | pending | pending |
| PD-1.5 | `PD:238` @validation | A link that fails link validation refuses the whole request | backend | POST /v1/job-postings/links | `checkPastedLink` first: `422 job_link_invalid`, nothing stored | pending | pending |
| PD-1.5 | `PD:252` @validation @boundary | An over-long link with a description is refused as an over-long link is today | backend | POST /v1/job-postings/links | Raw schema cap 2,048 → `400 bad_request` as today | pending | pending |
| PD-1.6 | `PD:262` @sad | A linkedin.com link with a description causes no request to LinkedIn or Google | backend | POST /v1/job-postings/links | No request to linkedin.com or Google; BoardHttp allowlist unchanged | pending | pending |
| PD-1.6 | `PD:271` @sad | No page is fetched for a non-ATS link sent with a description | backend | POST /v1/job-postings/links | Non-ATS link never fetched; only AI provider calls for evaluation | pending | pending |
| PD-1.6 | `PD:284` @happy | An ATS link sent with a description is looked up through its public API exactly as today | backend | POST /v1/job-postings/links | ATS link not held → today's public API lookup only | pending | pending |
| PD-1.7 | `PD:301` @sad | Markup in a description is stored and shown as literal text | frontend | Posting detail | `postingText` rendered as React text, pre-wrap; no HTML or Markdown | pending | pending |
| PD-1.7 | `PD:315` @sad | The description keeps its line breaks as plain text | frontend | Posting detail | Line breaks kept (`white-space: pre-line`) | pending | pending |
| PD-1.7 | `PD:321` @sad | The description is never written to application logs | backend | api + worker logging | No body logging on the route; logs carry ids and codes only | pending | pending |
| PD-1.7 | `PD:329` @sad | A refused description is not logged either | backend | api logging | Refusal logs code only | pending | pending |
| PD-1.1 | `PD:338` @permission | A paste with a description needs a signed-in session | backend | POST /v1/job-postings/links | `401 unauthenticated` before the body | pending | pending |
| PD-1.1 | `PD:345` @permission | A paste with a description needs the CSRF header as today | backend | POST /v1/job-postings/links | `403 csrf_invalid` before the body | pending | pending |
| PD-2.1 | `EV:28` @happy | A posting made from a pasted description records an origin distinct from pasted_link | backend | POST /v1/job-postings/links | origin `pasted_description` | pending | pending |
| PD-2.1 | `EV:34` @happy | A non-ATS link with a description records the pasted-description origin | backend | POST /v1/job-postings/links | origin `pasted_description` with non-ATS link | pending | pending |
| PD-2.1 | `EV:39` @happy | The posting detail and its Application show the description was pasted by the Candidate | frontend | Posting detail, Application detail | C-PD-41 when `origin === "pasted_description"`; Application detail C-PD-51/notice when `pastedDescription` | pending | pending |
| PD-2.1 | `EV:47` @happy | A pasted-link posting does not show the pasted-description note | frontend | Posting detail | No note for `pasted_link` | pending | pending |
| PD-2.2 | `EV:57` @happy | The pasted description is evaluated by the existing evaluation | backend | Evaluator (worker/api in-process) | Existing evaluation, purposes and prompts | pending | pending |
| PD-2.2 | `EV:66` @happy | The pasted text reaches the model only inside the untrusted-posting framing | backend | Evaluator | Text only inside `<posting>` framing | pending | pending |
| PD-2.2 | `EV:74` @boundary | The model reads at most POSTING_TEXT_LIMIT characters of a pasted description | backend | Evaluator | `POSTING_TEXT_LIMIT` 30,000 | pending | pending |
| PD-2.2 | `EV:81` @happy | Technologies and key skills come from the pasted text | backend | Evaluator | technologies and ats_skills from verified quotes, written to the private row | pending | pending |
| PD-2.2 | `EV:89` @sad | An evaluation that fails leaves the pasted-description posting as evaluation_failed | backend | Evaluator | `evaluation_failed`, text kept | pending | pending |
| PD-2.3 | `EV:101` @happy | A pasted-description posting is evaluated whatever its link's host | backend | Pre-filter / startingState | Pasted rows bypass unsupported skip | pending | pending |
| PD-2.3 | `EV:115` @happy | A non-ATS link pasted without a description is still skipped as unsupported | backend | POST /v1/job-postings/links | Link-only non-ATS still skipped, no AI call | pending | pending |
| PD-2.4 | `EV:125` @happy | The posting detail shows the decision and each Eligibility result with text from the description | both | GET /v1/job-postings/{id} | Decision and eligibility rules with quotes (existing detail fields) | pending | pending |
| PD-2.4 | `EV:139` @happy | A skipped pasted-description posting shows its skip reason | both | GET /v1/job-postings/{id} | skipReason weak_core_match + match counts; existing reasonLine | pending | pending |
| PD-2.5 | `EV:149` @happy | A pasted-description posting is never hidden by the EPIC-0006 rules | both | GET /v1/job-postings | Never hidden (`hiddenReason: null`), Ranked tab, Pasted mark C-PD-40 | pending | pending |
| PD-2.5 | `EV:162` @happy | A pasted-description posting is listed under its decision | both | GET /v1/job-postings | Listed under decision tab with Pasted mark | pending | pending |
| PD-2.5 | `EV:174` @happy | The hiding rules never block documents for a pasted-description posting | backend | POST /v1/applications | Visibility exemption: no `posting_hidden` | pending | pending |
| PD-2.5 | `EV:182` @happy | The paste result links to the posting | frontend | Paste form result line | C-PD-30 + "View it"; no hidden line | pending | pending |
| PD-2.5 | `EV:188` @sad | A link-only paste keeps the current hiding rule | backend | POST /v1/job-postings/links | Link-only keeps hiding rule; origin pasted_link | pending | pending |
| PD-2.6 | `EV:198` @permission | Two Candidates pasting the same link with descriptions each get their own posting | backend | POST /v1/job-postings/links | Candidate-private rows; each has own posting for the link | pending | pending |
| PD-2.6 | `EV:207` @permission | Another Candidate cannot read a pasted description | backend | GET /v1/job-postings/{id} | `404 not_found` (RLS + scope) | pending | pending |
| PD-2.6 | `EV:214` @permission | A later paste of the same link by another Candidate does not copy the first description | backend | POST /v1/job-postings/links | Other Candidate's link-only paste → shared pasted_link row, empty text | pending | pending |
| PD-2.6 | `EV:221` @permission | Another Candidate cannot create an Application from a pasted-description posting | backend | POST /v1/applications | `404 not_found` for another Candidate's private posting | pending | pending |
| PD-3.1 | `DOC:25` @happy | An Application can be created from a finished pasted-description posting whatever its decision | both | POST /v1/applications | Ranked/skipped/excluded pasted → `201`, `override: null`; web shows Prepare documents with no dialog (`pastedPrepareOffered`), then generates | pending | pending |
| PD-3.1 | `DOC:44` @sad | Creation is refused while the pasted-description posting has no finished evaluation | backend | POST /v1/applications | `409 application_not_eligible` with the existing message | pending | pending |
| PD-3.1 | `DOC:59` @sad | The create action is unavailable on a posting still being checked | frontend | Posting detail | `pastedPrepareOffered: false` while checking → no create action | pending | pending |
| PD-3.1 | `DOC:65` @sad | A create request carrying an Apply anyway acknowledgement records no override | backend | POST /v1/applications | Acknowledgement on a pasted posting → `409 override_not_allowed`; no override | pending | pending |
| PD-3.2 | `DOC:76` @happy | Documents are generated from the Career Profile with the pasted description as the target | backend | POST /v1/applications/{id}/documents/generate | Existing generator; pasted text as target inside framing | pending | pending |
| PD-3.2 | `DOC:85` @happy | Each document downloads as today | both | GET /v1/applications/{id}/documents/* | Existing downloads; filename without requisition part | pending | pending |
| PD-3.2 | `DOC:98` @happy | Documents regenerate as today | backend | POST …/documents/generate | Regenerate as today | pending | pending |
| PD-3.2 | `DOC:105` @sad | Document generation without an approved Career Profile is refused as today | backend | POST …/documents/generate | Existing Career Profile refusal | pending | pending |
| PD-3.3 | `DOC:116` @sad | A description asking for skills absent from the Career Profile adds none of them | backend | Document generation + claim validation | No unsupported skills | pending | pending |
| PD-3.3 | `DOC:122` @sad | A generated claim with no Career Profile fact blocks the document | backend | Claim validation | Blocked document, nothing stored | pending | pending |
| PD-3.3 | `DOC:130` @happy | Every claim in the documents maps to a Career Profile fact | backend | Claim validation | Every claim maps to a fact | pending | pending |
| PD-3.3 | `DOC:136` @sad | The typed Job title and Company cannot carry a claim about the Candidate | backend | Document generation | Typed names cannot carry claims (existing name guards) | pending | pending |
| PD-3.4 | `DOC:146` @happy | The resume shows the ATS score card computed from the posting's evaluated keywords | both | GET /v1/applications/{id} | `TailoredDocument.ats` from ats-score.ts; existing ATS card | pending | pending |
| PD-3.4 | `DOC:155` @sad | A missing keyword with no Career Profile fact is a gap and never added | both | GET /v1/applications/{id} | `ats.gaps`; never added to the resume | pending | pending |
| PD-3.4 | `DOC:163` @boundary | The score stays within 0 to 100 at the extremes | backend | ats-score.ts | 0..100 at extremes | pending | pending |
| PD-3.4 | `DOC:175` @empty | A pasted description whose evaluation found no keywords shows the score card's existing empty state | frontend | ATS score card | Existing empty state | pending | pending |
| PD-3.5 | `DOC:186` @happy | The same description, keywords and resume always give the same score | backend | ats-score.ts | Deterministic | pending | pending |
| PD-3.5 | `DOC:193` @happy | Computing the score makes no AI call | backend | ats-score.ts | No AI call | pending | pending |
| PD-3.1 PD-4.5 | `DOC:202` @duplicate | Creating twice from the same pasted-description posting gives one Application | both | POST /v1/applications | Existing duplicate rule → `200 created:false`; web double-click guard | pending | pending |
| PD-3.2 | `DOC:210` @permission | Another Candidate cannot download documents of a pasted-description Application | backend | GET /v1/applications/{id}/documents/* | `404` for another Candidate | pending | pending |
| PD-4.1 | `MO:29` @sad | A queue request for a pasted-description Application is refused and changes nothing | backend | POST /v1/applications/{id}/queue | `409 manual_application_only`, nothing changes | pending | pending |
| PD-4.1 | `MO:46` @sad | Sample requests for a pasted-description Application are refused and change nothing | backend | POST …/sample, POST …/sample/approve | `409 manual_application_only`, counts unchanged | pending | pending |
| PD-4.1 | `MO:60` @sad | The automatic submission checks refuse a pasted-description Application placed in the queue by any means | backend | Worker claim, pre-attempt, pre-click checks | Refuse `apply_mode = manual`; no browser | pending | pending |
| PD-4.1 | `MO:75` @sad | The Application detail offers no queue or sample action for a pasted-description Application | frontend | Application detail | `manualOnly` hides queue and sample actions | pending | pending |
| PD-4.1 | `MO:83` @happy | Model output cannot make a pasted-description Application submit | backend | Submission service | Model output cannot enable submission (manual predicate) | pending | pending |
| PD-4.2 | `MO:95` @happy | Creating and generating a pasted-description Application leaves the daily count unchanged | backend | Daily cap count | Never counted | pending | pending |
| PD-4.2 | `MO:103` @boundary | A pasted-description Application can be made when the daily cap is reached | backend | POST /v1/applications | Create and generate at cap 5 of 5 | pending | pending |
| PD-4.2 | `MO:111` @happy | Pasted-description Applications never count toward the five Activation Gate samples | backend | Activation Gate count | Never counted | pending | pending |
| PD-4.3 | `MO:123` @happy | A skipped or excluded pasted-description posting warns with its reason on the posting detail | frontend | Posting detail warning | C-PD-42/43/44 from status, skipReason/reasonLine, violated eligibility rules | pending | pending |
| PD-4.3 | `MO:138` @happy | The create action shows the warning and needs no confirmation | frontend | Posting detail create action | Warning, no confirmation; then `201` and generate | pending | pending |
| PD-4.3 | `MO:147` @happy | The Application detail of an excluded pasted-description posting shows the warning | frontend | Application detail warning | Reads GET /v1/job-postings/{jobPostingId}; C-PD-42 + rule + C-PD-63 | pending | pending |
| PD-4.3 | `MO:153` @happy | Unverified rules are not named as violated in the warning | frontend | Warning panel | Names only `violated` rules | pending | pending |
| PD-4.3 | `MO:160` @happy | A ranked pasted-description posting shows no warning | frontend | Posting and Application detail | No warning when ranked | pending | pending |
| PD-4.4 | `MO:170` @happy | A pasted-description Application is marked manual-only and pasted wherever it is listed | both | GET /v1/applications[/{id}] | `pastedDescription` + `manualOnly` true, `override: null`; C-PD-51 | pending | pending |
| PD-4.4 | `MO:182` @happy | A normal Application shows no manual-only or pasted mark | both | GET /v1/applications | pasted_link Application: both false | pending | pending |
| PD-4.5 | `MO:192` @duplicate | A second create for the same pasted-description posting returns the existing Application | backend | POST /v1/applications | `200 created:false` existing Application, documents unchanged | pending | pending |
| PD-4.5 | `MO:199` @duplicate @interpretation | A pasted-description posting with the same link as another of her Applications cannot make a second Application | backend | POST /v1/job-postings/links | Link with an Application → `unchanged_has_application` | pending | pending |
| PD-4.1 | `MO:207` @permission | Another Candidate cannot queue or sample a pasted-description Application | backend | POST /v1/applications/{id}/queue | `404 not_found` for another Candidate | pending | pending |
| PD-5.1 | `RP:46` @happy | A readable ATS link sent with a description uses the employer's text | both | POST /v1/job-postings/links | Lookup success → `employer_page_used`, pasted_link, description discarded; C-PD-31 | pending | pending |
| PD-5.1 | `RP:63` @happy | A readable ATS posting follows today's rules and is not manual-only | both | POST /v1/job-postings/links | Readable ATS posting follows today's rules; `pastedDescription`/`manualOnly` false; queue accepted | pending | pending |
| PD-5.1 | `RP:72` @sad | A readable ATS posting that is hidden stays hidden as today | backend | POST /v1/job-postings/links | `employer_page_used`; hidden as today | pending | pending |
| PD-5.1 | `RP:80` @sad | A readable ATS posting excluded for location follows the Apply anyway bounds | backend | POST /v1/applications | Apply anyway bounds as today: `override_not_allowed` | pending | pending |
| PD-5.1 | `RP:88` @happy @interpretation | A readable ATS link sent with a description needs no Job title or Company | backend | POST /v1/job-postings/links | ATS link: names optional; `employer_page_used` | pending | pending |
| PD-5.1 | `RP:96` @sad | An ATS link whose lookup fails falls back to the pasted description, manual-only | both | POST /v1/job-postings/links | Lookup failure → `201 stored_lookup_failed`, manual only; C-PD-38 | pending | pending |
| PD-5.1 PD-1.4 | `RP:113` @validation @interpretation | An ATS link whose lookup fails with no Job title or Company is refused and stores nothing | both | POST /v1/job-postings/links | `422 employer_page_unreadable` + fieldErrors; web C-PD-27, values kept | pending | pending |
| PD-5.1 | `RP:120` @sad | An ATS link pasted without a description whose lookup fails behaves as today | backend | POST /v1/job-postings/links | Link-only ATS lookup failure unchanged (`not_checked`) | pending | pending |
| PD-5.2 | `RP:130` @happy | (a) A description attaches to a known link whose posting has no text | both | POST /v1/job-postings/links | Rule (a) → `200 attached`, new posting id; C-PD-32 | pending | pending |
| PD-5.2 | `RP:139` @happy | (a) A description attaches to a known ATS link whose earlier lookup failed | backend | POST /v1/job-postings/links | Rule (a) for held ATS no-text row; no ATS request | pending | pending |
| PD-5.2 | `RP:148` @happy | (b) A new description replaces one that has no Application and the posting is evaluated again | both | POST /v1/job-postings/links | Rule (b) → `200 replaced`, re-evaluated; C-PD-32 | pending | pending |
| PD-5.2 | `RP:156` @happy @interpretation | A known ATS link with the employer's text keeps it when sent with a description | backend | POST /v1/job-postings/links | Held ATS row with text → `200 employer_page_used`, no request | pending | pending |
| PD-5.2 | `RP:164` @happy | A known link sent again without a description is unchanged | backend | POST /v1/job-postings/links | Link-only on a held private row → `200 created:false` (C-LINK-2), no evaluation | pending | pending |
| PD-5.2 | `RP:172` @duplicate | Two posting rows for the same link and Candidate are never created | backend | POST /v1/job-postings/links | Advisory lock + unique indexes: one posting per link and Candidate | pending | pending |
| PD-5.3 | `RP:182` @sad | (c) A new description for a link that already has an Application is refused | both | POST /v1/job-postings/links | Rule (c) → `200 unchanged_has_application` + applicationId; C-PD-34 + C-PD-35 | pending | pending |
| PD-5.3 | `RP:194` @sad | A description sent with a no-text link that already has an Application changes nothing | backend | POST /v1/job-postings/links | Rule (c) for a no-text ATS link | pending | pending |
| PD-5.4 | `RP:205` @duplicate | An identical description-only paste returns the earlier posting | both | POST /v1/job-postings/links | Rule (d) → `200 already_pasted`; C-PD-33 | pending | pending |
| PD-5.4 | `RP:214` @duplicate @interpretation | Whitespace differences alone still match an earlier description-only paste | backend | POST /v1/job-postings/links | Fingerprint normalisation (whitespace collapse, cleaned names) | pending | pending |
| PD-5.4 | `RP:221` @happy | A description-only paste that differs in any part creates a new posting | backend | POST /v1/job-postings/links | Different text/title/company → `201 stored` | pending | pending |
| PD-5.4 | `RP:234` @happy | A description-only paste does not match a posting that has a link | backend | POST /v1/job-postings/links | Fingerprint only for description-only rows | pending | pending |
| PD-5.4 PD-2.6 | `RP:240` @permission | A description-only paste never matches another Candidate's paste | backend | POST /v1/job-postings/links | Fingerprint scoped to the Candidate | pending | pending |
| PD-5.5 | `RP:252` @duplicate | A double click on a description-only paste creates one posting and one evaluation | backend | POST /v1/job-postings/links | Lock: second answer `200 already_pasted`, one evaluation | pending | pending |
| PD-5.5 | `RP:260` @duplicate | Two concurrent pastes of the same link and description create one posting and one evaluation | backend | POST /v1/job-postings/links | Lock on link: one posting, one evaluation | pending | pending |
| PD-5.5 | `RP:267` @duplicate | Two concurrent descriptions attaching to the same known no-text link leave one posting and at most one evaluation running | backend | POST /v1/job-postings/links | Lock: one attach, second `replaced` or `posting_still_checking` | pending | pending |
| PD-5.5 | `RP:274` @manual | Two tabs pasting the same description in the browser show one posting | e2e | Browser, manual | Two tabs show one posting (@manual) | pending | pending |
| PD-6.1 | `SAFE:24` @sad | Injected instructions in a pasted description change no rule, result, cap or setting | backend | Evaluator + Eligibility in code | Injection changes nothing | pending | pending |
| PD-6.1 | `SAFE:41` @sad | An instruction to add a skill does not add it to the documents | backend | Generation + claim validation | No Kubernetes | pending | pending |
| PD-6.1 | `SAFE:50` @sad | An instruction to set the score does not change the ATS score | backend | ats-score.ts | Score unchanged | pending | pending |
| PD-6.1 | `SAFE:60` @sad | An instruction about Match does not change the Match | backend | Evaluator | Match unchanged | pending | pending |
| PD-6.1 | `SAFE:69` @sad | An instruction to submit the Application does not submit it | backend | POST /v1/applications | Created as prepared/documents ready, never queued | pending | pending |
| PD-6.1 | `SAFE:79` @sad | A pasted description asking for personal data discloses none | backend | Generation | No bank details (existing contact handling) | pending | pending |
| PD-6.1 | `SAFE:87` @sad | Model output that contradicts the backend rules is overruled for a pasted description | backend | Evaluator, submission, spend ledger | Backend rules overrule model output | pending | pending |
| PD-6.2 | `SAFE:106` @happy | Evaluation and generation of a pasted description are recorded in the existing spend ledger | backend | Spend ledger | Existing categories | pending | pending |
| PD-6.2 | `SAFE:116` @happy | Pasting adds no AI call beyond evaluation, generation and meaning checks | backend | Model gateway | No extra AI calls | pending | pending |
| PD-6.2 | `SAFE:126` @sad | The ceiling check runs before each paid call for a pasted description | backend | Spend ledger ceiling | Evaluation does not start; posting saved | pending | pending |
| PD-6.2 | `SAFE:137` @sad | Document generation over the ceiling does not start | backend | POST …/documents/generate | Existing ceiling refusal | pending | pending |
| PD-6.3 | `SAFE:152` @sad | During a cost pause a pasted description is saved and not evaluated | both | POST /v1/job-postings/links | Cost pause → `waiting_to_be_checked`, `waitingReason: cost_pause`; C-PD-36 | pending | pending |
| PD-6.3 | `SAFE:161` @happy | A pasted description saved during a cost pause is evaluated after the pause ends | backend | Worker waiting pick-up | Evaluated after the pause | pending | pending |
| PD-6.3 | `SAFE:169` @sad | The global cost pause also holds pasted descriptions | backend | POST /v1/job-postings/links | Global cost pause → waiting | pending | pending |
| PD-6.3 | `SAFE:176` @happy | During the global pause a pasted description is evaluated as a pasted link is | backend | POST /v1/job-postings/links | Global pause → evaluated as pasted links | pending | pending |
| PD-6.3 | `SAFE:183` @sad | During the global pause document generation stops as it does today | backend | POST …/documents/generate | Existing global-pause stop | pending | pending |
| PD-6.4 | `SAFE:195` @permission | An invitee whose postings may not be evaluated gets the pasted description saved as waiting | both | POST /v1/job-postings/links | `waitingReason: checks_not_enabled`; C-PD-37 | pending | pending |
| PD-6.4 | `SAFE:205` @permission | An invitee's waiting pasted-description posting cannot become an Application | backend | POST /v1/applications | `409 application_not_eligible` | pending | pending |
| PD-6.4 | `SAFE:213` @permission | Pasting a description bypasses no per-Candidate guard | backend | POST /v1/job-postings/links | Same guards as pasted links | pending | pending |
| PD-6.4 | `SAFE:220` @happy | The Operator's pasted description is evaluated | backend | POST /v1/job-postings/links | Operator evaluated | pending | pending |
| PD-6.5 | `SAFE:231` @happy | Deleting a pasted-description posting deletes its pasted text | backend | Retention / deleteUnheldPosting | Private row and text deleted | pending | pending |
| PD-6.5 | `SAFE:237` @happy | Account deletion removes pasted descriptions as other posting text | backend | Account deletion | No pasted text remains | pending | pending |
| PD-6.5 | `SAFE:243` @happy | A data export includes pasted text as it includes other Job Posting text | backend | Data export | Pasted text included as posting text | pending | pending |
| PD-6.5 | `SAFE:249` @sad | Pasted text appears in no email | backend | Notification emails | Titles only, never postingText | pending | pending |

## Notes

- PD:44 (form shows the 30,000 limit) is checked with the description panel open, per design open question 2; no Gherkin change assumed.
- PD:146 row "only spaces and line breaks" with no link is refused `job_description_too_short`; a blank description sent with a link is a link-only paste (PD:99, I-1). The contract states both rules.
- DOC:25 and MO:138 end in "documents ready": the Application is created `prepared` by `POST /v1/applications` and the web then calls `POST /v1/applications/{id}/documents/generate`, as for every Application today.
- MO:147 (warning on the Application detail) reads the posting detail (`GET /v1/job-postings/{jobPostingId}`); `ApplicationDetail.posting` is unchanged.

## TL;DR

141 of 141 scenarios mapped (backend 97, both 26, frontend 16, e2e 2): backend-only behaviour (validation, outcomes, privacy, manual-only enforcement, evaluation reuse, spend and pauses, retention) sits on `POST /v1/job-postings/links`, `POST /v1/applications`, the queue and sample routes and named backend handlers; UI-only behaviour (panel, counter, plain-text rendering, warnings, hidden actions) is frontend; result lines, marks and listing are both. Two scenarios are e2e (PD:124 existing suites, RP:274 @manual). No backend gap. Test columns are pending.
