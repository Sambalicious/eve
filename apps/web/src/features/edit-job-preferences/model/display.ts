import { SUPPORTED_COUNTRIES, type RegionKey } from "@eve/contracts"

import type { CountryCode } from "@/entities/job-preferences"

/**
 * Country and currency names come from the platform's CLDR data (`Intl.DisplayNames`,
 * English), not authored copy; the copy deck has no slot for them (frontend-spec
 * BLOCKER[copywriter] B1-CW-1). Region labels are the region table's own names.
 */
const regionNames = new Intl.DisplayNames(["en"], { type: "region" })
const currencyNames = new Intl.DisplayNames(["en"], { type: "currency" })

export const countryName = (code: CountryCode): string => regionNames.of(code) ?? code

/** The 28 supported countries, by English name. */
export const COUNTRY_OPTIONS: readonly CountryCode[] = (Object.keys(SUPPORTED_COUNTRIES) as CountryCode[]).sort((a, b) =>
  countryName(a).localeCompare(countryName(b), "en")
)

/** "EUR, Euro" (F4 step 10). */
export const currencyOption = (code: string): string => `${code}, ${currencyNames.of(code) ?? code}`

/** Interim region labels for `C-PREF-REGIONS` (BLOCKER[copywriter] B1-CW-1). */
export const REGION_LABEL: Record<RegionKey, string> = {
  africa: "Africa",
  emea: "EMEA",
  europe: "Europe",
  eu: "EU",
  middle_east: "Middle East",
  north_america: "North America",
  americas: "Americas",
  latam: "LATAM",
  apac: "APAC",
  asia: "Asia",
  uk: "UK",
  us: "US",
}

/** IANA zones the browser knows, plus UTC and any saved zone it doesn't list (the server is authoritative). */
export function timeZoneOptions(current: string): readonly string[] {
  const zones = new Set(["UTC", ...Intl.supportedValuesOf("timeZone")])
  if (current !== "") zones.add(current)
  return [...zones].sort()
}

/** `{date time}` for `prefs.save.applies`, in the Candidate's saved time zone: "28 Oct 2026, 13:00". */
export function formatSavedAt(iso: string, timeZone: string): string {
  const date = new Date(iso)
  const zone = (() => {
    try {
      new Intl.DateTimeFormat("en-GB", { timeZone })
      return timeZone
    } catch {
      return "UTC"
    }
  })()
  const day = new Intl.DateTimeFormat("en-GB", { timeZone: zone, day: "numeric", month: "short", year: "numeric" }).format(date).replace(/\bSept\b/, "Sep")
  const time = new Intl.DateTimeFormat("en-GB", { timeZone: zone, hour: "2-digit", minute: "2-digit", hourCycle: "h23" }).format(date)
  return `${day}, ${time}`
}
