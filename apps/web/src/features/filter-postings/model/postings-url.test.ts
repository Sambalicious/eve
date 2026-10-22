import { describe, expect, it } from "vitest"

import { postingsSearch, readPostingsView } from "./postings-url"

const read = (search: string) => readPostingsView(new URLSearchParams(search))
const canonical = (search: string) => {
  const view = read(search)
  return postingsSearch({ tab: view.hasTab ? view.tab : null, filter: view.filter })
}

describe("readPostingsView (8W.3, 8W.6)", () => {
  it("defaults to Ranked with no filter", () => {
    expect(read("")).toEqual({ tab: "ranked", hasTab: false, filter: { families: [], keyword: null } })
  })

  it("reads tab, families and keyword", () => {
    expect(read("tab=all&families=backend,mobile&keyword=go")).toEqual({
      tab: "all",
      hasTab: true,
      filter: { families: ["backend", "mobile"], keyword: "go" },
    })
  })

  it.each([
    ["tab=ranked&families=robotics", "tab=ranked"],
    ["tab=ranked&families=backend,frontend", "tab=ranked&families=backend"],
    ["tab=ranked&families=Backend", "tab=ranked"],
    ["tab=ranked&families=backend,", "tab=ranked&families=backend"],
    [`tab=ranked&keyword=${"a".repeat(101)}`, "tab=ranked"],
    // v1.12.1 postingKeywordSchema: a non-whitespace control character drops the keyword.
    ["tab=ranked&keyword=%00", "tab=ranked"],
    ["tab=ranked&keyword=re%00act", "tab=ranked"],
    ["tab=ranked&families=backend&keyword=go%7F", "tab=ranked&families=backend"],
    ["tab=ranked&keyword=%1Freact", "tab=ranked"],
    // Whitespace controls are trimmed, not refused.
    ["tab=ranked&keyword=%09react%0A", "tab=ranked&keyword=react"],
    [`tab=ranked&families=mobile&keyword=${"a".repeat(101)}`, "tab=ranked&families=mobile"],
    ["tab=ranked&keyword=%20%20", "tab=ranked"],
    ["tab=ranked&families=mobile,backend", "tab=ranked&families=backend,mobile"],
    ["tab=ranked&keyword=%20react%20", "tab=ranked&keyword=react"],
    ["tab=bogus&keyword=react", "keyword=react"],
    // 8d.15 (WEB-16): a keyword that folds to empty (keywordFoldsToEmpty) is no keyword.
    ["tab=ranked&keyword=%E2%80%8B", "tab=ranked"],
    ["tab=ranked&keyword=%C2%AD", "tab=ranked"],
    ["tab=ranked&keyword=%CC%81", "tab=ranked"],
    ["tab=ranked&families=mobile&keyword=%E2%81%A0%E2%80%8B", "tab=ranked&families=mobile"],
    ["tab=ranked&keyword=%20%EF%BB%BF%20", "tab=ranked"],
    // Mixed visible and invisible characters is a real keyword; the server folds it.
    ["tab=ranked&keyword=re%E2%80%8Bact", "tab=ranked&keyword=re%E2%80%8Bact"],
    // A control character is still refused, invisible characters or not.
    ["tab=ranked&keyword=%E2%80%8B%00", "tab=ranked"],
    ["", ""],
  ])("canonicalises %s to %s", (input, output) => {
    expect(canonical(input)).toBe(output)
  })

  it("accepts a keyword of exactly 100 characters after trimming", () => {
    expect(read(`keyword=${encodeURIComponent(`  ${"a".repeat(100)}  `)}`).filter.keyword).toBe("a".repeat(100))
  })

  it("encodes the keyword and reads it back", () => {
    const search = postingsSearch({ tab: "all", filter: { families: [], keyword: "100% C++ & Go" } })
    expect(search).toBe("tab=all&keyword=100%25%20C%2B%2B%20%26%20Go")
    expect(read(search).filter.keyword).toBe("100% C++ & Go")
  })

  it("8d.15 never writes a keyword that folds to empty", () => {
    expect(postingsSearch({ tab: "ranked", filter: { families: [], keyword: "\u200B" } })).toBe("tab=ranked")
    expect(postingsSearch({ tab: null, filter: { families: ["mobile"], keyword: " \u00AD\u2060 " } })).toBe("families=mobile")
  })

  it("dedupes repeated family keys", () => {
    expect(read("families=backend,backend,mobile").filter.families).toEqual(["backend", "mobile"])
  })
})
