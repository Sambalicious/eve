import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"

/** The bridge installs itself on `globalThis`; importing it is the whole setup. */
function bridge(): EveBridgeApi {
  const api = (globalThis as unknown as { __eveBridge?: EveBridgeApi }).__eveBridge
  if (api === undefined) throw new Error("eve-bridge.js did not install __eveBridge")
  return api
}

const BODY: EveFillBody = { url: "https://boards.greenhouse.io/acme/jobs/1", fields: [] }
const json = (body: unknown, status = 200) => new Response(JSON.stringify(body), { status, headers: { "content-type": "application/json" } })

beforeEach(() => {
  vi.resetModules()
  delete (globalThis as unknown as { __eveBridge?: EveBridgeApi }).__eveBridge
})

afterEach(() => {
  vi.unstubAllGlobals()
})

async function load(): Promise<void> {
  // @ts-expect-error -- eve-bridge.ts is a classic injected script and has no exports.
  await import("./eve-bridge.js")
}

describe("the Eve-tab bridge (ADR 0016: the Candidate's own session, no extension credential)", () => {
  it("maps a signed-out session to unauthorized", async () => {
    vi.stubGlobal("fetch", vi.fn(async () => new Response(null, { status: 401 })))
    await load()
    expect(await bridge().fill(BODY)).toEqual({ ok: false, status: 401, error: "unauthorized" })
  })

  it("maps a refused fill request (403) to the fill failure with its status", async () => {
    const fetchMock = vi.fn()
    fetchMock.mockResolvedValueOnce(json({ csrfToken: "csrf-token" }))
    fetchMock.mockResolvedValueOnce(new Response(null, { status: 403 }))
    vi.stubGlobal("fetch", fetchMock)
    await load()
    expect(await bridge().fill(BODY)).toEqual({ ok: false, status: 403, error: "fill" })
  })

  it("maps a network failure to network", async () => {
    vi.stubGlobal(
      "fetch",
      vi.fn(async () => {
        throw new TypeError("fetch failed")
      })
    )
    await load()
    expect(await bridge().fill(BODY)).toEqual({ ok: false, status: 0, error: "network" })
  })

  it("maps a session the API could not serve to session, and a missing token to csrf", async () => {
    const broken = vi.fn(async () => new Response(null, { status: 500 }))
    vi.stubGlobal("fetch", broken)
    await load()
    expect(await bridge().fill(BODY)).toEqual({ ok: false, status: 500, error: "session" })

    vi.resetModules()
    const noToken = vi.fn(async () => json({}))
    vi.stubGlobal("fetch", noToken)
    await load()
    expect(await bridge().fill(BODY)).toEqual({ ok: false, status: 200, error: "csrf" })
  })

  it("sends the CSRF token and returns the response body on success", async () => {
    const body: EveFillResponseBody = { application: null, values: [], unanswered: [] }
    const fetchMock = vi.fn()
    fetchMock.mockResolvedValueOnce(json({ csrfToken: "csrf-token" }))
    fetchMock.mockResolvedValueOnce(json(body))
    vi.stubGlobal("fetch", fetchMock)
    await load()
    expect(await bridge().fill(BODY)).toEqual({ ok: true, status: 200, body })
    const [path, init] = fetchMock.mock.calls[1] as [string, RequestInit]
    expect(path).toBe("/v1/extension/fill")
    expect(init.headers).toMatchObject({ "x-csrf-token": "csrf-token" })
    expect(init.credentials).toBe("include")
  })
})
