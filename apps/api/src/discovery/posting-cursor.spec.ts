import { randomUUID } from "node:crypto"

import { describe, expect, it } from "vitest"

import { type CursorBinding, InvalidCursorError, MAX_CURSOR_MICROS, MIN_CURSOR_MICROS, type PostingKey, PostingCursorCodec } from "./posting-cursor.js"

/**
 * Slice 8d (8d.7, 8d.8, SEC-801, CR8-04; PF-66, PF-67): a cursor with a valid
 * MAC whose `micros` lies outside year 0001 to 9999 is refused by the codec,
 * before any SQL. The codec signs whatever it is given, so `encode` builds the
 * MAC-valid cursors with the test key.
 */
const codec = new PostingCursorCodec("test-secret")
const ranked: CursorBinding = { tab: "ranked", families: [], foldedKeyword: null }
const all: CursorBinding = { tab: "all", families: [], foldedKeyword: null }
const skippedTab: CursorBinding = { tab: "skipped", families: [], foldedKeyword: null }

const rankedKey = (discoveredUs: string): PostingKey => ({ kind: "ranked", tier: 0, covered: 1, total: 2, fromEmployerBoard: true, discoveredUs, id: randomUUID() })
const newestKey = (discoveredUs: string): PostingKey => ({ kind: "newest", discoveredUs, id: randomUUID() })

const OUTSIDE = ["9223372036854775807", "9999999999999999999", "-9223372036854775808", "253402300800000000", "-62135596800000001"]
/** PF-66 r2 (CR8D-01, SEC-8D-01): not a decimal integer string. Must be a 400 (InvalidCursorError), never a SyntaxError. */
const NOT_A_NUMBER = ["abc", "1.5", "1e5", "-", "--1", "12 34", "", "+1", " 1", "0x10", "1n"]
const INSIDE = ["253402300799999999", "253402300799999998", "-62135596800000000", "-62135596799999999", "0", "1792483200000000"]

describe("cursor timestamp bounds (8d.7, 8d.8)", () => {
  it("states the bounds as 0001-01-01T00:00:00Z and 9999-12-31T23:59:59.999999Z in microseconds", () => {
    expect(MIN_CURSOR_MICROS).toBe(-62135596800000000n)
    expect(MAX_CURSOR_MICROS).toBe(253402300799999999n)
    expect(new Date(Number(MIN_CURSOR_MICROS / 1000n)).toISOString()).toBe("0001-01-01T00:00:00.000Z")
    expect(new Date(Number(MAX_CURSOR_MICROS / 1000n)).toISOString()).toBe("9999-12-31T23:59:59.999Z")
  })

  describe.each([
    ["ranked", ranked, rankedKey],
    ["all", all, newestKey],
    ["skipped", skippedTab, newestKey],
  ] as const)("tab %s", (_tab, binding, key) => {
    it.each(OUTSIDE)("PF-66: micros %s is refused", (micros) => {
      const cursor = codec.encode(binding, key(micros))
      expect(() => codec.decode(cursor, binding)).toThrow(InvalidCursorError)
    })

    it.each(NOT_A_NUMBER)("PF-66 r2: micros %j is refused with InvalidCursorError", (micros) => {
      const cursor = codec.encode(binding, key(micros))
      expect(() => codec.decode(cursor, binding)).toThrow(InvalidCursorError)
    })

    it.each(INSIDE)("PF-67: micros %s is accepted", (micros) => {
      const issued = key(micros)
      expect(codec.decode(codec.encode(binding, issued), binding)).toEqual(issued)
    })
  })
})
