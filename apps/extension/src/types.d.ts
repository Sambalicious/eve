/**
 * The types that cross the extension's three contexts: the popup, the
 * background service worker, the Eve tab's injected bridge and the employer
 * tab's injected reader/filler.
 *
 * This file has no imports or exports on purpose: every other source file is a
 * classic script, because Chrome injects `files` as classic scripts.
 */

type EveFieldKind = "text" | "textarea" | "select" | "radio" | "checkbox" | "file"

/** One control as the employer page's reader saw it (the API's `extensionFillFieldSchema`). */
interface EvePageField {
  ref: string
  label: string
  kind: EveFieldKind
  required: boolean
  options?: string[]
}

/** One value Eve planned, and the kind of control it belongs to. */
interface EvePageValue {
  ref: string
  value: string
  kind: EveFieldKind
}

/** A required control Eve could not answer. */
interface EvePageUnanswered {
  ref: string
  label: string
}

interface EvePageFillPayload {
  values: EvePageValue[]
  unanswered: EvePageUnanswered[]
}

/** What the filler did: values it set and verified, required fields left empty, and refs whose read-back differed. */
interface EvePageFillResult {
  filled: number
  unanswered: number
  mismatched: string[]
}

interface EvePageApi {
  read(): EvePageField[]
  fill(payload: EvePageFillPayload): EvePageFillResult
}

/** `POST /v1/extension/fill` body and response, as the bridge exchanges them. */
interface EveFillBody {
  url: string
  fields: EvePageField[]
}

interface EveFillApplication {
  id: string
  company: string | null
  roleTitle: string | null
}

interface EveFillResponseBody {
  application: EveFillApplication | null
  values: EvePageValue[]
  unanswered: EvePageUnanswered[]
}

type EveBridgeError = "unauthorized" | "session" | "csrf" | "fill" | "network"

type EveBridgeResult =
  | { ok: true; status: number; body: EveFillResponseBody }
  | { ok: false; status: number; error: EveBridgeError }

interface EveBridgeApi {
  fill(body: EveFillBody): Promise<EveBridgeResult>
}

/** The popup's one request to the background worker. */
type EveFillRequest = { type: "FILL_REQUEST" }

/** The background worker's answer to the popup. */
type EveFillSummary =
  | { ok: true; application: EveFillApplication | null; fields: number; filled: number; unanswered: number; mismatched: string[] }
  | { ok: false; error: string }
