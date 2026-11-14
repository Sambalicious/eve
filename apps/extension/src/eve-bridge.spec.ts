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
    const body: EveFillResponseBody = { application: null, values: [], documents: [], unanswered: [] }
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

const APPLICATION_ID = "6f1c2a4e-0000-4000-8000-000000000001"

describe("the Eve-tab bridge's document download (ADR 0016: the prepared PDF, after the review)", () => {
  it("maps a signed-out, refused, missing and unreachable download to its own failure", async () => {
    for (const [status, error] of [
      [401, "unauthorized"],
      [403, "forbidden"],
      [404, "not_available"],
    ] as const) {
      vi.resetModules()
      delete (globalThis as unknown as { __eveBridge?: EveBridgeApi }).__eveBridge
      vi.stubGlobal("fetch", vi.fn(async () => new Response(null, { status })))
      await load()
      expect(await bridge().download(APPLICATION_ID, "resume")).toEqual({ ok: false, status, error })
    }

    vi.resetModules()
    delete (globalThis as unknown as { __eveBridge?: EveBridgeApi }).__eveBridge
    vi.stubGlobal(
      "fetch",
      vi.fn(async () => {
        throw new TypeError("fetch failed")
      })
    )
    await load()
    expect(await bridge().download(APPLICATION_ID, "resume")).toEqual({ ok: false, status: 0, error: "network" })
  })

  it("downloads the resume PDF, keeps the server's file name and returns bytes that decode back", async () => {
    const bytes = new Uint8Array([0x25, 0x50, 0x44, 0x46, 0x2d, 0x01, 0x02, 0x03, 0xff])
    const fetchMock = vi.fn(
      async () =>
        new Response(bytes, {
          status: 200,
          headers: { "content-disposition": 'attachment; filename="Ada Okafor - Resume.pdf"', "content-type": "application/pdf" },
        })
    )
    vi.stubGlobal("fetch", fetchMock)
    await load()
    const result = await bridge().download(APPLICATION_ID, "resume")
    expect(result).toMatchObject({ ok: true, name: "Ada Okafor - Resume.pdf", type: "application/pdf" })
    if (!result.ok) throw new Error("download did not succeed")
    const decoded = Uint8Array.from(atob(result.base64), (character) => character.charCodeAt(0))
    expect([...decoded]).toEqual([...bytes])
    const [path, init] = fetchMock.mock.calls[0] as unknown as [string, RequestInit]
    expect(path).toBe(`/v1/applications/${APPLICATION_ID}/documents/resume.pdf`)
    expect(init.credentials).toBe("include")
  })

  it("refuses a download over 10 MB as too_large, without base64-encoding it", async () => {
    const bytes = new Uint8Array(10 * 1024 * 1024 + 1)
    vi.stubGlobal("fetch", vi.fn(async () => new Response(bytes, { status: 200 })))
    await load()
    expect(await bridge().download(APPLICATION_ID, "resume")).toEqual({ ok: false, status: 200, error: "too_large" })
  })

  it("round-trips a buffer over 100 KB through base64", async () => {
    const bytes = new Uint8Array(150 * 1024)
    for (let index = 0; index < bytes.length; index++) bytes[index] = index % 256
    vi.stubGlobal("fetch", vi.fn(async () => new Response(bytes, { status: 200 })))
    await load()
    const result = await bridge().download(APPLICATION_ID, "resume")
    if (!result.ok) throw new Error("download did not succeed")
    const decoded = Uint8Array.from(atob(result.base64), (character) => character.charCodeAt(0))
    expect(decoded).toEqual(bytes)
  })

  it("uses the cover-letter route and a fallback name when the server sends no disposition", async () => {
    const fetchMock = vi.fn(async (_input?: RequestInfo | URL) => new Response(new Uint8Array([1, 2, 3]), { status: 200 }))
    vi.stubGlobal("fetch", fetchMock)
    await load()
    const result = await bridge().download(APPLICATION_ID, "cover_letter")
    expect(result).toMatchObject({ ok: true, name: "cover_letter.pdf", type: "application/pdf" })
    if (!result.ok) throw new Error("download did not succeed")
    expect([...Uint8Array.from(atob(result.base64), (character) => character.charCodeAt(0))]).toEqual([1, 2, 3])
    expect(fetchMock.mock.calls[0]?.[0]).toBe(`/v1/applications/${APPLICATION_ID}/documents/cover-letter.pdf`)
  })
})
