import { describe, expect, it } from "vitest"

import { buildDocx, buildPdf } from "../../test/support/resume-fixtures.js"
import { extractResumeText } from "./resume-text.js"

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
