# EPIC-0002 owner decision D22 (2026-12-02)

The owner wants their hiring search to target Saudi Arabia, UAE and Qatar. The links had no country filter, so FEAT-0007 D20 adds `targetCountries` to Job Preferences. This decision records the form change on this epic's side.

**D22.** Job Preferences gains one list, **"Countries to search"**, between "Countries you can work in without sponsorship" and "Countries you won't relocate to".

- Saved as `targetCountries: CountryCode[]`, saved order, unique, any supported country. Empty means no country filter and is the default for every existing row.
- Optional on the `PUT /v1/me/preferences` wire: omitting it saves `[]`. Old clients and rows keep working; the read always returns the key.
- Copy: label "Countries to search"; help "Eve adds these countries and their main cities to the hiring search links. Leave empty to search everywhere."; field error "Choose a supported country."
- The field changes no eligibility rule: it only feeds the hiring search links and the daily summary.
- The country picker is the existing one, so the 30-country catalog, names and sorting are unchanged.

References: `packages/contracts/src/preferences.ts` (v1.34.0), `apps/web/src/features/edit-job-preferences/`, FEAT-0007 D20.
