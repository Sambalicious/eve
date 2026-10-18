import { mkdir, writeFile } from "node:fs/promises"
import { join, resolve, sep } from "node:path"

import type { ResumeMediaType } from "@job-assistant/contracts"

const EXTENSION: Record<ResumeMediaType, string> = {
  "application/pdf": "pdf",
  "application/vnd.openxmlformats-officedocument.wordprocessingml.document": "docx",
}

/**
 * Writes an uploaded resume under `directory` with a name the server chooses
 * (`<uuid>.pdf|docx`). The uploaded file name never becomes part of a path.
 * Directory 0700, file 0600, created exclusively so nothing is overwritten.
 */
export async function storeResume(directory: string, id: string, mediaType: ResumeMediaType, bytes: Buffer): Promise<string> {
  const root = resolve(directory)
  await mkdir(root, { recursive: true, mode: 0o700 })
  const storageName = `${id}.${EXTENSION[mediaType]}`
  const target = resolve(join(root, storageName))
  if (!target.startsWith(root + sep)) throw new Error("Resume path escaped the storage directory")
  await writeFile(target, bytes, { flag: "wx", mode: 0o600 })
  return storageName
}

const MAX_DISPLAY_NAME = 255

/** The file name shown back to the Candidate: base name only, no control characters. */
export function displayFilename(uploaded: string | undefined): string {
  const base = (uploaded ?? "").split(/[\\/]/).pop() ?? ""
  // eslint-disable-next-line no-control-regex
  const clean = base.replace(/[\u0000-\u001f\u007f]/g, "").trim().slice(0, MAX_DISPLAY_NAME)
  return clean === "" ? "resume" : clean
}
