import { strict as assert } from "node:assert"
import { readFileSync, readdirSync, statSync } from "node:fs"
import path from "node:path"
import { describe, it } from "node:test"

import { E11 } from "./epic-0011-copy.ts"
import { REPO_ROOT } from "./stack.ts"

/**
 * QA test authoring, EPIC-0011 copy audit (status-words.r1.feature ST:42 "only five posting words", ST:213
 * "the copy audit lists every status string", ST:219 word counts; self-explaining-screens.feature EXP:28/62/66).
 * A static scan of apps/web/src product files (tests, stories and *.d.ts excluded). It reads the deck strings from
 * support/epic-0011-copy.ts, so a copy change is one edit there.
 * Run with `pnpm --filter @eve/e2e test`. Expected red until the web changes land.
 */
const WEB_SRC = path.join(REPO_ROOT, "apps/web/src")

function files(dir: string): string[] {
  return readdirSync(dir).flatMap((name) => {
    const full = path.join(dir, name)
    if (statSync(full).isDirectory()) return name === "__tests__" || name === "node_modules" ? [] : files(full)
    return /\.(ts|tsx)$/.test(name) && !/\.(test|spec|stories|d)\.(ts|tsx)$|\.d\.ts$/.test(name) ? [full] : []
  })
}

/** Every quoted string literal and JSX text run in a file, with its file and line. */
export function stringsIn(source: string): { text: string; line: number }[] {
  const out: { text: string; line: number }[] = []
  const lines = source.split("\n")
  lines.forEach((content, index) => {
    for (const match of content.matchAll(/(["'`])((?:\\.|(?!\1).)*)\1/g)) out.push({ text: match[2]!, line: index + 1 })
    const jsx = content.match(/>([^<>{}]+)</)
    if (jsx) out.push({ text: jsx[1]!.trim(), line: index + 1 })
  })
  return out
}

const product = () => files(WEB_SRC).map((file) => ({ file, source: readFileSync(file, "utf8") }))

describe("copy audit (ST:42, ST:213)", () => {
  it("stringsIn finds quoted and JSX text with line numbers", () => {
    assert.deepEqual(stringsIn('const a = "Skipped"\n<b>Hidden</b>'), [{ text: "Skipped", line: 1 }, { text: "Hidden", line: 2 }])
  })

  it("no product file shows a retired posting status word as a whole string (Skipped, Excluded, Eligible)", () => {
    const hits: string[] = []
    for (const { file, source } of product()) {
      for (const { text, line } of stringsIn(source)) {
        if (["Skipped", "Excluded", "Eligible"].includes(text.trim())) hits.push(`${path.relative(REPO_ROOT, file)}:${line} ${text}`)
      }
    }
    assert.deepEqual(hits, [], "retired posting status words are still shown; use Good match, Not a match, Checking, Couldn't check, Hidden")
  })

  it("the five posting words and the seven board words exist as strings in the product", () => {
    const all = new Set(product().flatMap(({ source }) => stringsIn(source).map((s) => s.text.trim())))
    for (const word of [...E11.postingWords, ...E11.columns, "Sending", E11.needsYou]) assert.ok(all.has(word), `missing status word "${word}"`)
  })

  it("the words Job Sources, Activation Gate and Uncertain Submission appear in no user-facing string", () => {
    const hits: string[] = []
    for (const { file, source } of product()) {
      for (const { text, line } of stringsIn(source)) {
        if (/Job Sources|Activation Gate|Uncertain Submission/.test(text) && text.includes(" ") && !/^[a-z/#:._-]+$/i.test(text)) hits.push(`${path.relative(REPO_ROOT, file)}:${line} ${text}`)
      }
    }
    assert.deepEqual(hits, [])
  })

  it("the nav label constants carry the deck words (Check first sends, Unsure sends, Form answers, Pause and cost, Automatic applying)", () => {
    const all = product().map(({ source }) => source).join("\n")
    for (const label of [E11.navGate, E11.navUncertain, E11.navFormAnswers, E11.navPauseCost, E11.navGroup]) assert.ok(all.includes(label), `nav label "${label}" is not in apps/web/src`)
  })

  it("the Advanced switch heading and the hidden-route note are the EXACT deck strings", () => {
    const all = product().map(({ source }) => source).join("\n")
    for (const exact of [E11.advancedHeading, E11.hiddenNote, E11.hiddenTurnOn]) assert.ok(all.includes(exact), `missing EXACT string "${exact}"`)
  })
})
