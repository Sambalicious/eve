import { describe, expect, it } from "vitest"

import { checkPastedLink, isWebUrl } from "./application-url.js"

describe("only http(s) URLs are accepted (SEC-301)", () => {
  it.each(["data:text/html,x", "javascript:alert(1)", "JAVASCRIPT:alert(1)", " file:///etc/passwd", "ftp://x/1", "mailto:a@b.c", "not a url"])(
    "%s is refused",
    (url) => {
      expect(isWebUrl(url)).toBe(false)
    }
  )

  it.each(["https://jobs.lever.co/a/b", "http://example.com/x"])("%s is accepted", (url) => {
    expect(isWebUrl(url)).toBe(true)
  })

  it("a pasted data: link is refused as invalid", () => {
    expect(checkPastedLink("data:text/html,x")).toEqual({ ok: false, code: "job_link_invalid" })
  })
})
