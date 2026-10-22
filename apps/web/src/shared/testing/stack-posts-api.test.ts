import { ALERT_FEED_VERIFICATION_PATH, ALERT_FEEDS_PATH, CSRF_HEADER } from "@eve/contracts"
import { afterEach, describe, expect, it } from "vitest"

import { server } from "./server"
import { createStackPostsApi, FEED_A } from "./stack-posts-api"
import { TEST_CSRF_TOKEN } from "./contract-handlers"

/**
 * The web fake answers the v1.14.1 field rules the same way the API does
 * (api-contract v1.14.1, Validation): every bad field in one 400, and per
 * field missing, then invalid_characters, then too_long, in code points.
 */
async function send(method: "PUT" | "POST", path: string, body: unknown) {
  const response = await fetch(new URL(path, window.location.origin), {
    method,
    headers: { "content-type": "application/json", [CSRF_HEADER]: TEST_CSRF_TOKEN },
    body: JSON.stringify(body),
  })
  const json = (await response.json()) as { error?: { fieldErrors?: { field: string; problem: string }[] } }
  return { status: response.status, problems: (json.error?.fieldErrors ?? []).map(({ field, problem }) => `${field}:${problem}`).sort() }
}

function useFake() {
  const api = createStackPostsApi()
  server.use(...api.handlers)
  return api
}

afterEach(() => server.resetHandlers())

describe("Stack posts web fake, verification (v1.14.1)", () => {
  it.each([
    ["2099-01-01", "   ", ["verificationBasis:missing", "verifiedOn:future_date"]],
    ["2099-01-01", "basis\u0000x", ["verificationBasis:invalid_characters", "verifiedOn:future_date"]],
    ["2026-02-30", "a".repeat(501), ["verificationBasis:too_long", "verifiedOn:invalid"]],
    ["2026-10-20", `${"a".repeat(501)}\u0000x`, ["verificationBasis:invalid_characters"]],
    ["2026-10-20", "Reviewed\u007f terms", ["verificationBasis:invalid_characters"]],
    ["2026-10-20", "😀".repeat(501), ["verificationBasis:too_long"]],
    ["2026-10-20", `${"a".repeat(499)}🇳🇬`, ["verificationBasis:too_long"]],
  ])("date %s, basis %j gives %j", async (verifiedOn, verificationBasis, problems) => {
    useFake()
    expect(await send("PUT", ALERT_FEED_VERIFICATION_PATH, { verifiedOn, verificationBasis })).toEqual({ status: 400, problems })
  })

  it.each(["😀".repeat(500), "Reviewed\tGoogle\r\nAlerts terms.\n"])("basis %j is stored", async (verificationBasis) => {
    const api = useFake()
    expect((await send("PUT", ALERT_FEED_VERIFICATION_PATH, { verifiedOn: "2026-10-20", verificationBasis })).status).toBe(200)
    expect(api.state.verification?.verificationBasis).toBe(verificationBasis.trim())
  })
})

describe("Stack posts web fake, registration (v1.14.1)", () => {
  it.each([
    ["https://www.google.com/search?q=react", "lab\u0000el", ["label:invalid_characters", "url:invalid_format"]],
    [FEED_A, "React\tposts", ["label:invalid_characters"]],
    [FEED_A, `${"a".repeat(30)}\n${"a".repeat(31)}`, ["label:invalid_characters"]],
    [FEED_A, "😀".repeat(61), ["label:too_long"]],
    [FEED_A, `${"a".repeat(59)}🇳🇬`, ["label:too_long"]],
  ])("url %s, label %j gives %j", async (url, label, problems) => {
    const api = useFake()
    expect(await send("POST", ALERT_FEEDS_PATH, { url, label })).toEqual({ status: 400, problems })
    expect(api.state.feeds).toEqual([])
  })

  it.each(["😀".repeat(60), "React\u0085posts", "Réact 🚀 posts"])("label %j is accepted", async (label) => {
    const api = useFake()
    api.state.verification = { verifiedOn: "2026-10-20", verificationBasis: "Reviewed.", updatedAt: "2026-10-21T12:00:00.000Z" }
    expect((await send("POST", ALERT_FEEDS_PATH, { url: FEED_A, label })).status).toBe(201)
    expect(api.state.feeds[0]?.label).toBe(label)
  })
})
