/**
 * Child process entry for resume text extraction (SEC-201). The parent sends the
 * file on stdin and reads one JSON line on stdout. This process holds nothing
 * else: no database, no secrets, no network use. The parent bounds its heap,
 * resident memory, wall-clock time and output size, and kills it on any breach.
 */
import { extractTextInProcess } from "./resume-text-parsers.js"

// pdf.js prints warnings through console.log; stdout carries only the result line.
console.log = () => undefined
console.warn = () => undefined
console.info = () => undefined

const MEDIA_TYPES = new Set([
  "application/pdf",
  "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
])

async function main(): Promise<void> {
  const mediaType = process.argv[2]
  if (!mediaType || !MEDIA_TYPES.has(mediaType)) {
    process.exitCode = 2
    return
  }
  const chunks: Buffer[] = []
  for await (const chunk of process.stdin) chunks.push(chunk as Buffer)
  const result = await extractTextInProcess(mediaType as Parameters<typeof extractTextInProcess>[0], Buffer.concat(chunks))
  process.stdout.write(`${JSON.stringify(result)}\n`)
}

await main()
