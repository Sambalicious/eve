import { describe, expect, it } from "vitest"

import type { AiProvider } from "@/entities/ai-provider"
import type { CareerProfile, ProfileVersion } from "@/entities/career-profile"
import { deriveSetupItems, type SetupData } from "./setup-items"

const provider = (approved: boolean): AiProvider => ({
  name: "Anthropic",
  terms: {
    checkedOn: "2026-10-16",
    trainingLine: "t",
    retentionLine: "r",
    whatsSentLine: "w",
    trainingTermsUrl: "https://example.com/t",
    retentionTermsUrl: "https://example.com/r",
  },
  approval: approved
    ? { approvedAt: "2026-10-16T09:00:00Z", termsCheckedOn: "2026-10-16", trainingLine: "t", retentionLine: "r" }
    : null,
})
const v: ProfileVersion = { version: 1, status: "draft", createdAt: "2026-10-16T09:00:00Z", approvedAt: null, sections: [], droppedFactCount: 0 }
const profile = (patch: Partial<CareerProfile> = {}): CareerProfile => ({
  inUse: null,
  draft: null,
  drafting: null,
  history: [],
  ...patch,
})
const noSalary = { grossSalaryPolicy: null, currentSalary: null, preferredNetPay: null }
const base: SetupData = { aiProvider: provider(false), careerProfile: profile(), answers: [], salary: noSalary }

const states = (data: SetupData) => deriveSetupItems(data).map((item) => item.state)

describe("setup checklist", () => {
  it("on first run asks to approve Anthropic, and the profile item waits for it", () => {
    expect(states(base)).toEqual(["start", "needs-anthropic", "start"])
  })

  it("moves the profile item to continue while a draft exists and done once approved", () => {
    const approved = { ...base, aiProvider: provider(true) }
    expect(states({ ...approved, careerProfile: profile({ draft: v }) })[1]).toBe("continue")
    expect(states({ ...approved, careerProfile: profile({ inUse: { ...v, status: "approved" } }) })[1]).toBe("done")
  })

  it("counts Approved Answers as done only with a gross-salary policy too", () => {
    const answer = { group: "custom", id: "a", question: "q", value: "v", updatedAt: "2026-10-16T09:00:00Z" } as const
    const policy = { kind: "gross", amount: 48000, currency: "USD", period: "year", display: "USD 48,000 per year" } as const
    expect(states({ ...base, answers: [answer] })[2]).toBe("continue")
    expect(states({ ...base, answers: [answer], salary: { ...noSalary, grossSalaryPolicy: policy } })[2]).toBe("done")
  })
})
