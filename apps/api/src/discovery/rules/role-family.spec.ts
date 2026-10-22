import { describe, expect, it } from "vitest"

import { foldForKeywords } from "./rule-result.js"
import { type RoleFamily, TIER, classifyRoleFamily, rankPostings } from "./ranking.js"

/**
 * The pre-slice-8 classifier, frozen verbatim from main 49d8a53
 * (apps/api/src/discovery/rules/ranking.ts), for RF-07: the slice 8 classifier
 * must agree with it on every one of the five named families.
 */
function legacyClassify(title: string, coreResponsibilities: readonly string[]): string {
  const MANAGEMENT_TITLE = /\b(engineering manager|manager,? engineering|head of engineering|director|vp|vice president|people manager)\b/
  const MANAGEMENT_DUTIES = /\b(hiring|performance reviews?|line management|people management|direct reports|career development of)\b/
  const HANDS_ON = /\b(code|coding|hands-on|hands on|build|implement|write|ship|react|typescript|frontend|front-end)\b/
  const LEAD = /\b(tech(nical)? lead|lead engineer|lead developer|team lead|engineering lead|lead (frontend|front-end|software))\b/
  const FRONTEND = /\b(frontend|front-end|front end|ui engineer|web engineer|react)\b/
  const FULLSTACK = /\b(full[- ]?stack)\b/
  const PRODUCT = /\b(product engineer(ing)?)\b/
  const folded = foldForKeywords(title)
  const duties = foldForKeywords(coreResponsibilities.join(". "))
  const managing = MANAGEMENT_TITLE.test(folded) || (MANAGEMENT_DUTIES.test(duties) && !HANDS_ON.test(duties))
  if (managing && !LEAD.test(folded)) return "people_management"
  if (LEAD.test(folded)) return MANAGEMENT_DUTIES.test(duties) && !HANDS_ON.test(duties) ? "people_management" : "technical_lead"
  if (FULLSTACK.test(folded)) return "fullstack"
  if (PRODUCT.test(folded)) return "product_engineering"
  if (FRONTEND.test(folded)) return "senior_frontend"
  return "other"
}

// RF-01 (8R.3, 8R.5, 8R.6): the PRD table, every row.
const PRD_TABLE: ReadonlyArray<readonly [string, RoleFamily]> = [
  ["Senior Backend Engineer", "backend"],
  ["Back-End Developer", "backend"],
  ["Server-Side Engineer (Node.js)", "backend"],
  ["Lead Backend Engineer", "backend"],
  ["Backend Tech Lead", "technical_lead"],
  ["Engineering Manager, Backend", "people_management"],
  ["Fullstack Engineer (Backend focus)", "fullstack"],
  ["Backend Engineer (React, Node)", "senior_frontend"],
  ["iOS Engineer", "mobile"],
  ["Senior Android Developer", "mobile"],
  ["Flutter Developer", "mobile"],
  ["Mobile Tech Lead", "technical_lead"],
  ["React Native Engineer", "senior_frontend"],
  ["Mobile Backend Engineer", "mobile"],
  ["Site Reliability Engineer", "devops_platform"],
  ["SRE", "devops_platform"],
  ["DevOps Engineer", "devops_platform"],
  ["Platform Engineer", "devops_platform"],
  ["Infrastructure Engineer", "devops_platform"],
  ["Cloud Engineer", "devops_platform"],
  ["Backend Infrastructure Engineer", "backend"],
  ["Frontend Platform Engineer", "senior_frontend"],
  ["Lead Engineer, Platform", "technical_lead"],
  ["Head of Infrastructure", "devops_platform"],
  ["Software Engineer", "other"],
  ["Data Engineer", "other"],
]

// RF-02 (8R.5): every listed word or phrase.
const PHRASES: ReadonlyArray<readonly [string, RoleFamily]> = [
  ["Senior iOS Developer", "mobile"],
  ["Android Engineer", "mobile"],
  ["Mobile Developer", "mobile"],
  ["Flutter Engineer", "mobile"],
  ["SwiftUI Developer", "mobile"],
  ["Senior React Native Developer", "senior_frontend"],
  ["Xamarin Developer", "mobile"],
  ["Kotlin Multiplatform Engineer", "mobile"],
  ["Backend Developer", "backend"],
  ["Back-end Engineer", "backend"],
  ["Back End Engineer", "backend"],
  ["Server-side Developer", "backend"],
  ["Server Side Engineer", "backend"],
  ["DevOps Specialist", "devops_platform"],
  ["Dev Ops Engineer", "devops_platform"],
  ["Site Reliability Specialist", "devops_platform"],
  ["SRE II", "devops_platform"],
  ["Reliability Engineer", "devops_platform"],
  ["Senior Platform Engineer", "devops_platform"],
  ["Platform Engineering Specialist", "devops_platform"],
  ["Infrastructure Specialist", "devops_platform"],
  ["Infra Engineer", "devops_platform"],
  ["Senior Cloud Engineer", "devops_platform"],
  ["Cloud Infrastructure Specialist", "devops_platform"],
]

// RF-03 (8R.4): folding.
const FOLDED: ReadonlyArray<readonly [string, RoleFamily]> = [
  ["SENIOR BACKEND ENGINEER", "backend"],
  ["Développeur Backend", "backend"],
  ["DÉVELOPPEUR MOBILE", "mobile"],
  ["Ingénieur DevOps", "devops_platform"],
  ["Back\u2010End Engineer", "backend"],
  ["Senior   Android   Engineer", "mobile"],
]

describe("slice 8 role families (role-family-classification.feature)", () => {
  it.each([...PRD_TABLE, ...PHRASES, ...FOLDED])("RF-01/02/03: %s is %s", (title, family) => {
    expect(classifyRoleFamily(title, [])).toBe(family)
  })

  it.each(["Kiosk Software Engineer", "Backendless Engineer", "Automobile Engineer", "Infrastructural Engineer", "Androidology Engineer"])(
    "RF-04: a family word inside a longer word does not select it (%s)",
    (title) => {
      expect(classifyRoleFamily(title, [])).toBe("other")
    }
  )

  it.each([
    ["Build backend services in Go. Own the server-side APIs."],
    ["Ship the iOS and Android apps"],
    ["Run the Kubernetes platform and the DevOps pipeline"],
  ])("RF-05: duties never decide a new family (%s)", (duties) => {
    expect(classifyRoleFamily("Software Engineer", [duties])).toBe("other")
  })

  it("RF-06: an untitled posting is other unless its duties make it people management", () => {
    expect(classifyRoleFamily("", ["Build backend services. Ship the iOS app."])).toBe("other")
    expect(classifyRoleFamily("", ["Run the DevOps platform"])).toBe("other")
    expect(classifyRoleFamily("", ["Hiring, performance reviews and line management of 12 engineers"])).toBe("people_management")
  })

  it("RF-07: every pre-slice-8 named family is unchanged; only other moves, and only to a new family", () => {
    const words = [
      "Senior", "Staff", "Lead", "Principal", "Frontend", "Front-End", "Backend", "Back End", "Fullstack", "Full Stack", "Product",
      "Engineer", "Developer", "Tech Lead", "Engineering Manager", "Head of Engineering", "Director", "React", "React Native", "iOS",
      "Android", "Mobile", "Flutter", "DevOps", "SRE", "Platform", "Infrastructure", "Cloud", "Server-Side", "Data", "UI Engineer",
      "Web Engineer", "Team Lead", "VP", "Kotlin Multiplatform", "Site Reliability", "Software",
    ]
    const dutyOptions = [[], ["Hiring and performance reviews"], ["Write production React code"], ["Line management of 8 engineers", "Ship features"]]
    let seed = 7
    const next = () => {
      seed = (seed * 1_103_515_245 + 12_345) % 2_147_483_648
      return seed
    }
    const corpus: Array<[string, string[]]> = [...PRD_TABLE, ...PHRASES, ...FOLDED].map(([title]) => [title, []])
    while (corpus.length < 500) {
      const length = 1 + (next() % 4)
      const title = Array.from({ length }, () => words[next() % words.length]).join(" ")
      corpus.push([title, dutyOptions[next() % dutyOptions.length] as string[]])
    }
    for (const [title, duties] of corpus) {
      const before = legacyClassify(title, duties)
      const after = classifyRoleFamily(title, duties)
      if (before !== "other") expect({ title, family: after }).toEqual({ title, family: before })
      else expect(["other", "backend", "mobile", "devops_platform"]).toContain(after)
    }
  })

  it("RF-09: the new families rank below fullstack and product engineering whatever their coverage", () => {
    const at = new Date("2026-10-01T08:00:00Z")
    const order = rankPostings([
      { id: "backend", family: "backend", coverage: 1, discoveredAt: at, fromEmployerBoard: true },
      { id: "mobile", family: "mobile", coverage: 1, discoveredAt: at, fromEmployerBoard: true },
      { id: "devops", family: "devops_platform", coverage: 1, discoveredAt: at, fromEmployerBoard: true },
      { id: "product", family: "product_engineering", coverage: 0.7, discoveredAt: at, fromEmployerBoard: true },
      { id: "fullstack", family: "fullstack", coverage: 0.7, discoveredAt: at, fromEmployerBoard: true },
    ])
    expect(order.slice(0, 2).sort()).toEqual(["fullstack", "product"])
  })

  it("RF-10: within the last tier the family name is not read", () => {
    const order = rankPostings([
      { id: "acme", family: "other", coverage: 0.9, discoveredAt: new Date("2026-10-02T08:00:00Z"), fromEmployerBoard: true },
      { id: "hooli", family: "backend", coverage: 0.8, discoveredAt: new Date("2026-10-01T08:00:00Z"), fromEmployerBoard: true },
      { id: "globex", family: "people_management", coverage: 0.8, discoveredAt: new Date("2026-10-03T08:00:00Z"), fromEmployerBoard: true },
      { id: "initech", family: "devops_platform", coverage: 0.8, discoveredAt: new Date("2026-10-02T08:00:00Z"), fromEmployerBoard: true },
      { id: "umbrella", family: "mobile", coverage: 0.7, discoveredAt: new Date("2026-10-01T08:00:00Z"), fromEmployerBoard: true },
    ])
    expect(order).toEqual(["acme", "hooli", "initech", "globex", "umbrella"])
  })
})

describe("slice 8d housekeeping (RF-35, 8d.20)", () => {
  it("the tier table is unchanged and the unused tier helper is gone", async () => {
    expect(TIER).toEqual({
      senior_frontend: 0, technical_lead: 0, fullstack: 1, product_engineering: 1,
      backend: 2, mobile: 2, devops_platform: 2, people_management: 2, other: 2,
    })
    expect(Object.keys(await import("./ranking.js")).sort()).toEqual(["TIER", "classifyRoleFamily", "rankPostings"])
  })
})
