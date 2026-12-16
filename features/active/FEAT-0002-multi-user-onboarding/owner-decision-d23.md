# EPIC-0002 owner decision D23 (2026-12-09)

The owner asked to filter Indian jobs out of the job feed. `excludedRelocationCountries` already held `IN` and `PK` (D21), so a posting that requires relocation to India, or that board data or wording restricts to India, was excluded. A remote posting that only located itself there ("Remote, India", "Location: Remote, India", "Remote (India)") stayed Unverified and could still appear, and an employer merely headquartered there stayed eligible.

**D23.** A posting that locates itself in a country in the Candidate's `excludedRelocationCountries` is a location violation, even on a remote role and even when the text states no restriction. Only a bare location list counts. A sentence that merely names the country ("Our headquarters are in India", "Our founders studied in India") and a posting open to the Candidate's own country ("Remote, India or Nigeria") are untouched, as is a country the Candidate has not excluded.

Consequences, accepted:

- The same list now filters both places the Candidate will not relocate to and places a remote role is located in. The Job Preferences copy still reads "Countries you won't relocate to".
- `LOCATION_LIST` also accepts `in`, so "Remote in India" and "Remote in Nigeria" read as location lists like "Remote, India".
- The rule follows each Candidate's list; no country is hard-coded.

Implemented in `locationForRemote` and `excludedLocation` (`apps/api/src/discovery/rules/eligibility.ts`). Pinned by `eligibility.spec.ts` ("excluded-country locations").
