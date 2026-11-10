import { describe, expect, it } from "vitest"

import type { OutreachKind } from "@eve/contracts"

import type { OutreachMessageRow } from "./outreach.repository.js"
import { type Part, finishPipeline, firstFailedQuote, outreachItem, outreachRuleIn, splitParts } from "./outreach.service.js"

/**
 * EPIC-0014 outreach: the Run's pure rules. The service's two gateway calls,
 * the repository's writers and the routes are covered by the integration suite;
 * these are the decisions that must hold with no database and no model:
 *
 * - the item mapper: which cause and which sentence a row may show (I2, I3, D13);
 * - the blocked quote: the lowest failed reply position, never a removed sentence;
 * - the structure rules and the budget (D5 step 8, D6);
 * - the Reader-name sentence is never in a prompt, so the quote keeps its token.
 */
const NOW = new Date("2026-11-10T09:00:00.000Z")

function row(overrides: Partial<OutreachMessageRow> = {}): OutreachMessageRow {
  return {
    kind: "referral_request",
    reader_name: null,
    body: null,
    profile_version: null,
    written_at: null,
    last_failure: null,
    first_failed_sentence: null,
    run_status: "idle",
    run_started_at: null,
    ...overrides,
  }
}

function part(overrides: Partial<Part> = {}): Part {
  const text = overrides.text ?? "A sentence."
  return { position: 0, original: text, kind: "statement", factIds: ["F1"], text, checkText: text, removed: null, needsJudge: false, ...overrides }
}

describe("outreachItem: what a row may show (contract 5.2, I1 to I3)", () => {
  it("synthesises a Not written item for a Kind with no row", () => {
    expect(outreachItem(undefined, "application_note", NOW)).toEqual({
      kind: "application_note",
      status: "idle",
      readerName: null,
      text: null,
      profileVersion: null,
      writtenAt: null,
      lastFailure: null,
      firstFailedSentence: null,
    })
  })

  it("composes the greeting and the body, and reports the version and date together", () => {
    const writtenAt = new Date("2026-11-01T09:14:03.000Z")
    const item = outreachItem(row({ body: "I built the dashboard.", profile_version: 1, written_at: writtenAt }), "referral_request", NOW)
    expect(item.text).toBe("Hello,\n\nI built the dashboard.")
    expect(item.profileVersion).toBe(1)
    expect(item.writtenAt).toBe(writtenAt.toISOString())
  })

  it("uses the saved Reader name in the greeting", () => {
    const item = outreachItem(row({ reader_name: "Amara Okafor", body: "I built the dashboard.", profile_version: 1, written_at: NOW }), "referral_request", NOW)
    expect(item.text).toBe("Hi Amara Okafor,\n\nI built the dashboard.")
  })

  it("shows the sentence only with the blocked cause, and no text with it", () => {
    const item = outreachItem(row({ last_failure: "blocked", first_failed_sentence: "I led the Zorvex migration." }), "introduction", NOW)
    expect(item).toMatchObject({ lastFailure: "blocked", firstFailedSentence: "I led the Zorvex migration.", text: null })
  })

  it("nulls the sentence for every other cause, even when a fixture forces one (invariant I3)", () => {
    for (const cause of ["provider_error", "timed_out", "invalid_output", "over_budget", "interrupted", "unexpected", "gremlins"] as const) {
      const item = outreachItem(row({ last_failure: cause, first_failed_sentence: "I led the Zorvex migration." }), "referral_request", NOW)
      expect(item.firstFailedSentence).toBeNull()
    }
  })

  it("reports a live run as running with no cause and no sentence, and keeps the earlier text (I2)", () => {
    const item = outreachItem(
      row({
        body: "I built the dashboard.",
        profile_version: 1,
        written_at: NOW,
        last_failure: "blocked",
        first_failed_sentence: "I led the Zorvex migration.",
        run_status: "running",
        run_started_at: new Date(NOW.getTime() - 60_000),
      }),
      "referral_request",
      NOW
    )
    expect(item).toMatchObject({ status: "running", lastFailure: null, firstFailedSentence: null, text: "Hello,\n\nI built the dashboard." })
  })

  it("reports a run of ten minutes or more as idle with interrupted (D10, accepted C-OM-28)", () => {
    const item = outreachItem(row({ run_status: "running", run_started_at: new Date(NOW.getTime() - 11 * 60_000) }), "referral_request", NOW)
    expect(item).toMatchObject({ status: "idle", lastFailure: "interrupted", firstFailedSentence: null })
  })
})

describe("firstFailedQuote: which sentence a blocked Run stores (D13)", () => {
  it("takes the lowest reply position, not the first stage to fail", () => {
    const parts = [
      part({ position: 0, text: "I built the dashboard.", checkText: "I built the dashboard." }),
      part({ position: 1, original: "I led the Zorvex migration.", text: "I led the Zorvex migration.", removed: "judge" }),
      part({ position: 2, original: "Would you refer me?", text: "Would you refer me?", kind: "ask" }),
      part({ position: 3, original: "I built it in Angular.", text: "I built it in Angular.", removed: "claim" }),
    ]
    expect(firstFailedQuote(parts)).toBe("I led the Zorvex migration.")
  })

  it("never quotes a sentence removed for a duplicate, the structure or the budget", () => {
    const parts = [
      part({ position: 0, original: "I built the dashboard.", removed: "duplicate" }),
      part({ position: 1, original: "Would you refer me?", kind: "ask", removed: "structure" }),
      part({ position: 2, original: "I mentored 12 developers.", removed: "budget" }),
    ]
    expect(firstFailedQuote(parts)).toBeNull()
  })

  it("quotes a failed Ask when it comes first", () => {
    const parts = [
      part({ position: 0, original: "Could you refer me to Zorvex?", kind: "ask", removed: "judge" }),
      part({ position: 1, original: "I built the dashboard.", removed: "claim" }),
    ]
    expect(firstFailedQuote(parts)).toBe("Could you refer me to Zorvex?")
  })

  it("keeps the sentence verbatim, including an unfilled token, and bounds it at 400 code points", () => {
    const token = part({ position: 0, original: "Could you refer me to {role_phrase} at {company_phrase}?", removed: "judge" })
    expect(firstFailedQuote([token])).toBe("Could you refer me to {role_phrase} at {company_phrase}?")

    const long = part({ position: 0, original: `${"word ".repeat(100)}end.`, removed: "claim" })
    const quote = firstFailedQuote([long])!
    expect(Array.from(quote).length).toBeLessThanOrEqual(400)
    expect(quote.endsWith(" \u2026")).toBe(true)
  })

  it("withholds a sentence with no whole word to cut at", () => {
    expect(firstFailedQuote([part({ position: 0, original: "a".repeat(401), removed: "claim" })])).toBeNull()
  })
})

describe("splitParts: splitting before normalising (D5 step 2)", () => {
  it("splits an element holding two sentences and keeps each raw text", () => {
    const parts = splitParts([{ kind: "statement", text: "I built it. I cut the release cycle.", factIds: ["F1"] }], (alias) => alias, { company: "Northwind Labs", roleTitle: "Senior Frontend Engineer" })
    expect(parts.map((entry) => entry.original)).toEqual(["I built it.", "I cut the release cycle."])
    expect(parts.map((entry) => entry.position)).toEqual([0, 1])
  })

  it("drops an exact duplicate without marking it failed", () => {
    const parts = splitParts(
      [
        { kind: "statement", text: "I built it.", factIds: ["F1"] },
        { kind: "statement", text: "i built it", factIds: ["F1"] },
      ],
      (alias) => alias,
      { company: null, roleTitle: null }
    )
    expect(parts[1]!.removed).toBe("duplicate")
    expect(firstFailedQuote(parts)).toBeNull()
  })

  it("checks the placeholder form while the output keeps the token for the fill", () => {
    const [entry] = splitParts([{ kind: "ask", text: "Could you refer me to {role_phrase}?", factIds: [] }], (alias) => alias, {
      company: "Northwind Labs",
      roleTitle: "Senior Frontend Engineer",
    })
    expect(entry!.checkText).toBe("Could you refer me to the role?")
    expect(entry!.text).toBe("Could you refer me to {role_phrase}?")
  })
})

describe("finishPipeline: structure and the budget (D5 step 8, D6)", () => {
  const target = { company: "Northwind Labs", roleTitle: "Senior Frontend Engineer" }
  const statement = (position: number, text: string) => part({ position, text, original: text })

  it("keeps one Ask and needs one Statement for a Referral request", () => {
    const parts = [statement(0, "I built the dashboard."), part({ position: 1, text: "Could you refer me?", kind: "ask" }), part({ position: 2, text: "Could we talk?", kind: "ask" })]
    const result = finishPipeline(parts, "referral_request", target, 3)
    expect(result.outcome).toBe("ready")
    if (result.outcome !== "ready") return
    expect(result.ready.body).toBe("I built the dashboard. Could you refer me?")
    expect(result.ready.profileVersion).toBe(3)
    expect(parts[2]!.removed).toBe("structure")
    expect(firstFailedQuote(parts)).toBeNull()
  })

  it("ends blocked when the reply held no Ask", () => {
    const result = finishPipeline([statement(0, "I built the dashboard.")], "introduction", target, 1)
    expect(result.outcome).toBe("blocked")
  })

  it("removes an Ask from an Application note without calling it a failure", () => {
    const parts = [statement(0, "I built the dashboard."), part({ position: 1, text: "Could we talk?", kind: "ask" })]
    const result = finishPipeline(parts, "application_note", target, 1)
    expect(result.outcome).toBe("ready")
    if (result.outcome !== "ready") return
    expect(result.ready.body).toBe("I built the dashboard.")
    expect(parts[1]!.removed).toBe("structure")
  })

  it("fills the placeholder tokens in the stored body", () => {
    const parts = [statement(0, "I built the dashboard."), part({ position: 1, text: "Could you refer me to {role_phrase}?", kind: "ask" })]
    const result = finishPipeline(parts, "referral_request", target, 1)
    expect(result.outcome).toBe("ready")
    if (result.outcome !== "ready") return
    expect(result.ready.body).toBe("I built the dashboard. Could you refer me to the Senior Frontend Engineer role?")
    expect(result.ready.sentences.at(-1)?.text).toBe("Could you refer me to the Senior Frontend Engineer role?")
  })

  it("drops the last Statement for the budget, never the first Statement and never the Ask", () => {
    const first = statement(0, "a".repeat(200))
    const last = statement(1, "b".repeat(300))
    const ask = part({ position: 2, text: "c".repeat(100), kind: "ask" })
    const result = finishPipeline([first, last, ask], "referral_request", target, 1)
    expect(result.outcome).toBe("ready")
    if (result.outcome !== "ready") return
    expect(last.removed).toBe("budget")
    expect(Array.from(result.ready.body).length).toBe(301)
    expect(result.parts.map((entry) => entry.kind)).toEqual(["statement", "ask"])
  })

  it("ends over_budget when the first Statement and the Ask alone are too long", () => {
    const result = finishPipeline([statement(0, "a".repeat(500)), part({ position: 1, text: "c".repeat(200), kind: "ask" })], "referral_request", target, 1)
    expect(result.outcome).toBe("over_budget")
  })
})

describe("outreachRuleIn: the outreach-only rules that drop a sentence (D5)", () => {
  it.each([
    ["a link", "Read my work at https://example.dev."],
    ["a bare domain", "I write at mysite.dev every week."],
    ["a salary", "My salary expectation is flexible."],
    ["availability", "I am immediately available."],
    ["relocation", "I would relocate for this role."],
    ["prior contact", "As discussed, I am interested."],
    ["praise of the reader", "I admire the work your team ships."],
    ["an application claim", "I have applied through your site."],
    ["a sign-off", "Kind regards"],
    ["an emoji", "Great team \u{1F600}"],
    ["an all-capital run", "We ship GREAT WORK weekly."],
    ["an unsourced bracket", "I built [something] new."],
  ])("drops %s", (_case, text) => {
    expect(outreachRuleIn(text)).not.toBeNull()
  })

  it.each([
    ["a plain statement", "I mentored 6 junior developers."],
    ["a code extension", "I build with Next.js every day."],
    ["a filled token", "Could you refer me to the Senior Frontend Engineer role?"],
  ])("passes %s", (_case, text) => {
    expect(outreachRuleIn(text)).toBeNull()
  })
})

describe("the kinds keep their own shape", () => {
  it.each(["referral_request", "introduction", "application_note"] as OutreachKind[])("returns exactly one item per Kind for %s", (kind) => {
    expect(outreachItem(row(), kind, NOW).kind).toBe(kind)
  })
})
