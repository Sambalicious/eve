import { describe, expect, it } from "vitest"

import { InvalidConfigError, parseConfig } from "./env.js"

const validEnv = {
  DATABASE_URL: "postgres://app:pw@localhost:5432/job_assistant",
  PUBLIC_ORIGIN: "https://jobs.example.com/",
  GOOGLE_CLIENT_ID: "client-id",
  GOOGLE_CLIENT_SECRET: "client-secret-value",
  CANDIDATE_GOOGLE_SUB: "100000000000000000001",
}

describe("parseConfig", () => {
  it("parses a complete environment and normalises the public origin", () => {
    const config = parseConfig(validEnv)
    expect(config.publicOrigin).toBe("https://jobs.example.com")
    expect(config.port).toBe(3000)
    expect(config.candidateGoogleSub).toBe("100000000000000000001")
  })

  it("names every missing key", () => {
    expect(() => parseConfig({})).toThrow(InvalidConfigError)
    try {
      parseConfig({})
    } catch (error) {
      expect((error as InvalidConfigError).invalidKeys).toEqual(
        expect.arrayContaining([
          "DATABASE_URL",
          "PUBLIC_ORIGIN",
          "GOOGLE_CLIENT_ID",
          "GOOGLE_CLIENT_SECRET",
          "CANDIDATE_GOOGLE_SUB",
        ])
      )
    }
  })

  it("never includes a secret value in the error message", () => {
    const env = { ...validEnv, DATABASE_URL: "mysql://u:hunter2@db/x" }
    expect(() => parseConfig(env)).toThrow(/DATABASE_URL/)
    expect(() => parseConfig(env)).not.toThrow(/hunter2/)
  })

  it("rejects a non-http public origin", () => {
    expect(() => parseConfig({ ...validEnv, PUBLIC_ORIGIN: "ftp://x" })).toThrow(/PUBLIC_ORIGIN/)
  })
})
