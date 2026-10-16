import { describe, expect, it } from "vitest"

import { decideSignIn } from "./sign-in-decision.js"

const BOUND_SUB = "100000000000000000001"

describe("decideSignIn", () => {
  // dashboard.feature: "The Candidate signs in with the Google account bound at installation"
  it("accepts the bound Google account with a verified email", () => {
    expect(
      decideSignIn({ sub: BOUND_SUB, email: "ada.okafor@gmail.com", emailVerified: true }, BOUND_SUB)
    ).toEqual({ kind: "accepted", googleSub: BOUND_SUB })
  })

  // dashboard.feature: "A Google account other than the Candidate's is refused"
  it("refuses another account and returns its verified email for C-AUTH-3", () => {
    expect(
      decideSignIn(
        { sub: "999", email: "someone.else@gmail.com", emailVerified: true },
        BOUND_SUB
      )
    ).toEqual({ kind: "refused", displayEmail: "someone.else@gmail.com" })
  })

  it("matches on sub, not email: the bound email on another sub is refused", () => {
    expect(
      decideSignIn({ sub: "999", email: "ada.okafor@gmail.com", emailVerified: true }, BOUND_SUB)
        .kind
    ).toBe("refused")
  })

  it("refuses the bound sub when Google does not mark the email verified", () => {
    expect(
      decideSignIn({ sub: BOUND_SUB, email: "ada.okafor@gmail.com", emailVerified: false }, BOUND_SUB)
    ).toEqual({ kind: "refused", displayEmail: undefined })
  })

  it("does not echo an unverified email back to the sign-in page", () => {
    expect(
      decideSignIn({ sub: "999", email: "spoof@example.com", emailVerified: false }, BOUND_SUB)
    ).toEqual({ kind: "refused", displayEmail: undefined })
  })
})
