import { it, expect } from "vitest"
import { verifyTechnologies } from "/Users/sambalicious/Desktop/codes/job-assistant/apps/api/src/discovery/technology-extraction.js"
it("perf probe: 40 items each quoting '.' on a 200k-char posting with many periods", () => {
  const posting = "We use React. ".repeat(15000) // ~210k chars, 15000 periods
  const items = Array.from({ length: 40 }, () => ({ name: "Nonexistent", quote: "." }))
  const t = performance.now()
  const r = verifyTechnologies(items, posting)
  const ms = performance.now() - t
  console.log("PERF_MS", Math.round(ms), "dropped", r.droppedCount)
  expect(r.technologies).toEqual([])
}, 600000)
it("perf probe: 30k-char posting (the prompt limit)", () => {
  const posting = "We use React. ".repeat(2143)
  const items = Array.from({ length: 40 }, () => ({ name: "Nonexistent", quote: "." }))
  const t = performance.now()
  verifyTechnologies(items, posting)
  console.log("PERF30K_MS", Math.round(performance.now() - t))
}, 600000)
