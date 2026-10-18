import { describe, expect, it } from "vitest"

import { flateBombPdf, manyPagesPdf, paragraphBombDocx, zipBombDocx } from "../../test/support/hostile-resumes.js"
import { buildDocx, buildPdf } from "../../test/support/resume-fixtures.js"
import { EXTRACTION_CHILD_ENV, EXTRACTION_LIMITS, extractResumeText, runResumeExtraction } from "./resume-text.js"
import { MAX_PDF_PAGES } from "./resume-text-parsers.js"

const PDF = "application/pdf"
const DOCX = "application/vnd.openxmlformats-officedocument.wordprocessingml.document"

describe("extractResumeText", () => {
  it("reads the text layer of a synthetic PDF", async () => {
    const text = await extractResumeText(PDF, buildPdf())
    expect(text).toContain("Led a team of 4 frontend engineers at Brightwave Ltd, 2021-2024")
  })

  it("reads the paragraphs of a synthetic DOCX", async () => {
    const text = await extractResumeText(DOCX, buildDocx())
    expect(text).toContain("Built the merchant dashboard in React and TypeScript")
  })

  it("returns undefined for a PDF with almost no text", async () => {
    expect(await extractResumeText(PDF, buildPdf(["Hi"]))).toBeUndefined()
  })

  it("returns undefined for a corrupt file instead of throwing", async () => {
    expect(await extractResumeText(DOCX, Buffer.from("PK\u0003\u0004garbage word/document.xml [Content_Types].xml"))).toBeUndefined()
  })

  it("returns undefined for text over the limit", async () => {
    const lines = Array.from({ length: 1500 }, (_, i) => `Line ${i} of an unreasonably long synthetic resume text`)
    expect(await extractResumeText(DOCX, buildDocx(lines))).toBeUndefined()
  })
})

// SEC-201: parsing runs in a child process with time, heap, RSS and output bounds.
// Hostile files are generated here (never committed). Building a 1 GB zip bomb or a
// 512 MB flate stream takes 1 to 5 s of deflate on a loaded machine, so these cases
// get a per-test budget; the bound under test is the extraction time, asserted below.
const HOSTILE_TEST_BUDGET_MS = 30_000

describe("runResumeExtraction isolation (SEC-201)", () => {
  it("kills a child that runs past the time limit", async () => {
    const started = Date.now()
    const outcome = await runResumeExtraction(DOCX, buildDocx(Array.from({ length: 10_000 }, (_, i) => `Line ${i}`)), { ...EXTRACTION_LIMITS, timeoutMs: 1 })
    expect(outcome).toEqual({ ok: false, reason: "timeout" })
    expect(Date.now() - started).toBeLessThan(1_000)
  })

  it(
    "kills a child whose resident memory passes the cap, which the V8 heap limit does not see",
    { timeout: HOSTILE_TEST_BUDGET_MS },
    async () => {
      // A 512 MB flate stream inflates in native buffers outside the 128 MB V8 heap.
      // Only the parent's RSS watch stops it; the deadline is raised so it cannot be what fires.
      const bomb = flateBombPdf(512)
      const started = Date.now()
      const outcome = await runResumeExtraction(PDF, bomb, { ...EXTRACTION_LIMITS, timeoutMs: 25_000 })
      expect(outcome).toEqual({ ok: false, reason: "memory_limit" })
      expect(Date.now() - started).toBeLessThan(EXTRACTION_LIMITS.timeoutMs)
    }
  )

  it("refuses a PDF with more pages than a resume, before extracting text", { timeout: HOSTILE_TEST_BUDGET_MS }, async () => {
    expect(await runResumeExtraction(PDF, manyPagesPdf(MAX_PDF_PAGES + 1))).toEqual({ ok: false, reason: "too_many_pages" })
    const two = await runResumeExtraction(PDF, manyPagesPdf(2))
    expect(two.ok && two.text).toContain("Led a team of 4 frontend engineers")
  })

  it.each([
    ["a 1 GB zip bomb", () => zipBombDocx(1024)],
    ["a 1 GB zip bomb whose headers lie about its size", () => zipBombDocx(1024, { lieAboutSize: true })],
    ["the reviewer's 4 million paragraph bomb", () => paragraphBombDocx(4_000_000)],
  ])("refuses %s in the DOCX preflight, before mammoth runs", { timeout: HOSTILE_TEST_BUDGET_MS }, async (_label, build) => {
    const bomb = build()
    const started = Date.now()
    expect(await runResumeExtraction(DOCX, bomb)).toEqual({ ok: false, reason: "too_large_uncompressed" })
    expect(Date.now() - started).toBeLessThan(EXTRACTION_LIMITS.timeoutMs)
  })

  it("refuses output past the byte limit", async () => {
    expect(await runResumeExtraction(DOCX, buildDocx(), { ...EXTRACTION_LIMITS, maxOutputBytes: 16 })).toEqual({ ok: false, reason: "output_limit" })
  })

  it("gives the child only PATH and NODE_ENV", () => {
    expect(Object.keys(EXTRACTION_CHILD_ENV()).sort()).toEqual(["NODE_ENV", "PATH"])
  })
})
