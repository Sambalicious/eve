import { afterEach, describe, expect, it, vi } from "vitest"

import { roleFamilySchema } from "./discovery.js"
import { HIRING_SEARCH_INPUTS_PATH, hiringSearchInputsResponseSchema } from "./stack-posts.js"
import * as links from "./stack-search-links.js"
import {
  HIRING_PHRASES,
  HIRING_SEARCH_GROUP_SIZE,
  ROLE_FAMILY_HIRING_PHRASES,
  STACK_SEARCH_GROUP_SIZE,
  buildHiringBroadSearch,
  buildHiringSearchGroups,
  buildStackSearchGroups,
  hiringFamilies,
  hiringHintTermSchema,
  hiringHintTerms,
  resolveHiringFamily,
} from "./stack-search-links.js"

/**
 * EPIC-0007 Phase 1, contract v1.19.0 (api-contract.md "Phase 1"; hiring-search-links.feature).
 * Expected strings are copied from the contract and the Gherkin, not derived from the code.
 */
const decoded = (url: string, key: string) => new URL(url).searchParams.get(key)
const raw = (url: string, key: string) => new URL(url).search.slice(1).split("&").find((pair) => pair.startsWith(`${key}=`))!.slice(key.length + 1)

const HIRING = '("we\'re hiring" OR "we are hiring" OR "now hiring" OR "join our team")'
const FRONTEND = '("frontend engineer" OR "frontend developer" OR "front-end engineer")'
const SOFTWARE = '("software engineer" OR "software developer")'
/** D-E7-9: the first two phrases of each fixed clause, as the LinkedIn link carries them. */
const HIRING_LINKEDIN = '("we\'re hiring" OR "now hiring")'
const FRONTEND_LINKEDIN = '("frontend engineer" OR "frontend developer")'
const ALL_HINTS = { remoteAccepted: true, relocationAccepted: true, sponsorshipNeededForRelocation: true }

/**
 * api-contract.md "Worked example" (PRD AC 3.4), byte for byte, with the D-E7-9 LinkedIn
 * loosening: two phrases per fixed clause and no hint clause. Google and the alert query
 * keep every clause.
 */
const AC_3_4 = {
  linkedinExpression: `("we're hiring" OR "now hiring") AND ("React" OR "TypeScript")`,
  linkedin:
    "https://www.linkedin.com/search/results/content/?keywords=(%22we%27re%20hiring%22%20OR%20%22now%20hiring%22)%20AND%20(%22React%22%20OR%20%22TypeScript%22)&sortBy=%22date_posted%22&datePosted=%22past-week%22",
  google:
    "https://www.google.com/search?q=site%3Alinkedin.com%2Fposts%20(%22we%27re%20hiring%22%20OR%20%22we%20are%20hiring%22%20OR%20%22now%20hiring%22%20OR%20%22join%20our%20team%22)%20(%22frontend%20engineer%22%20OR%20%22frontend%20developer%22%20OR%20%22front-end%20engineer%22)%20(%22React%22%20OR%20%22TypeScript%22)%20(%22remote%22%20OR%20%22relocation%22%20OR%20%22visa%20sponsorship%22)&tbs=qdr%3Aw",
  alertsQuery:
    'site:linkedin.com/posts ("we\'re hiring" OR "we are hiring" OR "now hiring" OR "join our team") ("frontend engineer" OR "frontend developer" OR "front-end engineer") ("React" OR "TypeScript") ("remote" OR "relocation" OR "visa sponsorship")',
}

const example = () => buildHiringSearchGroups({ family: "senior_frontend", frameworks: ["React"], technologies: ["TypeScript"], hintTerms: hiringHintTerms(ALL_HINTS) })

describe("v1.19.0 constants (AC 2.1, 2.4, D4)", () => {
  it("hiring groups hold 4 terms; Stack posts groups keep 8", () => {
    expect(HIRING_SEARCH_GROUP_SIZE).toBe(4)
    expect(STACK_SEARCH_GROUP_SIZE).toBe(8)
  })

  it("the hiring phrases are fixed, in order, with a straight apostrophe", () => {
    expect(HIRING_PHRASES).toEqual(["we're hiring", "we are hiring", "now hiring", "join our team"])
  })

  it("the phrase table has exactly the 13 role family keys, and only Other has no phrase", () => {
    expect(Object.keys(ROLE_FAMILY_HIRING_PHRASES).sort()).toEqual([...roleFamilySchema.options].sort())
    expect(roleFamilySchema.options.filter((family) => ROLE_FAMILY_HIRING_PHRASES[family].length === 0)).toEqual(["other"])
  })

  it("the phrase table cannot be changed at runtime", () => {
    expect(Object.isFrozen(ROLE_FAMILY_HIRING_PHRASES)).toBe(true)
  })

  it('no phrase contains a double quote (HSL "No phrase contains a double quote")', () => {
    const all = [...HIRING_PHRASES, ...Object.values(ROLE_FAMILY_HIRING_PHRASES).flat()]
    expect(all.filter((phrase) => phrase.includes('"'))).toEqual([])
  })

  it('no phrase carries a seniority word except the PRD\'s lead titles (HSL "No phrase carries a seniority word")', () => {
    const allowed = new Set(["tech lead", "technical lead", "lead engineer"])
    const offenders = Object.values(ROLE_FAMILY_HIRING_PHRASES)
      .flat()
      .filter((phrase) => !allowed.has(phrase) && /\b(senior|junior|staff|principal|intern|lead)\b/i.test(phrase))
    expect(offenders).toEqual([])
  })

  it("the hint terms are the three AC 2.5 terms in order", () => {
    expect(hiringHintTermSchema.options).toEqual(["remote", "relocation", "visa sponsorship"])
  })
})

describe("hiringHintTerms (AC 2.5, HSL \"Hint terms follow the Candidate's Job Preferences\")", () => {
  it.each([
    [true, true, true, ["remote", "relocation", "visa sponsorship"]],
    [true, false, false, ["remote"]],
    [true, false, true, ["remote"]],
    [false, true, false, ["relocation"]],
    [false, true, true, ["relocation", "visa sponsorship"]],
    [false, false, true, []],
    [false, false, false, []],
  ])("remote %s, relocation %s, sponsorship %s -> %j", (remoteAccepted, relocationAccepted, sponsorshipNeededForRelocation, expected) => {
    expect(hiringHintTerms({ remoteAccepted, relocationAccepted, sponsorshipNeededForRelocation })).toEqual(expected)
  })

  it("no Job Preferences gives no hint terms", () => {
    expect(hiringHintTerms(null)).toEqual([])
  })
})

describe("hiringFamilies and resolveHiringFamily (AC 2.2, 3.7, threat model P1-5)", () => {
  it("keeps targets with phrases, in catalog order, unique", () => {
    expect(hiringFamilies(["backend", "fullstack", "senior_frontend"])).toEqual(["senior_frontend", "fullstack", "backend"])
    expect(hiringFamilies(["mobile", "other", "mobile"])).toEqual(["mobile"])
    expect(hiringFamilies(["other"])).toEqual([])
    expect(hiringFamilies([...roleFamilySchema.options])).toHaveLength(12)
  })

  it("uses a requested family that is a target with phrases", () => {
    expect(resolveHiringFamily(["senior_frontend", "backend"], "backend")).toBe("backend")
  })

  it.each([null, undefined, "", "__proto__", "constructor", "toString", "<script>", "mobile", "other", "BACKEND", " backend"])("falls back to the first family for requested %j", (requested) => {
    expect(resolveHiringFamily(["backend", "senior_frontend", "other"], requested)).toBe("senior_frontend")
  })

  it("is null when no target family has phrases, whatever is requested", () => {
    expect(resolveHiringFamily(["other"], "other")).toBeNull()
    expect(resolveHiringFamily(["other"], "senior_frontend")).toBeNull()
  })
})

describe("buildHiringSearchGroups: the PRD AC 3.4 example (HSL LinkedIn and Google link scenarios)", () => {
  it("matches the contract's worked example byte for byte", () => {
    const groups = example()
    expect(groups).toHaveLength(1)
    expect(groups[0]).toEqual({
      label: "React, TypeScript",
      terms: ["React", "TypeScript"],
      linkedinExpression: AC_3_4.linkedinExpression,
      googleExpression: AC_3_4.alertsQuery.slice("site:linkedin.com/posts ".length),
      linkedin: AC_3_4.linkedin,
      google: AC_3_4.google,
      alertsQuery: AC_3_4.alertsQuery,
    })
  })

  it("the decoded Google q equals the Alerts query string; one Google link, no articles link", () => {
    const [group] = example()
    expect(decoded(group!.google, "q")).toBe(group!.alertsQuery)
    expect(decoded(group!.google, "tbs")).toBe("qdr:w")
    expect(Object.keys(group!).filter((key) => key.toLowerCase().includes("google"))).toEqual(["googleExpression", "google"])
  })

  it("encodes the apostrophe and the quotes in sortBy and datePosted", () => {
    const [group] = example()
    for (const value of [raw(group!.linkedin, "keywords"), raw(group!.google, "q")]) expect(value).not.toContain("'")
    expect(decoded(group!.linkedin, "keywords")).toContain("we're hiring")
    expect(raw(group!.linkedin, "sortBy")).toBe("%22date_posted%22")
    expect(raw(group!.linkedin, "datePosted")).toBe("%22past-week%22")
  })

  it("never excludes hiring posts", () => {
    const [group] = example()
    for (const text of [group!.linkedinExpression, group!.googleExpression, group!.alertsQuery, group!.linkedin, group!.google]) {
      expect(text).not.toMatch(/NOT hiring|-hiring|-job|\/pulse/)
    }
  })
})

describe("buildHiringSearchGroups: clauses and groups (AC 2.1-2.5, 3.2, 3.3)", () => {
  it.each(roleFamilySchema.options.filter((family) => family !== "other"))("%s uses its phrases as the role clause", (family) => {
    const [group] = buildHiringSearchGroups({ family, frameworks: ["React"], technologies: [], hintTerms: [] })
    const role = `(${ROLE_FAMILY_HIRING_PHRASES[family].map((phrase) => `"${phrase}"`).join(" OR ")})`
    expect(group!.alertsQuery).toBe(`site:linkedin.com/posts ${HIRING} ${role} ("React")`)
  })

  it("the Gherkin role clauses for single-phrase and three-phrase families", () => {
    const query = (family: (typeof roleFamilySchema.options)[number]) => buildHiringSearchGroups({ family, frameworks: ["React"], technologies: [], hintTerms: [] })[0]!.alertsQuery
    expect(query("product_engineering")).toBe(`site:linkedin.com/posts ${HIRING} ("product engineer") ("React")`)
    expect(query("devops_platform")).toBe(`site:linkedin.com/posts ${HIRING} ("DevOps engineer" OR "site reliability engineer" OR "SRE") ("React")`)
  })

  it("Other gives no group", () => {
    expect(buildHiringSearchGroups({ family: "other", frameworks: ["React"], technologies: [], hintTerms: ["remote"] })).toEqual([])
  })

  it("a family value outside the table gives no group (no inherited key is read)", () => {
    expect(buildHiringSearchGroups({ family: "__proto__" as never, frameworks: ["React"], technologies: [], hintTerms: [] })).toEqual([])
  })

  it("no technologies give one any-technology group with no technology clause, and the LinkedIn link carries no hint clause", () => {
    const groups = buildHiringSearchGroups({ family: "senior_frontend", frameworks: [], technologies: [], hintTerms: hiringHintTerms(ALL_HINTS) })
    expect(groups).toHaveLength(1)
    expect(groups[0]).toMatchObject({ label: "", terms: [], linkedinExpression: `${HIRING_LINKEDIN} AND ${FRONTEND_LINKEDIN}` })
    expect(groups[0]!.googleExpression).toBe(`${HIRING} ${FRONTEND} ("remote" OR "relocation" OR "visa sponsorship")`)
  })

  it("no technologies and no Job Preferences give hiring and role clauses only", () => {
    const [group] = buildHiringSearchGroups({ family: "senior_frontend", frameworks: [], technologies: [], hintTerms: hiringHintTerms(null) })
    expect(decoded(group!.linkedin, "keywords")).toBe(`${HIRING_LINKEDIN} AND ${FRONTEND_LINKEDIN}`)
  })

  it('"React", remote only gives a ("remote") hint clause on Google; the LinkedIn link stays loose', () => {
    const remote = buildHiringSearchGroups({ family: "senior_frontend", frameworks: ["React"], technologies: [], hintTerms: hiringHintTerms({ remoteAccepted: true, relocationAccepted: false, sponsorshipNeededForRelocation: true }) })
    expect(remote[0]!.linkedinExpression).toBe(`${HIRING_LINKEDIN} AND ("React")`)
    expect(remote[0]!.googleExpression).toBe(`${HIRING} ${FRONTEND} ("React") ("remote")`)
    const none = buildHiringSearchGroups({ family: "senior_frontend", frameworks: ["React"], technologies: [], hintTerms: hiringHintTerms(null) })
    expect(none[0]!.linkedinExpression).toBe(`${HIRING_LINKEDIN} AND ("React")`)
  })

  it("orders Frameworks then Technologies in saved order and entered form, without dedupe", () => {
    const [group] = buildHiringSearchGroups({ family: "senior_frontend", frameworks: ["nestjs", "React"], technologies: ["postgreSQL", "react"], hintTerms: [] })
    expect(group!.terms).toEqual(["nestjs", "React", "postgreSQL", "react"])
    expect(group!.label).toBe("nestjs, React, postgreSQL, react")
  })

  it.each([
    [0, 0, 1, 0],
    [1, 0, 1, 1],
    [4, 0, 1, 4],
    [5, 0, 2, 1],
    [3, 2, 2, 1],
    [20, 19, 10, 3],
    [20, 20, 10, 4],
    [0, 40, 10, 4],
  ])("%d frameworks + %d technologies -> %d groups, last of %d", (f, t, groups, last) => {
    const built = buildHiringSearchGroups({
      family: "senior_frontend",
      frameworks: Array.from({ length: f }, (_, i) => `F${i + 1}`),
      technologies: Array.from({ length: t }, (_, i) => `T${i + 1}`),
      hintTerms: [],
    })
    expect(built).toHaveLength(groups)
    expect(built.at(-1)!.terms).toHaveLength(last)
    expect(built.flatMap((g) => g.terms)).toHaveLength(f + t)
  })

  it("a group spans the Frameworks/Technologies boundary, and every group repeats the same fixed clauses", () => {
    const built = buildHiringSearchGroups({ family: "senior_frontend", frameworks: ["React", "Next.js", "Vue"], technologies: ["TypeScript", "GraphQL"], hintTerms: ["remote"] })
    expect(built.map((g) => g.label)).toEqual(["React, Next.js, Vue, TypeScript", "GraphQL"])
    for (const group of built) {
      expect(group.linkedinExpression.startsWith(`${HIRING_LINKEDIN} AND (`)).toBe(true)
      expect(group.linkedinExpression).not.toContain('"remote"')
      expect(group.googleExpression.endsWith('("remote")')).toBe(true)
    }
  })

  it("a term containing spaces stays one quoted term", () => {
    const [group] = buildHiringSearchGroups({ family: "senior_frontend", frameworks: [], technologies: ["Google Cloud", "React Native"], hintTerms: [] })
    expect(group!.linkedinExpression).toBe(`${HIRING_LINKEDIN} AND ("Google Cloud" OR "React Native")`)
  })

  it("is deterministic: equal input gives equal links (page and summary build the same)", () => {
    expect(example()).toEqual(example())
  })
})

describe("buildHiringSearchGroups: encoding (AC 3.4-3.6, 3.9; threat model P1-1)", () => {
  it.each([
    ["C#", "#", "%23"],
    ["C++", "+", "%2B"],
    ["CI/CD", "/", "%2F"],
    [".NET", '"', "%22"],
  ])("%s survives encoding in every hiring link", (term, rawChar, encoded) => {
    const [group] = buildHiringSearchGroups({ family: "software_engineering", frameworks: [], technologies: [term], hintTerms: [] })
    const keywords = raw(group!.linkedin, "keywords")
    expect(keywords).toContain(encoded)
    expect(keywords).not.toContain(rawChar)
    expect(decoded(group!.linkedin, "keywords")).toBe(`${HIRING_LINKEDIN} AND ("${term}")`)
    expect(decoded(group!.google, "q")).toBe(`site:linkedin.com/posts ${HIRING} ${SOFTWARE} ("${term}")`)
  })

  it('C#, C++ and CI/CD encode to %22C%23%22, %22C%2B%2B%22 and %22CI%2FCD%22', () => {
    const [group] = buildHiringSearchGroups({ family: "software_engineering", frameworks: [], technologies: ["C#", "C++", "CI/CD"], hintTerms: [] })
    for (const encoded of ["%22C%23%22", "%22C%2B%2B%22", "%22CI%2FCD%22"]) {
      expect(raw(group!.linkedin, "keywords")).toContain(encoded)
      expect(raw(group!.google, "q")).toContain(encoded)
    }
  })

  it("an Alerts query string shows terms unencoded", () => {
    const [group] = buildHiringSearchGroups({ family: "software_engineering", frameworks: [], technologies: ["C#", "CI/CD"], hintTerms: [] })
    expect(group!.alertsQuery).toBe(`site:linkedin.com/posts ${HIRING} ${SOFTWARE} ("C#" OR "CI/CD")`)
  })

  it("terms with URL structure characters never change the origin, path or parameter keys", () => {
    const hostile = ["a&b=c", "x#frag", "q?y=1", "100%", "line\nbreak", "<b>", "C#", "C++", "CI/CD", "x'y"]
    const groups = buildHiringSearchGroups({ family: "software_engineering", frameworks: hostile, technologies: [], hintTerms: ["remote"] })
    // SEC-P1-02: the line break is stripped; every other character is kept as entered.
    expect(groups.flatMap((group) => group.terms)).toEqual(hostile.map((term) => (term === "line\nbreak" ? "linebreak" : term)))
    for (const group of groups) {
      const li = new URL(group.linkedin)
      expect(`${li.origin}${li.pathname}`).toBe("https://www.linkedin.com/search/results/content/")
      expect([...li.searchParams.keys()]).toEqual(["keywords", "sortBy", "datePosted"])
      expect(li.hash).toBe("")
      expect(li.searchParams.get("keywords")).toBe(group.linkedinExpression)
      const g = new URL(group.google)
      expect(`${g.origin}${g.pathname}`).toBe("https://www.google.com/search")
      expect([...g.searchParams.keys()]).toEqual(["q", "tbs"])
      expect(g.hash).toBe("")
      expect(g.searchParams.get("q")).toBe(group.alertsQuery)
      expect(group.linkedin).not.toMatch(/[\n'<>]/)
      expect(group.google).not.toMatch(/[\n'<>]/)
    }
  })
})

describe('buildHiringSearchGroups: quote handling (SEC-E7-04, threat model P1-2)', () => {
  /** Every `"` is a phrase delimiter: an even count, and each quoted phrase is one whole term. */
  const balanced = (expression: string) => (expression.match(/"/g) ?? []).length % 2 === 0

  it('strips " from a term, so React" OR site:evil.example " cannot close its phrase', () => {
    const [group] = buildHiringSearchGroups({ family: "senior_frontend", frameworks: ['React" OR site:evil.example "'], technologies: [], hintTerms: [] })
    expect(group!.terms).toEqual(["React OR site:evil.example "])
    expect(group!.linkedinExpression).toBe(`${HIRING_LINKEDIN} AND ("React OR site:evil.example ")`)
    expect(group!.googleExpression).toBe(`${HIRING} ${FRONTEND} ("React OR site:evil.example ")`)
    for (const expression of [group!.linkedinExpression, group!.googleExpression, group!.alertsQuery]) expect(balanced(expression)).toBe(true)
  })

  it('drops a term that is only quotes or blank after stripping; quotes alone give the any-technology group', () => {
    const built = buildHiringSearchGroups({ family: "senior_frontend", frameworks: ['"', '""', "React"], technologies: [' " '], hintTerms: [] })
    expect(built.map((group) => group.terms)).toEqual([["React"]])
    expect(buildHiringSearchGroups({ family: "senior_frontend", frameworks: ['"'], technologies: [], hintTerms: [] })[0]!.terms).toEqual([])
  })

  it('a hint term with " (not reachable through the schema) is stripped too', () => {
    const [group] = buildHiringSearchGroups({ family: "senior_frontend", frameworks: ["React"], technologies: [], hintTerms: ['remote" OR "x' as never] })
    expect(group!.googleExpression.endsWith('("remote OR x")')).toBe(true)
    expect(balanced(group!.googleExpression)).toBe(true)
  })
})

describe("buildHiringSearchGroups: control characters and line separators (SEC-P1-02)", () => {
  const SEPARATORS = /[\p{Cc}\u2028\u2029]/u

  it("strips CR/LF, NUL, tab, DEL, C1 controls and U+2028/U+2029 from every term, label and expression", () => {
    const built = buildHiringSearchGroups({
      family: "senior_frontend",
      frameworks: ["line\r\nBcc: evil@x", "\u0000nul", "ta\tb", "de\u007fl", "c1\u0085x"],
      technologies: ["ls\u2028x", "ps\u2029y"],
      hintTerms: ["remote\n" as never],
    })
    expect(built.flatMap((group) => group.terms)).toEqual(["lineBcc: evil@x", "nul", "tab", "del", "c1x", "lsx", "psy"])
    for (const group of built) {
      for (const text of [group.label, group.linkedinExpression, group.googleExpression, group.alertsQuery]) {
        expect(text).not.toMatch(SEPARATORS)
      }
      expect(group.googleExpression.endsWith('("remote")')).toBe(true)
      expect(decodeURIComponent(group.linkedin)).not.toMatch(SEPARATORS)
      expect(decodeURIComponent(group.google)).not.toMatch(SEPARATORS)
    }
  })

  it("drops a term that is only control characters or separators after stripping", () => {
    const built = buildHiringSearchGroups({ family: "senior_frontend", frameworks: ["\r\n", "\u2028", "\t\u0000", "React"], technologies: [], hintTerms: [] })
    expect(built.map((group) => group.terms)).toEqual([["React"]])
  })

  it("leaves valid terms byte-identical", () => {
    const valid = ["C#", "C++", "CI/CD", "Zürich", "node.js", "a_b-c"]
    const built = buildHiringSearchGroups({ family: "senior_frontend", frameworks: valid, technologies: [], hintTerms: [] })
    expect(built.flatMap((group) => group.terms)).toEqual(valid)
  })
})

describe("no I/O (AC 3.9, 10.3; threat model P1-3)", () => {
  afterEach(() => vi.unstubAllGlobals())

  it("every builder export runs with fetch, XMLHttpRequest, WebSocket and EventSource throwing", () => {
    const thrower = vi.fn(() => {
      throw new Error("outbound request from a link builder")
    })
    for (const name of ["fetch", "XMLHttpRequest", "WebSocket", "EventSource"]) vi.stubGlobal(name, thrower)

    expect(hiringHintTerms(ALL_HINTS)).toHaveLength(3)
    expect(hiringFamilies(["senior_frontend"])).toEqual(["senior_frontend"])
    expect(resolveHiringFamily(["senior_frontend"], null)).toBe("senior_frontend")
    expect(buildHiringSearchGroups({ family: "senior_frontend", frameworks: Array.from({ length: 20 }, (_, i) => `F${i}`), technologies: Array.from({ length: 20 }, (_, i) => `T${i}`), hintTerms: ["remote"] })).toHaveLength(10)
    expect(buildStackSearchGroups(["React"], ["TypeScript"])).toHaveLength(1)
    expect(buildHiringBroadSearch(["React"], ["TypeScript"])?.terms).toEqual(["React", "TypeScript"])
    expect(thrower).not.toHaveBeenCalled()
  })

  it("the module exports only constants, schemas and pure functions", () => {
    expect(Object.keys(links).sort()).toEqual([
      "GOOGLE_ALERTS_URL",
      "GOOGLE_SEARCH_BASE",
      "HIRING_EXCLUDED_COUNTRIES_MAX",
      "HIRING_PHRASES",
      "HIRING_SEARCH_GROUP_SIZE",
      "HIRING_TARGET_COUNTRIES_MAX",
      "LINKEDIN_CONTENT_SEARCH_BASE",
      "LINKEDIN_HIRING_PHRASES",
      "LINKEDIN_ROLE_PHRASES",
      "ROLE_FAMILY_HIRING_PHRASES",
      "STACK_SEARCH_GROUP_SIZE",
      "buildHiringBroadSearch",
      "buildHiringSearchGroups",
      "buildStackSearchGroups",
      "hiringFamilies",
      "hiringHintTermSchema",
      "hiringHintTerms",
      "resolveHiringFamily",
    ])
  })
})

describe("GET /v1/stack-posts/hiring-search-inputs response (v1.19.0, D19)", () => {
  it("has the contract path", () => {
    expect(HIRING_SEARCH_INPUTS_PATH).toBe("/v1/stack-posts/hiring-search-inputs")
  })

  it.each([[[]], [["remote"]], [["remote", "relocation", "visa sponsorship"]]])("accepts hintTerms %j", (hintTerms) => {
    expect(hiringSearchInputsResponseSchema.parse({ hintTerms, excludedCountryTerms: [], targetCountries: [] })).toEqual({ hintTerms, excludedCountryTerms: [], targetCountries: [] })
  })

  it("accepts excluded country names and searched-country groups and keeps their order", () => {
    const body = { hintTerms: ["remote"], excludedCountryTerms: ["Oman", "Turkey", "India", "Pakistan"], targetCountries: [{ name: "Saudi Arabia", terms: ["riyadh", "jeddah"] }] }
    expect(hiringSearchInputsResponseSchema.parse(body)).toEqual(body)
  })

  it.each([
    [[{ name: "", terms: [] }]],
    [[{ name: "Saudi Arabia", terms: "riyadh" }]],
    [[{ name: "Saudi Arabia", terms: [], extra: true }]],
  ])("refuses searched-country group %j", (targetCountries) => {
    expect(hiringSearchInputsResponseSchema.safeParse({ hintTerms: [], excludedCountryTerms: [], targetCountries }).success).toBe(false)
  })

  it.each([
    [{}],
    [{ hintTerms: ["onsite"] }],
    [{ hintTerms: ["remote", "relocation", "visa sponsorship", "remote"] }],
    [{ hintTerms: [], extra: true }],
    [{ hintTerms: "remote" }],
    [{ hintTerms: [], excludedCountryTerms: "Oman", targetCountries: [] }],
    [{ hintTerms: [], excludedCountryTerms: [""], targetCountries: [] }],
    [{ hintTerms: [], excludedCountryTerms: [1], targetCountries: [] }],
  ])("refuses %j", (body) => {
    expect(hiringSearchInputsResponseSchema.safeParse(body).success).toBe(false)
  })
})

describe("D19: excluded countries are negated on Google, never on LinkedIn", () => {
  const excluded = ["Oman", "Turkey"]

  it("appends one negation group after the positive clauses on the Google q and the Alerts query", () => {
    const [group] = buildHiringSearchGroups({ family: "senior_frontend", frameworks: ["React"], technologies: ["TypeScript"], hintTerms: ["remote"], excludedCountryTerms: excluded })
    expect(group!.googleExpression).toBe(`${HIRING} ${FRONTEND} ("React" OR "TypeScript") ("remote")`)
    expect(group!.alertsQuery).toBe(`site:linkedin.com/posts ${group!.googleExpression} -("Oman" OR "Turkey")`)
    expect(decoded(group!.google, "q")).toBe(group!.alertsQuery)
    expect(decoded(group!.google, "q")).toContain(' -("Oman" OR "Turkey")')
  })

  it("leaves the LinkedIn expression and link free of the excluded countries", () => {
    const [group] = buildHiringSearchGroups({ family: "senior_frontend", frameworks: ["React"], technologies: ["TypeScript"], hintTerms: [], excludedCountryTerms: excluded })
    expect(group!.linkedinExpression).toBe(`${HIRING_LINKEDIN} AND ("React" OR "TypeScript")`)
    expect(group!.linkedin).not.toContain("Oman")
    expect(group!.linkedin).not.toContain("Turkey")
  })

  it("negates the countries in the broad search's Google and Alerts query, and not its LinkedIn link", () => {
    const group = buildHiringBroadSearch(["React"], ["TypeScript"], excluded)!
    expect(group.alertsQuery).toBe(`site:linkedin.com/posts ${HIRING} ("React" OR "TypeScript") -("Oman" OR "Turkey")`)
    expect(decoded(group.google, "q")).toBe(group.alertsQuery)
    expect(decoded(group.linkedin, "keywords")).toBe(`${HIRING_LINKEDIN} AND ("React" OR "TypeScript")`)
  })

  it("keeps every link byte-identical when no country is excluded", () => {
    const base = buildHiringSearchGroups({ family: "senior_frontend", frameworks: ["React"], technologies: ["TypeScript"], hintTerms: ["remote"] })
    for (const empty of [[], undefined]) {
      const withEmpty = buildHiringSearchGroups({ family: "senior_frontend", frameworks: ["React"], technologies: ["TypeScript"], hintTerms: ["remote"], excludedCountryTerms: empty })
      expect(withEmpty).toEqual(base)
    }
    expect(buildHiringBroadSearch(["React"], ["TypeScript"])!.alertsQuery).not.toContain(" -(")
  })

  it("strips quotes and blank entries from an excluded name, like every other term", () => {
    const [group] = buildHiringSearchGroups({ family: "senior_frontend", frameworks: ["React"], technologies: [], hintTerms: [], excludedCountryTerms: ['Om"an', "  "] })
    expect(group!.alertsQuery).toBe(`site:linkedin.com/posts ${HIRING} ${FRONTEND} ("React") -("Oman")`)
  })
})

describe("D20: searched countries", () => {
  const targets = [
    { name: "Saudi Arabia", terms: ["riyadh", "jeddah"] },
    { name: "United Arab Emirates", terms: ["uae", "dubai", "abu dhabi"] },
  ]

  it("adds one positive group with the countries, their cities and remote to Google and the Alerts query", () => {
    const [group] = buildHiringSearchGroups({ family: "senior_frontend", frameworks: ["React"], technologies: [], hintTerms: ["remote", "relocation"], targetCountries: targets })
    expect(group!.googleExpression).toBe(`${HIRING} ${FRONTEND} ("React") ("remote" OR "relocation") ("Saudi Arabia" OR "riyadh" OR "jeddah" OR "United Arab Emirates" OR "uae" OR "dubai" OR "abu dhabi" OR "remote")`)
    expect(decoded(group!.google, "q")).toBe(group!.alertsQuery)
  })

  it("keeps LinkedIn to the hiring phrases and technologies, without the searched countries or remote", () => {
    const [group] = buildHiringSearchGroups({ family: "senior_frontend", frameworks: ["React"], technologies: [], hintTerms: ["remote"], targetCountries: targets })
    expect(group!.linkedinExpression).toBe(`${HIRING_LINKEDIN} AND ("React")`)
    expect(group!.linkedinExpression).not.toContain("Saudi Arabia")
    expect(group!.linkedinExpression).not.toContain('"remote"')
    expect(group!.googleExpression).toContain("Saudi Arabia")
    expect(group!.googleExpression).toContain('"remote"')
    expect(decoded(group!.linkedin, "keywords")).toBe(group!.linkedinExpression)
  })

  it("leaves LinkedIn unchanged whatever the searched countries, while Google carries every one", () => {
    const many = [...targets, { name: "Qatar", terms: ["doha"] }, { name: "Kuwait", terms: ["kuwait city"] }]
    const [group] = buildHiringSearchGroups({ family: "senior_frontend", frameworks: ["React"], technologies: [], hintTerms: [], targetCountries: many })
    expect(group!.linkedinExpression).toBe(`${HIRING_LINKEDIN} AND ("React")`)
    expect(group!.googleExpression).toContain('"Kuwait"')
    expect(group!.googleExpression).toContain('"kuwait city"')
  })

  it("the reported React, Next.js, Vite, Typescript group carries no country clause on LinkedIn", () => {
    const [group] = buildHiringSearchGroups({
      family: "senior_frontend",
      frameworks: ["React", "Next.js", "Vite"],
      technologies: ["Typescript"],
      hintTerms: ["remote", "relocation", "visa sponsorship"],
      targetCountries: [{ name: "Saudi Arabia", terms: ["riyadh"] }, { name: "United Arab Emirates", terms: ["dubai"] }, { name: "Qatar", terms: ["doha"] }],
    })
    expect(group!.linkedinExpression).toBe(`${HIRING_LINKEDIN} AND ("React" OR "Next.js" OR "Vite" OR "Typescript")`)
    expect((group!.linkedinExpression.match(/ (?:AND|OR) /g) ?? []).length).toBe(5)
  })

  it("drops remote from the Google country group when remote work is not accepted", () => {
    const [group] = buildHiringSearchGroups({ family: "senior_frontend", frameworks: ["React"], technologies: [], hintTerms: ["relocation"], targetCountries: targets })
    expect(group!.googleExpression).toContain('("Saudi Arabia" OR "riyadh" OR "jeddah" OR "United Arab Emirates" OR "uae" OR "dubai" OR "abu dhabi")')
    expect(group!.linkedinExpression).toBe(`${HIRING_LINKEDIN} AND ("React")`)
  })

  it("keeps the role clause on LinkedIn when no technologies are saved", () => {
    const [group] = buildHiringSearchGroups({ family: "senior_frontend", frameworks: [], technologies: [], hintTerms: [], targetCountries: targets })
    expect(group!.linkedinExpression).toBe(`${HIRING_LINKEDIN} AND ("frontend engineer" OR "frontend developer")`)
  })

  it("leaves every link unchanged when the list is empty", () => {
    const base = buildHiringSearchGroups({ family: "senior_frontend", frameworks: ["React"], technologies: [], hintTerms: ["remote"] })
    expect(buildHiringSearchGroups({ family: "senior_frontend", frameworks: ["React"], technologies: [], hintTerms: ["remote"], targetCountries: [] })).toEqual(base)
  })

  it("ignores a target whose name and terms are blank", () => {
    const [group] = buildHiringSearchGroups({ family: "senior_frontend", frameworks: ["React"], technologies: [], hintTerms: [], targetCountries: [{ name: '  ', terms: ['"'] }] })
    expect(group!.googleExpression).toBe(`${HIRING} ${FRONTEND} ("React")`)
    expect(group!.linkedinExpression).toBe(`${HIRING_LINKEDIN} AND ("React")`)
  })
})

describe("buildHiringBroadSearch: hiring phrases and every technology, nothing else", () => {
  it("puts every term in one group with the hiring phrases, no role family and no hints", () => {
    const group = buildHiringBroadSearch(["React", "TypeScript"], ["NestJS"])!
    expect(group.terms).toEqual(["React", "TypeScript", "NestJS"])
    expect(group.label).toBe("React, TypeScript, NestJS")
    expect(group.alertsQuery).toBe(`site:linkedin.com/posts ${HIRING} ("React" OR "TypeScript" OR "NestJS")`)
    expect(decoded(group.linkedin, "keywords")).toBe(`${HIRING_LINKEDIN} AND ("React" OR "TypeScript" OR "NestJS")`)
    expect(decoded(group.google, "q")).toBe(`site:linkedin.com/posts ${HIRING} ("React" OR "TypeScript" OR "NestJS")`)
    expect(decoded(group.google, "q")).not.toContain("remote")
    expect(decoded(group.google, "q")).not.toContain("frontend engineer")
  })

  it("stays a single group past the role groups' chunk size, so one query covers every saved term", () => {
    const frameworks = ["React", "Next.js", "Vue", "Nuxt", "Svelte", "Angular"]
    const technologies = ["TypeScript", "GraphQL", "PostgreSQL"]
    const group = buildHiringBroadSearch(frameworks, technologies)!
    expect(group.terms).toHaveLength(9)
    expect(group.alertsQuery).toContain('"Angular" OR "TypeScript"')
    expect(buildHiringSearchGroups({ family: "senior_frontend", frameworks, technologies, hintTerms: [] })).toHaveLength(3)
  })

  it("gives null when nothing is saved, so the role groups' any-technology row is not repeated", () => {
    expect(buildHiringBroadSearch([], [])).toBeNull()
    expect(buildHiringBroadSearch(["", "  "], [])).toBeNull()
  })

  it("strips quotes, control characters and line separators, and drops blank entries", () => {
    const group = buildHiringBroadSearch(['Re"act', "Type\u0000Script", "\u2028NestJS"], [" "])!
    expect(group.terms).toEqual(["React", "TypeScript", "NestJS"])
    expect(group.alertsQuery).toBe(`site:linkedin.com/posts ${HIRING} ("React" OR "TypeScript" OR "NestJS")`)
  })
})
