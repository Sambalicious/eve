import { mkdtemp, readFile, rm, stat, writeFile } from "node:fs/promises"
import { tmpdir } from "node:os"
import { join } from "node:path"

import { afterEach, beforeEach, describe, expect, it } from "vitest"

import { CandidateFiles, StorageNotMigratedError, assertStorageMigrated, markStorageMigrated } from "./candidate-files.js"

const ADA = "00000000-0000-4000-8000-0000000000a1"
const KOFI = "00000000-0000-4000-8000-0000000000b2"
const NAME = "1b4e28ba-2fa1-4d3b-a3f5-ef19b5a7633b.pdf"
let root: string
let files: CandidateFiles

beforeEach(async () => {
  root = await mkdtemp(join(tmpdir(), "ja-candidate-files-"))
  files = new CandidateFiles(root)
})

afterEach(async () => {
  await rm(root, { recursive: true, force: true })
})

describe("CandidateFiles (architecture r1/r4 File storage layout; data-isolation.feature:311, :318, :337)", () => {
  it("stores under <root>/<candidate_id>/<area>/<storage_name> with directory 0700 and file 0600", async () => {
    await files.write(ADA, "resumes", NAME, Buffer.from("ADA"))
    const path = join(root, ADA, "resumes", NAME)
    expect(files.path(ADA, "resumes", NAME)).toBe(path)
    expect((await stat(join(root, ADA))).mode & 0o777).toBe(0o700)
    expect((await stat(join(root, ADA, "resumes"))).mode & 0o777).toBe(0o700)
    expect((await stat(path)).mode & 0o777).toBe(0o600)
    expect((await files.read(ADA, "resumes", NAME)).toString()).toBe("ADA")
  })

  it("the same storage name resolves to each Candidate's own file", async () => {
    await files.write(ADA, "documents", NAME, Buffer.from("ADA"))
    await files.write(KOFI, "documents", NAME, Buffer.from("KOFI"))
    expect((await files.read(KOFI, "documents", NAME)).toString()).toBe("KOFI")
    expect((await files.read(ADA, "documents", NAME)).toString()).toBe("ADA")
  })

  it("never overwrites a stored file", async () => {
    await files.write(ADA, "documents", NAME, Buffer.from("first"))
    await expect(files.write(ADA, "documents", NAME, Buffer.from("second"))).rejects.toThrow(/EEXIST/)
  })

  it.each([
    ["a name that is not a server name", ADA, "documents", "resume.pdf"],
    ["a traversal name", ADA, "documents", `../${KOFI}/documents/${NAME}`],
    ["an encoded traversal name", ADA, "documents", "%2e%2e%2f" + NAME],
    ["a Candidate ID that is not a UUID", "../x", "documents", NAME],
    ["an unknown area", ADA, "submissions", NAME],
  ])("refuses %s", (_label, candidateId, area, name) => {
    expect(() => files.path(candidateId, area as never, name)).toThrow()
  })

  it("lists one Candidate's area only, and an absent area as empty", async () => {
    await files.write(ADA, "documents", NAME, Buffer.from("x"))
    expect(await files.list(ADA, "documents")).toEqual([NAME])
    expect(await files.list(KOFI, "documents")).toEqual([])
  })

  it("remove is idempotent and checks the name", async () => {
    await files.write(ADA, "documents", NAME, Buffer.from("x"))
    await files.remove(ADA, "documents", NAME)
    await files.remove(ADA, "documents", NAME)
    expect(await files.list(ADA, "documents")).toEqual([])
    await expect(files.remove(ADA, "documents", "../escape.pdf")).rejects.toThrow()
  })
})

describe("boot refuses until storage:migrate has completed (architecture r4 Files; gap G1)", () => {
  it("refuses a root without the completion marker and accepts one with it", async () => {
    await expect(assertStorageMigrated(root)).rejects.toBeInstanceOf(StorageNotMigratedError)
    await expect(assertStorageMigrated(join(root, "missing"))).rejects.toBeInstanceOf(StorageNotMigratedError)
    await markStorageMigrated(root, { files: 0 })
    await expect(assertStorageMigrated(root)).resolves.toBeUndefined()
    expect(JSON.parse(await readFile(join(root, ".storage-migrated"), "utf8"))).toMatchObject({ version: 1, files: 0 })
  })

  it("refuses a marker that is not the completion record", async () => {
    await writeFile(join(root, ".storage-migrated"), "garbage")
    await expect(assertStorageMigrated(root)).rejects.toBeInstanceOf(StorageNotMigratedError)
  })
})
