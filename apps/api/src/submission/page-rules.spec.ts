import { describe, expect, it } from "vitest"

import { captchaVisible, detectPageBlock, parseConfirmation } from "./page-rules.js"
import { nextWatDay, watDay } from "./wat-day.js"

describe("block detection before the click (blocked-and-manual.feature)", () => {
  it.each([
    ["Sign in to continue. Email Password", "login"],
    ["Create an account to continue", "login"],
    ["We sent a verification code to your email. Enter the code we sent.", "email_verification"],
    ["Please complete the CAPTCHA challenge: I'm not a robot", "captcha"],
    ['Required skills assessment "Frontend skills test"', "assessment"],
  ])("%s -> %s", (text, reason) => {
    expect(detectPageBlock(text)?.reason).toBe(reason)
  })

  it("an invisible reCAPTCHA badge is not a challenge", () => {
    expect(detectPageBlock("Apply for Senior Frontend Engineer. This site is protected by reCAPTCHA.")).toBeNull()
  })

  it("the assessment detail quotes its title", () => {
    expect(detectPageBlock('Required skills assessment "Frontend skills test"')?.detail).toBe('The form includes an assessment: "Frontend skills test". Only you can take it.')
  })
})

describe("confirmation evidence (AC 6.13, 6.14)", () => {
  it("a confirmation page", () => {
    expect(parseConfirmation("Thank you for applying to Acme Payments")).toEqual({ kind: "confirmation_page", text: "Thank you for applying to Acme Payments" })
  })

  it("an application ID", () => {
    expect(parseConfirmation("Your application ID: GH-889201")).toEqual({ kind: "application_id", text: "GH-889201" })
  })

  it("no evidence is null, and a CAPTCHA after the click is noticed", () => {
    expect(parseConfirmation("Please complete the CAPTCHA challenge")).toBeNull()
    expect(captchaVisible("Please complete the CAPTCHA challenge")).toBe(true)
  })
})

describe("WAT day boundary (daily-cap-and-duplicates.feature)", () => {
  it.each([
    ["2026-10-20T22:59:59Z", "2026-10-20"],
    ["2026-10-20T23:00:00Z", "2026-10-21"],
    ["2026-10-20T23:30:00Z", "2026-10-21"],
    ["2026-10-20T23:30:00+01:00", "2026-10-20"],
  ])("%s is WAT day %s", (at, day) => {
    expect(watDay(new Date(at))).toBe(day)
  })

  it("next day crosses months", () => {
    expect(nextWatDay("2026-10-31")).toBe("2026-11-01")
  })
})
