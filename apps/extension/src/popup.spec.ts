import { readFileSync } from "node:fs"
import { resolve } from "node:path"

import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"

/**
 * The popup renders from the real `popup.html` body, so a row, a note or a
 * button the markup does not have is caught here rather than in the browser.
 */
function popupBody(): string {
  const html = readFileSync(resolve(process.cwd(), "src/popup.html"), "utf8")
  const match = /<body>([\s\S]*)<\/body>/i.exec(html)
  if (match === null) throw new Error("popup.html has no body")
  return match[1]!
}

const APPLICATION = { id: "6f1c2a4e-0000-4000-8000-000000000001", company: "Acme Payments", roleTitle: "Senior Frontend Engineer" }

const PLAN_WITH_DOCUMENTS: EveFillPlanSummary = {
  ok: true,
  application: APPLICATION,
  fields: 2,
  values: [{ ref: "f0", label: "First name", value: "Ada", kind: "text" }],
  documents: [{ ref: "f1", label: "Resume", document: "resume" }],
  unanswered: [],
}

const PLAN_WITHOUT_DOCUMENTS: EveFillPlanSummary = {
  ok: true,
  application: APPLICATION,
  fields: 1,
  values: [{ ref: "f0", label: "First name", value: "Ada", kind: "text" }],
  documents: [],
  unanswered: [],
}

type Message = EveExtensionRequest

function stubChrome(options: { plan?: EveFillPlanSummary; apply?: EveFillSummary } = {}) {
  const plan = options.plan ?? PLAN_WITH_DOCUMENTS
  const apply = options.apply ?? { ok: true, application: APPLICATION, fields: 2, filled: 1, documents: 1, attached: 1, unanswered: 0, mismatched: [], failures: [] }
  const sent: Message[] = []
  const stub = {
    runtime: {
      sendMessage: vi.fn(async (message: Message) => {
        sent.push(message)
        return message.type === "FILL_PLAN" ? plan : apply
      }),
    },
    storage: { local: { get: vi.fn(async () => ({ eveOrigin: "https://eve.example.com" })) } },
    permissions: { request: vi.fn(async () => true) },
  }
  return { stub, sent }
}

async function open(stub: ReturnType<typeof stubChrome>["stub"]): Promise<void> {
  document.body.innerHTML = popupBody()
  ;(globalThis as unknown as { chrome: typeof chrome }).chrome = stub as unknown as typeof chrome
  vi.resetModules()
  // @ts-expect-error -- popup.ts is an entry module with no exports.
  await import("./popup.js")
  await vi.waitFor(() => expect(document.getElementById("connection")?.textContent).toContain("Connected to"))
}

const button = (id: string): HTMLButtonElement => {
  const found = document.getElementById(id)
  if (found === null) throw new Error(`missing #${id}`)
  return found as HTMLButtonElement
}

beforeEach(() => {
  vi.resetModules()
})

afterEach(() => {
  delete (globalThis as unknown as { chrome?: typeof chrome }).chrome
})

describe("the popup's review (ADR 0016: the page label next to the prepared PDF)", () => {
  it("renders one row per planned document without throwing", async () => {
    const { stub } = stubChrome()
    await open(stub)

    expect(() => button("fill").click()).not.toThrow()
    await vi.waitFor(() => expect(document.querySelectorAll("#review-values li")).toHaveLength(2))

    const rows = [...document.querySelectorAll("#review-values li")].map((row) => row.textContent ?? "")
    expect(rows[1]).toContain("Resume")
    expect(rows[1]).toContain("will attach the prepared resume PDF")
  })

  it("approves every reviewed ref, the document refs included", async () => {
    const { stub, sent } = stubChrome()
    await open(stub)

    button("fill").click()
    await vi.waitFor(() => expect(button("apply").disabled).toBe(false))
    expect(button("apply").textContent).toBe("Fill these values and documents (2)")

    button("apply").click()
    await vi.waitFor(() => expect(sent.filter((message) => message.type === "FILL_APPLY")).toHaveLength(1))
    expect(sent.find((message) => message.type === "FILL_APPLY")).toEqual({ type: "FILL_APPLY", refs: ["f0", "f1"] })
  })

  it("shows the upload note only when the plan has documents", async () => {
    const withDocuments = stubChrome()
    await open(withDocuments.stub)
    button("fill").click()
    await vi.waitFor(() => expect(document.querySelectorAll("#review-values li")).toHaveLength(2))
    const noteWith = document.getElementById("upload-note")
    expect(noteWith).not.toBeNull()
    expect((noteWith as HTMLElement).hidden).toBe(false)
    expect(noteWith?.textContent).toBe("Attaching a file can send it to the employer's site right away, before you submit.")

    delete (globalThis as unknown as { chrome?: typeof chrome }).chrome
    const withoutDocuments = stubChrome({ plan: PLAN_WITHOUT_DOCUMENTS })
    await open(withoutDocuments.stub)
    button("fill").click()
    await vi.waitFor(() => expect(document.querySelectorAll("#review-values li")).toHaveLength(1))
    expect((document.getElementById("upload-note") as HTMLElement).hidden).toBe(true)
  })

  it("names a document that failed to attach, with the reason Eve gave", async () => {
    const { stub } = stubChrome({
      apply: {
        ok: true,
        application: APPLICATION,
        fields: 2,
        filled: 1,
        documents: 1,
        attached: 0,
        unanswered: 0,
        mismatched: [],
        failures: [{ ref: "f1", reason: "not_available" }],
      },
    })
    await open(stub)

    button("fill").click()
    await vi.waitFor(() => expect(button("apply").disabled).toBe(false))
    button("apply").click()
    await vi.waitFor(() => expect(document.getElementById("status")?.textContent).toContain("Attached 0 of 1 document(s); attach the rest yourself."))

    const status = document.getElementById("status")?.textContent ?? ""
    expect(status).toContain("Resume was not attached: Eve has no prepared PDF for it.")
  })
})
