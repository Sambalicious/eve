import { AlignmentType, Document, HeadingLevel, Packer, Paragraph, TextRun } from "docx"
import PDFDocument from "pdfkit"
import { extractText, getDocumentProxy } from "unpdf"

import { asciiDigits } from "../career-profile/claim-check.js"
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
/** Experience bullets: the mark sits at the margin, the text hangs at this indent. */
const BULLET_INDENT = 14
const BULLET_MARK = "\u2022"

/** `compress: false` and `kerning: true` exist for tests: an uncompressed content stream, and the old kerned output. */
export type RenderPdfOptions = Readonly<{ compress?: boolean; kerning?: boolean }>

export async function renderPdf(content: DocumentContent, contact: ContactHeader, options: RenderPdfOptions = {}): Promise<Buffer> {
  const pdf = new PDFDocument({
    size: "A4",
    margin: MARGIN,
    compress: options.compress ?? true,
    info: { Title: titleOf(content), Producer: "eve" },
  })
  const chunks: Buffer[] = []
  pdf.on("data", (chunk: Buffer) => chunks.push(chunk))
  const done = new Promise<Buffer>((resolve, reject) => {
    pdf.on("end", () => resolve(Buffer.concat(chunks)))
    pdf.on("error", reject)
  })
  const width = pdf.page.width - MARGIN * 2
  const text = (value: string, font: string, size: number, gapAfter: number) => {
    pdf.font(font).fontSize(size)
    if (options.kerning !== true) withoutKerning(pdf)
    pdf.text(pdfSafe(value), { width, lineGap: 1.5 })
    pdf.moveDown(gapAfter)
  }
  // The mark is drawn on its own, so the bullet's text stays one run for the text checks.
  const bulletLine = (value: string) => {
    pdf.font("Helvetica").fontSize(BODY_SIZE)
    if (options.kerning !== true) withoutKerning(pdf)
    const safe = pdfSafe(value)
    const layout = { width: width - BULLET_INDENT, lineGap: 1.5 }
    // Keep the mark with its text: a bullet that won't fit on this page starts the next one.
    if (pdf.y + pdf.heightOfString(safe, layout) > pdf.page.height - pdf.page.margins.bottom) pdf.addPage()
    const top = pdf.y
    pdf.text(BULLET_MARK, MARGIN + 2, top, { lineBreak: false })
    pdf.text(safe, MARGIN + BULLET_INDENT, top, layout)
    pdf.x = MARGIN
    pdf.moveDown(0.2)
  }
  text(contact.name, "Helvetica-Bold", NAME_SIZE, 0.1)
  for (const line of contact.lines) text(line, "Helvetica", BODY_SIZE, 0)
  pdf.moveDown(0.8)

  if (content.kind === "cover_letter") {
    text(content.greeting, "Helvetica", BODY_SIZE, 0.6)
    if (content.opening) text(content.opening, "Helvetica", BODY_SIZE, 0.6)
    for (const paragraph of content.paragraphs) text(paragraph.text, "Helvetica", BODY_SIZE, 0.6)
    if (content.closingLine) text(content.closingLine, "Helvetica", BODY_SIZE, 0.6)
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
        for (const bullet of entry.bullets) bulletLine(bullet.text)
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
  const body = (value: string, bold = false) => new Paragraph({ children: [new TextRun({ text: docxSafe(value), bold })], spacing: { after: 80 } })
  const heading = (value: string) => new Paragraph({ text: value, heading: HeadingLevel.HEADING_1, spacing: { before: 200, after: 80 } })
  const bulletParagraph = (value: string) => new Paragraph({ children: [new TextRun({ text: docxSafe(value) })], bullet: { level: 0 }, spacing: { after: 60 } })
  const children: Paragraph[] = [
    new Paragraph({ children: [new TextRun({ text: docxSafe(contact.name), bold: true, size: NAME_SIZE * 2 })], alignment: AlignmentType.LEFT }),
    ...contact.lines.map((line) => body(line)),
  ]
  if (content.kind === "cover_letter") {
    children.push(
      body(""),
      body(content.greeting),
      ...(content.opening ? [body(content.opening)] : []),
      ...content.paragraphs.map((paragraph) => body(paragraph.text)),
      ...(content.closingLine ? [body(content.closingLine)] : []),
      body(content.closing),
      body(contact.name)
    )
  } else {
    const section = (title: string, lines: readonly DocumentLine[]) => {
      if (lines.length === 0) return
      children.push(heading(title), ...lines.map((line) => body(line.text)))
    }
    section("Summary", content.summary)
    if (content.experience.length > 0) {
      children.push(heading("Experience"))
      for (const entry of content.experience) children.push(body(entry.heading.text, true), ...entry.bullets.map((bullet) => bulletParagraph(bullet.text)))
    }
    section("Skills", content.skills)
    section("Education", content.education)
  }
  const document = new Document({
    creator: "eve",
    title: titleOf(content),
    styles: { default: { document: { run: { font: "Arial", size: 21 } } } },
    sections: [{ children }],
  })
  return Packer.toBuffer(document)
}

/**
 * F-QA4-03: pdfkit applies the AFM kerning pairs of the standard fonts by
 * writing each pair as a separate text run with an offset ("T" -120 "ype").
 * pdf.js joins them, but pypdf-style extractors (and some ATS parsers) read
 * "T ypeScript". pdfkit has no switch for standard fonts, so the current font's
 * pair table is emptied: widths for line breaking then match the emitted text,
 * and every word is written as one run.
 */
function withoutKerning(pdf: PDFKit.PDFDocument): void {
  const font = (pdf as unknown as { _font?: { font?: { kernPairs?: Record<string, number> } } })._font?.font
  if (font?.kernPairs && Object.keys(font.kernPairs).length > 0) font.kernPairs = {}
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

/**
 * C0/C1 control characters other than tab and newline are not allowed in XML
 * 1.0 and would make word/document.xml malformed (SEC-407). Removed from every
 * rendered string, in both formats, so the PDF check and the DOCX agree.
 */
// eslint-disable-next-line no-control-regex
const CONTROLS = /[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F-\u009F]/g

export function stripControls(text: string): string {
  return text.replace(CONTROLS, "")
}

function docxSafe(text: string): string {
  return stripControls(text)
}

/** Windows-1252 characters Helvetica can draw beyond Latin-1. */
const WIN_ANSI_EXTRA = new Set("€‚ƒ„…†‡ˆ‰Š‹ŒŽ‘’“”•–—˜™š›œžŸ")

/** Keeps Windows-1252 text as is and reduces anything else to its base letters (or drops it). */
export function pdfSafe(text: string): string {
  let out = ""
  for (const char of asciiDigits(stripControls(text)).replace(/\p{Default_Ignorable_Code_Point}/gu, "")) {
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

/**
 * Word integrity, the second check (F-QA4-03). Reads the uncompressed content
 * stream the way a strict extractor does: every TJ array element that is
 * followed by a positioning number is treated as a word boundary. Returns the
 * fragments where a number sits inside a word (letter on both sides).
 */
export function splitWordsInContent(uncompressedPdf: Buffer): string[] {
  const source = uncompressedPdf.toString("latin1")
  const splits: string[] = []
  for (const match of source.matchAll(/\[((?:<[0-9a-fA-F]*>\s*-?\d*\.?\d*\s*)+)\]\s*TJ/g)) {
    const parts = [...(match[1] ?? "").matchAll(/<([0-9a-fA-F]*)>\s*(-?\d*\.?\d*)/g)]
    for (let index = 0; index < parts.length - 1; index++) {
      const left = hexText(parts[index]?.[1] ?? "")
      const offset = parts[index]?.[2] ?? ""
      const right = hexText(parts[index + 1]?.[1] ?? "")
      if (offset !== "" && Number(offset) !== 0 && /\p{L}$/u.test(left) && /^\p{L}/u.test(right)) {
        splits.push(`${left.slice(-12)}|${right.slice(0, 12)}`)
      }
    }
  }
  return splits
}

/** The word-integrity check over a rendered, uncompressed PDF: no word of the source is split. */
export function wordIntegrity(uncompressedPdf: Buffer, content: DocumentContent, contact: ContactHeader): PdfTextCheck {
  const splits = splitWordsInContent(uncompressedPdf)
  if (splits.length === 0) return { ok: true }
  // Report the source words that were split, so the failure names real text.
  const words = plainTextOf(content, contact).flatMap((line) => pdfSafe(line).split(/\s+/))
  const missing = [...new Set(splits.map((split) => words.find((word) => word.includes(split.replace("|", ""))) ?? split))]
  return { ok: false, missing }
}

function hexText(hex: string): string {
  let out = ""
  for (let index = 0; index + 1 < hex.length; index += 2) out += String.fromCharCode(Number.parseInt(hex.slice(index, index + 2), 16))
  return out
}
