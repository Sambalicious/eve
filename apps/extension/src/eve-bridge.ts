/**
 * Injected into the Candidate's own Eve tab (ADR 0016). It is the extension's
 * only caller of the Eve API, and it uses the page's own session instead of an
 * extension credential: `GET /v1/session` for the CSRF token, then
 * `POST /v1/extension/fill` with the session cookie.
 *
 * The session path is the one the web app uses (`SESSION_PATH` in
 * `packages/contracts/src/auth.ts`). The ADR writes it as `/v1/auth/session`;
 * the route the API serves is `/v1/session`.
 *
 * A classic script with no imports, injected with
 * `chrome.scripting.executeScript({ files })`. It installs
 * `globalThis.__eveBridge`, which the background worker calls in the same
 * isolated world with the form it read on the employer tab.
 */
void (() => {
  const EVE_SESSION_PATH = "/v1/session"
  const EVE_FILL_PATH = "/v1/extension/fill"

  function failed(status: number, error: EveBridgeError): EveBridgeResult {
    return { ok: false, status, error }
  }

  async function fill(body: EveFillBody): Promise<EveBridgeResult> {
    let session: Response
    try {
      session = await fetch(EVE_SESSION_PATH, { credentials: "include", headers: { accept: "application/json" } })
    } catch {
      return failed(0, "network")
    }
    if (session.status === 401) return failed(401, "unauthorized")
    if (!session.ok) return failed(session.status, "session")

    let csrfToken = ""
    try {
      const payload = (await session.json()) as { csrfToken?: unknown }
      if (typeof payload.csrfToken === "string") csrfToken = payload.csrfToken
    } catch {
      return failed(session.status, "session")
    }
    if (csrfToken === "") return failed(session.status, "csrf")

    let response: Response
    try {
      response = await fetch(EVE_FILL_PATH, {
        method: "POST",
        credentials: "include",
        headers: { "content-type": "application/json", "x-csrf-token": csrfToken, accept: "application/json" },
        body: JSON.stringify(body),
      })
    } catch {
      return failed(0, "network")
    }
    if (response.status === 401) return failed(401, "unauthorized")
    if (!response.ok) return failed(response.status, "fill")
    try {
      return { ok: true, status: response.status, body: (await response.json()) as EveFillResponseBody }
    } catch {
      return failed(response.status, "fill")
    }
  }

  const host = globalThis as unknown as { __eveBridge?: EveBridgeApi }
  host.__eveBridge = { fill }
})()
