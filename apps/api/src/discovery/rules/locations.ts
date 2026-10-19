/** AC 4.3: relocation to these countries is violated. Headquarters there are not. */
export const EXCLUDED_RELOCATION_COUNTRIES: readonly string[] = ["Oman", "Turkey", "Jordan", "Lebanon", "Thailand"]

/** Country names, aliases and large cities, folded to lower case, for reading a relocation destination. */
const PLACES: ReadonlyArray<readonly [country: string, names: readonly string[]]> = [
  ["Oman", ["oman", "muscat"]],
  ["Turkey", ["turkey", "turkiye", "istanbul", "ankara", "izmir"]],
  ["Jordan", ["jordan", "amman"]],
  ["Lebanon", ["lebanon", "beirut"]],
  ["Thailand", ["thailand", "bangkok", "chiang mai", "phuket"]],
  ["Germany", ["germany", "berlin", "munich", "hamburg", "frankfurt", "cologne"]],
  ["Netherlands", ["netherlands", "the netherlands", "holland", "amsterdam", "rotterdam", "utrecht", "the hague"]],
  ["United Arab Emirates", ["united arab emirates", "uae", "dubai", "abu dhabi"]],
  ["Canada", ["canada", "toronto", "vancouver", "montreal", "ottawa", "calgary"]],
  ["United Kingdom", ["united kingdom", "uk", "england", "london", "manchester", "edinburgh"]],
  ["United States", ["united states", "usa", "new york", "san francisco", "seattle", "austin", "boston"]],
  ["Ireland", ["ireland", "dublin"]],
  ["Portugal", ["portugal", "lisbon", "porto"]],
  ["Spain", ["spain", "madrid", "barcelona", "valencia"]],
  ["France", ["france", "paris", "lyon"]],
  ["Poland", ["poland", "warsaw", "krakow"]],
  ["Sweden", ["sweden", "stockholm"]],
  ["Denmark", ["denmark", "copenhagen"]],
  ["Norway", ["norway", "oslo"]],
  ["Switzerland", ["switzerland", "zurich", "geneva"]],
  ["Singapore", ["singapore"]],
  ["Saudi Arabia", ["saudi arabia", "riyadh", "jeddah"]],
  ["Qatar", ["qatar", "doha"]],
]

/** Countries named in `folded` text (already lower case), in the order they appear. */
export function countriesIn(folded: string): string[] {
  const found: Array<[index: number, country: string]> = []
  for (const [country, names] of PLACES) {
    for (const name of names) {
      const match = new RegExp(`(^|[^a-z])${escape(name)}([^a-z]|$)`).exec(folded)
      if (match) found.push([match.index, country])
    }
  }
  found.sort((a, b) => a[0] - b[0])
  return [...new Set(found.map(([, country]) => country))]
}

/** The country whose name or city begins `folded` (lower case), or null. "react server components" is null. */
export function countryAtStart(folded: string): string | null {
  for (const [country, names] of PLACES) {
    for (const name of names) {
      if (new RegExp(`^${escape(name)}([^a-z]|$)`).test(folded)) return country
    }
  }
  return null
}

export function isExcludedCountry(country: string): boolean {
  return EXCLUDED_RELOCATION_COUNTRIES.includes(country)
}

function escape(text: string): string {
  return text.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")
}
