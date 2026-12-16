# EPIC-0002 owner decision D21 (2026-12-02)

The owner asked for India and Pakistan to be added to "Countries you won't relocate to". Neither was a supported country, so `excludedRelocationCountries` could not hold them: `countryCodeSchema` is the 28 keys of `SUPPORTED_COUNTRIES`, and the Job Preferences form offers exactly those.

**D21.** India (`IN`, `Asia/Kolkata`) and Pakistan (`PK`, `Asia/Karachi`) join `SUPPORTED_COUNTRIES` and the api's `PLACES` catalog, so they can be excluded from relocation and appear in the Job Preferences country lists. India leaves `OTHER_COUNTRIES`; `PLACES` is now the one catalog for supported countries.

Consequences, accepted:

- Both countries also become valid home countries and work-authorization choices. No Candidate has to use them.
- The pinned country-name table in `copy-deck.r6.md` moves from 28 to 30 entries (CLDR 48 English: "India", "Pakistan"); the 0018 owner row is unchanged.
- Eligibility now reads a relocation destination in either country through `PLACES`, so an excluded code turns a posting that requires that move into a violation.

Recorded in `packages/contracts/src/preferences.ts`, `apps/api/src/discovery/rules/places.ts`, `apps/web/src/features/edit-job-preferences/model/display.ts` and the copy deck.
