import type { ResumeMediaType } from "@job-assistant/contracts"
import mammoth from "mammoth"
import { extractText, getDocumentProxy } from "unpdf"

/** Below this the file holds no usable text (a scanned image, an empty page). */
const MIN_TEXT_LENGTH = 40
/** Well above any resume; bounds the prompt and a decompression blow-up. */
export const MAX_TEXT_LENGTH = 60_000

/** The resume's text, or undefined when there is too little or too much to use. Never throws. */
export async function extractResumeText(mediaType: ResumeMediaType, bytes: Buffer): Promise<string | undefined> {
  try {
    const text = mediaType === "application/pdf" ? await pdfText(bytes) : await docxText(bytes)
    const trimmed = text.replace(/\n{3,}/g, "\n\n").trim()
    return trimmed.length >= MIN_TEXT_LENGTH && trimmed.length <= MAX_TEXT_LENGTH ? trimmed : undefined
  } catch {
    return undefined
  }
}

async function pdfText(bytes: Buffer): Promise<string> {
  // unpdf's proxy has no destroy(); cleanup() frees page resources.
  const document = await getDocumentProxy(new Uint8Array(bytes))
  try {
    const { text } = await extractText(document, { mergePages: true })
    return text
  } finally {
    await document.cleanup()
  }
}

async function docxText(bytes: Buffer): Promise<string> {
  const { value } = await mammoth.extractRawText({ buffer: bytes })
  return value
}
