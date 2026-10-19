import { AlignmentType, Document, HeadingLevel, Packer, Paragraph, TextRun } from "docx"
import PDFDocument from "pdfkit"
import { extractText, getDocumentProxy } from "unpdf"

import { type ContactHeader, type DocumentContent, type DocumentLine, plainTextOf } from "./document-model.js"

/**
 * Deterministic rendering (architecture r1). One column, standard headings,
 * real text (no images), so ATS parsers and the Candidate can select it.
 *
 * Libraries (2026-10-19): pdfkit 0.20.2 (MIT) for PDF and docx 9.8.1 (MIT) for
 * DOCX. Both are long-lived, widely used, pure JavaScript, need no browser or
 * native binary, and write text as text. Text extraction for the check reuses
 * unpdf (pdf.js), already used to read resumes.
 *
 * Font: the PDF standard Helvetica, so no font file is bundled. It covers
 * Windows-1252 (accented Latin letters, dashes, curly quotes). Any character
 * outside that set is reduced to its base letter by `pdfSafe` (for example
 * "Ọ" becomes "O"); the text check compares against the same reduced text.
 */
const MARGIN = 54
const BODY_SIZE = 10.5
const HEADING_SIZE = 12.5
const NAME_SIZE = 18

export async function renderPdf(content: DocumentContent, contact: ContactHeader): Promise<Buffer> {
  const pdf = new PDFDocument({ size: "A4", margin: MARGIN, info: { Title: titleOf(content), Producer: "job-assistant" } })
  const chunks: Buffer[] = []
  pdf.on("data", (chunk: Buffer) => chunks.push(chunk))
  const done = new Promise<Buffer>((resolve, reject) => {
    pdf.on("end", () => resolve(Buffer.concat(chunks)))
    pdf.on("error", reject)
  })
  const width = pdf.page.width - MARGIN * 2
  const text = (value: string, font: string, size: number, gapAfter: number) => {
    pdf.font(font).fontSize(size).text(pdfSafe(value), { width, lineGap: 1.5 })
    pdf.moveDown(gapAfter)
  }
  text(contact.name, "Helvetica-Bold", NAME_SIZE, 0.1)
  for (const line of contact.lines) text(line, "Helvetica", BODY_SIZE, 0)
  pdf.moveDown(0.8)

  if (content.kind === "cover_letter") {
    text(content.greeting, "Helvetica", BODY_SIZE, 0.6)
    for (const paragraph of content.paragraphs) text(paragraph.text, "Helvetica", BODY_SIZE, 0.6)
    text(content.closing, "Helvetica", BODY_SIZE, 0.2)
    text(contact.name, "Helvetica", BODY_SIZE, 0)
  } else {
    const section = (heading: string, lines: readonly DocumentLine[]) => {
      if (lines.length === 0) return
      text(heading, "Helvetica-Bold", HEADING_SIZE, 0.3)
      for (const line of lines) text(line.text, "Helvetica", BODY_SIZE, 0.2)
      pdf.moveDown(0.5)
    }
    section("Summary", content.summary)
    if (content.experience.length > 0) {
      text("Experience", "Helvetica-Bold", HEADING_SIZE, 0.3)
      for (const entry of content.experience) {
        text(entry.heading.text, "Helvetica-Bold", BODY_SIZE, 0.2)
        for (const bullet of entry.bullets) text(bullet.text, "Helvetica", BODY_SIZE, 0.2)
        pdf.moveDown(0.4)
      }
      pdf.moveDown(0.1)
    }
    section("Skills", content.skills)
    section("Education", content.education)
  }
  pdf.end()
  return done
}

export async function renderDocx(content: DocumentContent, contact: ContactHeader): Promise<Buffer> {
  const body = (value: string, bold = false) => new Paragraph({ children: [new TextRun({ text: value, bold })], spacing: { after: 80 } })
  const heading = (value: string) => new Paragraph({ text: value, heading: HeadingLevel.HEADING_1, spacing: { before: 200, after: 80 } })
  const children: Paragraph[] = [
    new Paragraph({ children: [new TextRun({ text: contact.name, bold: true, size: NAME_SIZE * 2 })], alignment: AlignmentType.LEFT }),
    ...contact.lines.map((line) => body(line)),
  ]
  if (content.kind === "cover_letter") {
    children.push(body(""), body(content.greeting), ...content.paragraphs.map((paragraph) => body(paragraph.text)), body(content.closing), body(contact.name))
  } else {
    const section = (title: string, lines: readonly DocumentLine[]) => {
      if (lines.length === 0) return
      children.push(heading(title), ...lines.map((line) => body(line.text)))
    }
    section("Summary", content.summary)
    if (content.experience.length > 0) {
      children.push(heading("Experience"))
      for (const entry of content.experience) children.push(body(entry.heading.text, true), ...entry.bullets.map((bullet) => body(bullet.text)))
    }
    section("Skills", content.skills)
    section("Education", content.education)
  }
  const document = new Document({
    creator: "job-assistant",
    title: titleOf(content),
    styles: { default: { document: { run: { font: "Arial", size: 21 } } } },
    sections: [{ children }],
  })
  return Packer.toBuffer(document)
}

/** The PDF's text, as a reader or ATS would select it, whitespace collapsed. */
export async function extractPdfText(pdf: Buffer): Promise<string> {
  const document = await getDocumentProxy(new Uint8Array(pdf))
  try {
    const { text } = await extractText(document, { mergePages: true })
    return collapse(text)
  } finally {
    await document.cleanup()
  }
}

export type PdfTextCheck = Readonly<{ ok: true }> | Readonly<{ ok: false; missing: string[] }>

/**
 * AC 5.2 automated check: every line of the source content appears in the
 * extracted PDF text, in order. Whitespace and line wrapping are ignored.
 */
export async function verifyPdfText(pdf: Buffer, content: DocumentContent, contact: ContactHeader): Promise<PdfTextCheck> {
  const text = await extractPdfText(pdf)
  const missing: string[] = []
  let from = 0
  for (const line of plainTextOf(content, contact)) {
    const expected = collapse(pdfSafe(line))
    if (expected === "") continue
    const at = text.indexOf(expected, from)
    if (at < 0) missing.push(line)
    else from = at + expected.length
  }
  return missing.length === 0 ? { ok: true } : { ok: false, missing }
}

/** Windows-1252 characters Helvetica can draw beyond Latin-1. */
const WIN_ANSI_EXTRA = new Set("€‚ƒ„…†‡ˆ‰Š‹ŒŽ‘’“”•–—˜™š›œžŸ")

/** Keeps Windows-1252 text as is and reduces anything else to its base letters (or drops it). */
export function pdfSafe(text: string): string {
  let out = ""
  for (const char of text.replace(/\p{Default_Ignorable_Code_Point}/gu, "")) {
    const code = char.codePointAt(0) ?? 0
    if ((code >= 0x20 && code <= 0x7e) || (code >= 0xa0 && code <= 0xff) || WIN_ANSI_EXTRA.has(char)) out += char
    else if (char === "\t" || char === "\n") out += " "
    else out += char.normalize("NFKD").replace(/[^\x20-\x7e\xa0-\xff]/g, "")
  }
  return out
}

function collapse(text: string): string {
  return text.replace(/\s+/g, " ").trim()
}

function titleOf(content: DocumentContent): string {
  return content.kind === "resume" ? "Resume" : "Cover letter"
}
