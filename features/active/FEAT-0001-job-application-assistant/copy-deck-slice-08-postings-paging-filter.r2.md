# EPIC-0001 slice 8 copy deck r2: Job Postings paging and Posting filter

(r2) Revision r2 of `copy-deck-slice-08-postings-paging-filter.r1.md` (sha256 `f9f77825428d66d986b33a0607f7226c9a1dbf76c46f5bf7f983cfbe64117d46`), run epic-0001-slice-08d, Copywriter. It follows design spec r3 (`design-spec-slice-08-postings-paging-filter.r3.md`, sha256 `c52e06e82b8cea4d819568f12074556f86b59569ee7191b171debb73119bc76c`) and the PRD addendum `prd-slice-08d-postings-follow-ups.md` (sha256 `56613cc6340fdf1f9d15c9058c97ceaa79447dafecc974fce3e46adda7cffda8`), which states "No Candidate-visible copy changes".

(r2) Result: no new string is needed, and no string changes. Every UI string and every key in r1 is identical here; the slot count stays 56 (44 new in slice 8, 12 existing). Spec r3 adds no slot and changes no text. It widens the situations three slot groups cover, and r2 records that in the Situation and Notes columns only:

- **Timeout (8d.12, spec r3 J8).** The api cancels a list query after 5 s and returns the generic `500 internal_error`. On the page this is an ordinary server failure after React Query's two retries. `postings.loadError.alert` ("Couldn't load this page.") and `postings.loadError.retry` ("Try again") cover a first page that timed out; `postings.loadMore.error`, `postings.loadMore.retry` and `postings.announce.loadFailed` cover a Load more that timed out. The wording stays accurate: it names no cause, so it is not wrong about this one, and "Try again" is safe because the request is read-only. "The ones above are still here." stays true, since loaded rows are kept. A failed background poll stays silent and has no slot. I agree with spec Q8 that no "taking longer than usual" string is added; that would be a new slot for a path the timeout makes rare.
- **Status role (8d.24).** `postings.waitingNotice.text` and `postings.waitingNotice.link` now render in a `role="status"` element instead of `role="alert"`. The text is calm and has no urgency words, so it suits a polite region with no edit. The load error keeps `role="alert"` (WEB-49), which fits its destructive tone.
- **Invisible keyword (8d.13, spec r3 J2/J6).** A keyword made only of zero-width, format or combining characters counts as no keyword. That state shows the unfiltered strings that already exist (`postings.count.all`, `.allOne`, `.partial`); there is no message about the dropped keyword, by design (WEB-16 silence). The field's clear button keeps its existing name `postings.search.clear` ("Clear title search").

(r2) Gherkin check against the slice 8d features at commit `c2bf6bd` (`postings-page-filter.feature` sha256 `361cbf556256c828b93c3a381ccc5d1f0481f5414f37694312120dd27fb1a53d`, `postings-paging-and-filter.feature` `11291c798d41a8bdbfe7a570724915a7be55cd988c3127d944c932e8b1463062`, `role-family-classification.feature` `fb2854dd0debb8d4d86b9c119cf4d07f3c0b4bd18a4367dfe9ec7a69d31e1c8f`, `pre-filter-titles.feature` `b653d53ebf66815a36729cfbefbd0d257d5343fe258ca3eb822df6bc5cc85ed2`): the 8d commit removes no quoted string, and every UI string the new or extended scenarios quote is in this deck word for word. WEB-39 still quotes "2 saved link(s) aren't checked yet. They're checked when the cost pause ends, then ranked with the rest." with "See them"; WEB-49 quotes "Couldn't load this page." and "Try again"; WEB-47 quotes "Search job titles", "Clear filters" and "matching"; WEB-48 and WEB-50 quote "Role family" and "Close"; WEB-51 quotes "Couldn't load this page." and "Try again". The other quoted strings in the 8d scenarios are test data (posting titles, URLs, SQL), API envelope text ("Something went wrong.", "The request is not valid.", owned by `apps/api/src/http/api-exception.ts` and not shown on this page), or the existing reason line "Skipped: not a software engineering role." (`postings.list.skipNotSoftware`). The "menu" note under Conflicts is resolved: the current Gherkin uses "panel" and "checkbox". Rows and paragraphs edited in r2 are marked "(r2)".

The r1 header follows.

(r1) Revision r1 of `copy-deck-slice-08-postings-paging-filter.md`, run epic-0001-slice-08b, repair wave 1 (copy-attempt-2). It follows design spec r2 (sha256 `3d080cae95a17b6377288ea9b0c514aab743990ad983bce252d19697c04110d5`), where the role family control is a panel (non-modal popover with a title, Close and a divider) instead of a menu. Changes: two new slots (`postings.familyMenu.title`, `postings.familyMenu.close`), "menu" wording replaced by "panel" in situations, notes and accessibility text, and the Gherkin references follow the spec r2 "Required Gherkin changes" table. Every UI string from the original deck is identical. Each changed row or paragraph is marked "(r1)".

The original deck's header follows.


Run epic-0001-slice-08b, Copywriter. (r1) Fills every copy slot of `design-spec-slice-08-postings-paging-filter.r2.md` (sha256 `3d080cae95a17b6377288ea9b0c514aab743990ad983bce252d19697c04110d5`): 56 slots, 44 new and 12 existing. The original deck filled the 54 slots of spec r1 (sha256 `eb62fd8c383e1f619dfd2c0b10135314f420dce45bedd869344a398a8073fbb1`). Inputs: `prd-slice-08-postings-paging-filter.md`; Gherkin `postings-page-filter.feature`, `postings-paging-and-filter.feature`, `role-family-classification.feature`, `pre-filter-titles.feature`; `CONTEXT.md`; `DESIGN.md`; existing copy in `design-spec.r4.md` and `apps/web/src/entities/job-posting/model/copy.ts`. The voice is Eve's existing voice from r4. This deck matches it and adds nothing new to it.

### Voice and tone

Eve talks to one Candidate about their own job search. It says what happened and what to do next, then stops.

| Adjective | Do | Don't |
|---|---|---|
| Plain | "No postings match these filters" | "Your search returned no results" |
| Exact | "Showing 25 of 312 matching postings" | "Showing some of your matches" |
| Calm | "Couldn't load more postings. The ones above are still here." | "Oops! Something went wrong!" |

Rules carried from r4 and `copy.ts`:

- Product nouns from `CONTEXT.md` keep their glossary form: Job Posting, Role family, Posting filter, Ranked. In running sentences on this page the short form "posting" is used, as the Gherkin does ("12 matching postings").
- Sentence case everywhere. Contractions are fine ("Couldn't", "aren't"). No exclamation marks, no "please", no "Oops".
- Numbers are digits with `en-US` grouping ("1,204"), shown in tabular figures.
- Straight apostrophes and quotes. One ellipsis character `…` in "Loading…", nowhere else.
- No em dashes, no parentheses in UI strings. The existing "{q} saved link(s)" is r4 copy quoted by WEB-39 and stays as is.

Tone by context:

- **Success** (rows loaded, filter applied): no praise, no "Done". The count line is the confirmation.
- **Error**: cause, then what is safe or what to do. Never blame the Candidate. "Try again" is the only retry label.
- **Empty**: name why it is empty (the filter, not the data) and give the one way out.
- **Destructive confirmation**: none in this slice. Clearing a filter loses nothing, so it gets no confirmation.

### Glossary

| Term | Use | Avoid | Notes |
|---|---|---|---|
| Job Posting | "Job Posting" in titles and glossary contexts; "posting" / "postings" in count lines, announcements and the empty state | listing, ad, opening, result, job | Matches `CONTEXT.md` and the Gherkin count strings |
| Role family | "Role family" (button, column header, detail label); "role families" mid-sentence | role filter, category, type, department | `CONTEXT.md` avoids "Role filter" |
| Role family labels | The nine labels in `postings.family.*`, exactly | lowercase keys (`devops_platform`), "DevOps/Platform", "Frontend" for `senior_frontend` | `senior_frontend` keeps the label "Senior frontend"; EPIC-0002 owns the rename |
| Posting filter | The family selection plus the title keyword, together | search results, query, saved filter | Internal and doc term. The UI says "filters" ("Clear filters", "match these filters") |
| title search | "title search" in sentences, "Search job titles" as the field name | search, keyword box, description search | Searches titles only, never descriptions |
| Role family panel (r1) | "panel" in specs, tests and Gherkin for the popover the "Role family" button opens | menu, dropdown, popup, modal | Users see its title "Role family", never the word "panel" |
| Close (r1) | Accessible name of an overlay's icon-only close button | Dismiss, Done, Cancel, X | Same word as the shared `Dialog` and `Sheet` close buttons. Closing never undoes a check |
| Clear filters | The one verb for removing family and keyword | Reset, Remove all, Clear all | Same label in the bar and the empty state |
| Load more | The verb for fetching the next page | Show more, Next page, See more | Pages are never numbered in the UI |
| matching | Count wording when a filter is on | filtered, found, results | "12 matching postings" |
| Showing … of … | Count wording when more pages remain | Displaying, Viewing | "Showing 25 of 312 postings" |
| Ranked | The tab and the status | Top, Best, Recommended | Rank numbers are positions in the full Ranked list |
| Try again | Retry label for any failed request | Retry, Reload, Refresh | Matches r4 `C-ERR-1` |

### Copy deck

Placeholders: `{n}` is `totalCount`, `{loaded}` the rows on screen after dedupe, `{k}` the rows a page added after dedupe, `{count}` the number of checked families, `{q}` `waitingToBeCheckedCount`. All numbers are formatted with `toLocaleString("en-US")` before insertion. Plural slots have a separate `…One` slot; the ICU line in Notes is the same rule for a message library. Pick the slot by the condition column of the spec (filter on/off, `nextCursor` null or not), never by comparing `{loaded}` with `{n}`.

Char limits count the longest real rendering, with 5-digit totals where a number appears.

#### New slots (44) (r1: two added)

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID | Notes |
|---|---|---|---|---|---|---|
| `postings.filterBar.landmark` | Filter bar | Always (accessible name of `role="search"`) | Filter Job Postings | 24 | WEB-01 | Exact. Not visible |
| `postings.search.label` | Title search | Always (visually hidden `<label>`) | Search job titles | 24 | WEB-01, WEB-41 | Exact. Accessible name of the input |
| `postings.search.placeholder` | Title search | Field empty | e.g. React | 18 | none | Copywriter decision, closes spec Q2. An example tells the Candidate what to type; "Search titles" would repeat the hidden label. Fits 220px at 14px |
| `postings.search.clear` | Title search | Field holds text (icon-only button) | Clear title search | 24 | WEB-41 | Exact. Accessible name only |
| `postings.familyMenu.trigger` | Role family button | Always | Role family | 14 | WEB-01, WEB-41 | Exact. Visible text. (r1) Opens the family panel; `aria-haspopup="dialog"` |
| `postings.familyMenu.badgeCount` | Role family button | 1 or more checked | {count} | 1 | WEB-04 | Digits only, 1 to 9 |
| `postings.familyMenu.triggerSelected` | Role family button | 1 or more checked (visually hidden, after the badge) | ` selected` | 9 | WEB-04 | Exact, with the leading space. Full accessible name reads "Role family 2 selected" |
| `postings.familyMenu.title` (r1) | Family panel header | Panel open (visible `PopoverTitle`, also the panel's accessible name) | Role family | 14 | WEB-02, WEB-41, WEB-46 (proposed revisions in spec r2) | (r1) New slot. Same words as the button that opens it, so the Candidate knows where they are; the legend below says what checking does. 2 words, within the 6-word overlay title budget |
| `postings.familyMenu.close` (r1) | Family panel header, icon-only close button | Panel open | Close | 10 | WEB-41, WEB-46 (proposed revisions in spec r2) | (r1) New slot. Accessible name only. The panel's dialog name "Role family" gives the context, so "Close" alone is enough, and it matches the shared `Dialog` and `Sheet` close buttons. Checks already applied stay |
| `postings.familyMenu.groupLabel` | Family panel (r1) | Panel open (r1), visible `<legend>` of the checkbox group | Show these role families | 28 | WEB-02 | Exact. (r1) Announced with each checkbox as the group name |
| `postings.familyMenu.showAll` | Family panel (r1) | 1 or more checked, ghost button after the divider (r1) | Show all role families | 28 | none | Kept from the draft. It names the outcome, and the legend above it uses the same verb. (r1) Unchecks every family and closes the panel |
| `postings.family.senior_frontend` | Family panel checkbox, list cell, detail page (r1) | Always | Senior frontend | 24 | WEB-02 | Exact |
| `postings.family.technical_lead` | as above | Always | Hands-on technical lead | 24 | WEB-02 | Exact. Longest label, 23 characters |
| `postings.family.fullstack` | as above | Always | Fullstack | 24 | WEB-02 | Exact |
| `postings.family.product_engineering` | as above | Always | Product engineering | 24 | WEB-02 | Exact |
| `postings.family.backend` | as above | Always | Backend | 24 | WEB-02, WEB-03 | Exact |
| `postings.family.mobile` | as above | Always | Mobile | 24 | WEB-02, WEB-03 | Exact |
| `postings.family.devops_platform` | as above | Always | DevOps and platform | 24 | WEB-02, WEB-03 | Exact. "DevOps" keeps its own casing |
| `postings.family.people_management` | as above | Always | People management | 24 | WEB-02 | Exact. Closes r4 OPEN[designer] FE3-2 |
| `postings.family.other` | as above | Always | Other | 24 | WEB-02 | Exact. Closes r4 OPEN[designer] FE3-2 |
| `postings.clearFilters.button` | Filter bar | Filter on, filter empty state not shown | Clear filters | 14 | WEB-04, WEB-41 | Exact |
| `postings.count.all` | Count line | No filter, all loaded, `{n}` ≠ 1 | {n} postings | 15 | WEB-20, WEB-23 | Exact form. "12 postings", "60 postings". ICU: `{n, plural, one {# posting} other {# postings}}` |
| `postings.count.allOne` | Count line | No filter, all loaded, `{n}` = 1 | 1 posting | 9 | WEB-20 | Exact |
| `postings.count.partial` | Count line | No filter, more remain | Showing {loaded} of {n} postings | 36 | WEB-20, WEB-21 | Exact form. "Showing 25 of 1,204 postings". `{n}` is never 1 here, so no singular |
| `postings.count.filteredAll` | Count line | Filter on, all loaded, `{n}` ≠ 1 | {n} matching postings | 24 | WEB-20, WEB-42 | Exact form. "12 matching postings". ICU: `{n, plural, one {# matching posting} other {# matching postings}}` |
| `postings.count.filteredAllOne` | Count line | Filter on, all loaded, `{n}` = 1 | 1 matching posting | 18 | WEB-20 | Exact |
| `postings.count.filteredPartial` | Count line | Filter on, more remain | Showing {loaded} of {n} matching postings | 48 | WEB-19, WEB-20 | Exact form. "Showing 25 of 312 matching postings"; worst case "Showing 1,000 of 12,345 matching postings" is 42 |
| `postings.rankHint.filtered` | Rank hint | Ranked tab, filter on, 1 or more rows | Ranks are positions in the full Ranked list, so they can skip numbers here. | 80 | WEB-30 | Exact. 76 characters. Helper text, wraps to two lines at 375px |
| `postings.loadMore.idle` | Load more | More remain, not busy, no error | Load more | 10 | WEB-22 to WEB-25 | Exact |
| `postings.loadMore.busy` | Load more | Request in flight | Loading… | 10 | WEB-25 | Exact. One `…` character, not three dots |
| `postings.loadMore.retry` | Load more | Last page request failed (r2: including a statement timeout, after two retries) | Try again | 10 | WEB-26, WEB-27 | Exact. Same label as r4 `C-ERR-1` |
| `postings.loadMore.error` | Load-more error line | Last page request failed (r2: including a statement timeout, after two retries) | Couldn't load more postings. The ones above are still here. | 64 | WEB-26, WEB-27 | Exact. 59 characters. Cause, then what is safe |
| `postings.announce.viewSettled` | Status region | Tab, family, keyword or clear change settles with rows | {countLine} | 48 | WEB-42 | The exact `postings.count.*` string now on screen, with no added punctuation. Example: "12 matching postings" |
| `postings.announce.filterEmpty` | Status region | Change settles, filter on, `totalCount` = 0 | No postings match these filters | 32 | WEB-31 | Same text as `postings.filterEmpty.title` |
| `postings.announce.loadedMore` | Status region | After Load more, `{k}` ≠ 1, more remain | {k} more postings loaded. Showing {loaded} of {n}. | 56 | WEB-43 | Exact form. "25 more postings loaded. Showing 50 of 60." ICU: `{k, plural, one {# more posting loaded} other {# more postings loaded}}. Showing {loaded} of {n}.` |
| `postings.announce.loadedMoreOne` | Status region | After Load more, `{k}` = 1, more remain | 1 more posting loaded. Showing {loaded} of {n}. | 56 | WEB-43 (plural form) | Singular of the line above. Not quoted by Gherkin |
| `postings.announce.loadedAll` | Status region | After Load more, `{k}` ≠ 1, last page | {k} more postings loaded. All {n} are shown. | 56 | WEB-28 | Exact form. "24 more postings loaded. All 49 are shown." `{n}` is at least 26 here, so "All {n}" never needs a singular |
| `postings.announce.loadedAllOne` | Status region | After Load more, `{k}` = 1, last page | 1 more posting loaded. All {n} are shown. | 56 | WEB-28 (plural form) | Singular of the line above. Not quoted by Gherkin |
| `postings.announce.nothingNew` | Status region | After Load more, `{k}` = 0, more remain | No new postings on that page. Load more to keep going. | 60 | WEB-29 | Exact. 54 characters |
| `postings.announce.loadFailed` | Status region | After Load more fails (r2: including a statement timeout) | Couldn't load more postings. The ones above are still here. | 64 | WEB-26 | Same text as `postings.loadMore.error` |
| `postings.announce.restarted` | Status region | "Try again" after a 400 restarted the list from page 1 and succeeded | The list started over from the top. {countLine}. | 72 | WEB-27 (behaviour only) | Copywriter decision, closes the spec draft. `{countLine}` is the exact `postings.count.*` string now on screen, then a period. Two whole sentences, so a translator can reorder or replace either. Examples: "The list started over from the top. Showing 25 of 60 postings." / "The list started over from the top. 12 matching postings." Not asserted by Gherkin (spec Q5) |
| `postings.filterEmpty.title` | Filter empty state | Filter on, `totalCount` = 0 (h2) | No postings match these filters | 32 | WEB-31, WEB-33, WEB-35 | Exact |
| `postings.filterEmpty.text` | Filter empty state | as above | Try fewer words in the title search or more role families. | 64 | WEB-31 | Exact. 58 characters. Names both ways to widen the view |
| `postings.filterEmpty.action` | Filter empty state | as above (outline button) | Clear filters | 14 | WEB-31, WEB-32, WEB-34 | Exact. Same label as `postings.clearFilters.button` |

#### Existing slots this slice renders (12, unchanged)

| Key (slot ID) | Screen/Component | State | Copy | Char limit | Gherkin ID | Notes |
|---|---|---|---|---|---|---|
| `postings.loadError.alert` | Page load error | First page failed (r2: network, 5xx, or the api's 5 s statement timeout, after two retries) | Couldn't load this page. | existing | (r2) WEB-49, WEB-51 | r4 `C-ERR-1`, verbatim. (r2) Keeps `role="alert"` (WEB-49). Names no cause, so it stays true for a timeout |
| `postings.loadError.retry` | Page load error | as above | Try again | existing | (r2) WEB-49, WEB-51 | r4 `C-ERR-1`, verbatim. (r2) Resends the same request; safe after a timeout |
| `postings.waitingNotice.text` | Waiting notice | Ranked, `{q}` > 0, any filter (r2: rendered with `role="status"`) | {q} saved link(s) aren't checked yet. They're checked when the cost pause ends, then ranked with the rest. | existing | WEB-39 | r4 `C-LINK-11`, verbatim. `copy.ts` `waitingNotice`. (r2) Text unchanged for the polite status role (8d.24) |
| `postings.waitingNotice.link` | Waiting notice | as above, links to `/postings?tab=all` | See them | existing | WEB-39 | r4, verbatim |
| `postings.firstRun.title` | First-run empty state | No filter, no posting on any tab | No Job Postings yet | existing | WEB-34, WEB-36 | r4 `C-EMPTY-2`, verbatim |
| `postings.firstRun.text` | First-run empty state | as above | Discovery runs every day at 08:00 WAT across your enabled Job Sources. You can also paste a job link. | existing | none | r4 `C-EMPTY-2`, verbatim |
| `postings.firstRun.action` | First-run empty state | as above, links to `/sources` | Choose Job Sources | existing | WEB-34, WEB-36 | r4 `C-EMPTY-2`, verbatim |
| `postings.rankedEmpty.title` | Ranked zero state | No filter, Ranked, no rows, postings exist | Nothing eligible right now | existing | WEB-37, WEB-38 | r4, verbatim |
| `postings.rankedEmpty.text` | Ranked zero state | as above | No current Job Posting passes Eligibility with a strong core Match. Skipped ones are on the Skipped and excluded tab. | existing | none | r4, verbatim |
| `postings.list.familyColumn` | Posting table | Always, lg and up | Role family | existing | none | r4, verbatim |
| `postingDetail.meta.familyLabel` | Posting detail page | Posting has a family | Role family | existing | WEB-03 | Value is a `postings.family.*` label. `copy.ts` `roleFamilyLabel` already holds the nine labels above |
| `postings.list.skipNotSoftware` | Posting row reason line | Skip reason `not_software_role` | Skipped: not a software engineering role. | existing | PRE-06 | Verbatim from `copy.ts` `NOT_SOFTWARE_LINE` and `pre-filter-titles.feature` |

### Launch copy

**Not in scope.** The Job Postings page sits behind sign-in.

### Accessibility text

| Element | Accessible text | Source key | Notes |
|---|---|---|---|
| Filter bar landmark | Filter Job Postings | `postings.filterBar.landmark` | `aria-label` on `role="search"` or `<search>` |
| Title search input | Search job titles | `postings.search.label` | Visually hidden `<label>`. The placeholder "e.g. React" is a hint, never the name |
| Clear search button (icon `X`) | Clear title search | `postings.search.clear` | Icon is `aria-hidden="true"` |
| Search icon | none | n/a | Decorative, `aria-hidden="true"` |
| Role family trigger, none checked | Role family | `postings.familyMenu.trigger` | (r1) `aria-haspopup="dialog"`, `aria-expanded` from Base UI |
| Role family trigger, 1 or more checked | Role family {count} selected | `trigger` + `badgeCount` + `triggerSelected` | Visible text starts the name (WCAG 2.5.3). Example: "Role family 2 selected" |
| Chevron icon | none | n/a | Decorative |
| Family panel (r1) | Role family | `postings.familyMenu.title` | Non-modal `role="dialog"` named by its visible title (`aria-labelledby`) |
| Family panel close button (icon `X`) (r1) | Close | `postings.familyMenu.close` | Real `<button>`; icon `aria-hidden="true"`. Escape and Close return focus to the "Role family" button |
| Family checkboxes (r1) | The family label | `postings.family.*` | `<label>` wraps each `Checkbox`; state is `aria-checked`. Check mark decorative |
| Family checkbox group (r1) | Show these role families | `postings.familyMenu.groupLabel` | `<fieldset>` with a visible `<legend>`, so each checkbox is announced with the group name. Not the overlay title |
| Load more, busy | Loading… | `postings.loadMore.busy` | `aria-busy="true"`, `aria-disabled="true"`, never `disabled` |
| Load more, after failure | Try again | `postings.loadMore.retry` | `aria-describedby` points to the error line, so the button reads "Try again, Couldn't load more postings. The ones above are still here." |
| Load-more error icon (`CircleAlert`) | none | n/a | Decorative; the text carries the meaning |
| Filter empty state icon (`SearchX`) | none | n/a | Decorative |
| Status region | One of `postings.announce.*` | `postings.announce.*` | One visually hidden `<p role="status">`. Clear before repeating a message. Silent on first load and on polls |
| List section | Existing tab-name label | r4 | `aria-busy` while fetching; `aria-live` removed. (r2) Stays busy through React Query's retries after a timeout |
| Waiting notice (r2) | Its visible text and link "See them" | `postings.waitingNotice.text`, `.link` | (r2) `role="status"` on the `Alert` (8d.24, WEB-39), outside the hidden status region. `Clock` icon decorative |
| Page load error (r2) | "Couldn't load this page." and "Try again" | `postings.loadError.alert`, `.retry` | (r2) Keeps `role="alert"` (WEB-49), also after a timeout |

### Conflicts

None. (r2) Still none for slice 8d.

(r2) The r1 "menu" paragraph below is history: the Gherkin now says "panel" and "checkbox" in WEB-01, WEB-02, WEB-04, WEB-11, WEB-18, WEB-40, WEB-41 and WEB-42.

(r1) Every Gherkin-quoted string in slice 8 is reproduced here word for word, including the strings the spec r2 Gherkin revision adds ("Role family" as the panel title, "Close"). Where the current Gherkin says "menu" (WEB-01, WEB-02, WEB-04, WEB-11, WEB-18, WEB-40, WEB-41, WEB-42), this deck follows spec r2 and its proposed "panel"/"checkbox" wording; that revision is already owned by the gherkin writer, and it changes step wording only, no UI string in this deck. Until it lands, WEB-41's "each menu item by its family label" maps to each checkbox by its family label.

Original note: every Gherkin-quoted string in slice 8 is reproduced here word for word. Three slots were open to the copywriter and are now decided: `postings.search.placeholder` ("e.g. React"), `postings.familyMenu.showAll` (draft kept), `postings.announce.restarted` (new wording). None of them is quoted by Gherkin, so no revision is needed.

Non-blocking notes:

- Spec Q4: `postings.filterEmpty.text` stays exact. It is longer than it needs to be, but it is clear and fits its budget, so I am not asking for a Gherkin revision.
- `postings.waitingNotice.text` uses "link(s)". A real plural would read better, but it is r4 copy quoted by WEB-39 and outside this slice's scope. Left for a later r4 revision.

### TL;DR for downstream agents

(r2) The current deck is `epics/active/EPIC-0001-job-application-assistant/copy-deck-slice-08-postings-paging-filter.r2.md`; it supersedes r1. Slice 8d adds and changes no string: all 56 keys and their text are exactly as in r1. Frontend has no copy work. The waiting notice keeps its text and moves to `role="status"`. A timed-out list query uses the existing strings: "Couldn't load this page." with "Try again" for the first page (still `role="alert"`), and the load-more error line, "Try again" and the load-failed announcement for Load more. A keyword of only invisible characters shows the existing unfiltered count strings and no message. QA asserts the same quoted strings as before; the slice 8d scenarios quote only existing strings. No strings are pending a Gherkin decision.

The r1 TL;DR follows.

(r1) The current deck is `epics/active/EPIC-0001-job-application-assistant/copy-deck-slice-08-postings-paging-filter.r1.md`; it supersedes the original deck. Keys are the design spec r2 slot IDs and are authoritative; build strings from keys, not from prose in the spec. All 56 slots are filled (44 new, 12 existing, unchanged from r4 and `copy.ts`). New in r1: the family panel's title `postings.familyMenu.title` is "Role family" and its close button `postings.familyMenu.close` is named "Close". No other UI string changed; only "menu" wording in situations and accessibility notes became "panel". The Load more labels ("Load more", "Loading…", "Try again") are unchanged and fit the spec r2 `sm:min-w-32` width. Every string the Gherkin quotes is verbatim, so QA asserts them as written: "Filter Job Postings", "Search job titles", "Clear title search", "Role family" plus " selected", "Show these role families", the nine family labels, (r1) the panel title "Role family" and its close button "Close", "Clear filters", the count forms ("{n} postings", "1 posting", "Showing {loaded} of {n} postings", "{n} matching postings", "1 matching posting", "Showing {loaded} of {n} matching postings"), the rank hint, "Load more", "Loading…", "Try again", the load-more error line, the announcements and the filter empty state. Frontend picks count and announcement slots by filter state and `nextCursor`, uses the `…One` slots when the number is 1, and formats numbers with `en-US` grouping. Copywriter decisions: placeholder "e.g. React", "Show all role families", and the restart announcement "The list started over from the top. {countLine}." No strings are pending a Gherkin decision.
