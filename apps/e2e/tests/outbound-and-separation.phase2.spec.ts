import { expect, test } from "@playwright/test"

import { GREENHOUSE_JOB_URL } from "../support/ats-fixtures.mjs"
import { COPY } from "../support/copy.ts"
import { outboundRequests, postingsWithUrl, resetPostings, signIn } from "../support/db.ts"
import { HiringPage, isForbiddenHost, pasteRequests, recordRequests } from "../support/hiring-page.ts"
import { ADA } from "../support/stack.ts"

/**
 * EPIC-0007 Phase 2, outbound-and-separation.feature r2: the Phase 2 rows of the
 * outbound host audit (AC 10.3), the unchanged existing paste form (AC 10.4)
 * and the fixtures-only rule (AC 10.5). Browser requests are recorded with
 * page.on("request"); api requests by support/outbound-stub.mjs.
 */
const hosts = (urls: readonly string[]) => [...new Set(urls.map((url) => new URL(url).hostname))].sort()

test.beforeEach(async ({ context }) => {
  await resetPostings()
  await signIn(context, ADA.email)
})

test("OUT-01 loading the Hiring view makes no outbound request from the api and none from the browser to linkedin.com or google.com", async ({ page }) => {
  const browserRequests = recordRequests(page)
  const before = outboundRequests().length
  const hiring = new HiringPage(page)
  await hiring.open()
  await expect(hiring.checkSection()).toBeVisible()
  await page.waitForLoadState("networkidle")
  expect(outboundRequests().slice(before)).toEqual([])
  expect(browserRequests.map((r) => r.url()).filter(isForbiddenHost)).toEqual([])
})

test("OUT-02 pasting a Greenhouse link reaches the Greenhouse public API only", async ({ page }) => {
  const browserRequests = recordRequests(page)
  const before = outboundRequests().length
  const hiring = new HiringPage(page)
  await hiring.open()
  await hiring.submit(GREENHOUSE_JOB_URL)
  await expect(hiring.resultStatus().getByText(COPY.created, { exact: true })).toBeVisible()
  await page.waitForTimeout(1000)
  expect(hosts(outboundRequests().slice(before).map((r) => r.url))).toEqual(["boards-api.greenhouse.io"])
  expect(browserRequests.map((r) => r.url()).filter(isForbiddenHost)).toEqual([])
})

test("OUT-03 pasting a linkedin.com URL anyway reaches no host", async ({ page }) => {
  const browserRequests = recordRequests(page)
  const before = outboundRequests().length
  const hiring = new HiringPage(page)
  await hiring.open()
  await hiring.submit("https://www.linkedin.com/jobs/view/3999999999")
  await hiring.saveAnyway().click()
  await expect(hiring.resultStatus().getByText(COPY.created, { exact: true })).toBeVisible()
  await page.waitForTimeout(1000)
  expect(outboundRequests().slice(before)).toEqual([])
  expect(browserRequests.map((r) => r.url()).filter(isForbiddenHost)).toEqual([])
})

test("OUT-04 pasting an unsupported host reaches no host", async ({ page }) => {
  const before = outboundRequests().length
  const hiring = new HiringPage(page)
  await hiring.open()
  await hiring.submit("https://careers.example.org/jobs/123")
  await expect(hiring.resultStatus().getByText(COPY.created, { exact: true })).toBeVisible()
  await page.waitForTimeout(1000)
  expect(outboundRequests().slice(before)).toEqual([])
})

test("OUT-05 the existing paste form on /postings behaves as before: same request, same stored posting, same messages", async ({ page }) => {
  const requests = recordRequests(page)
  await page.goto("/postings")
  const legacy = page.getByRole("region", { name: COPY.addJobLinkTitle })
  await legacy.getByRole("textbox").fill(GREENHOUSE_JOB_URL)
  await legacy.getByRole("button", { name: COPY.submit, exact: true }).click()
  await expect(page.getByRole("region", { name: "Messages" }).getByText(COPY.linkAccepted, { exact: true })).toBeVisible()
  expect(pasteRequests(requests).map((r) => r.postDataJSON())).toEqual([{ url: GREENHOUSE_JOB_URL }])
  const stored = await postingsWithUrl(GREENHOUSE_JOB_URL)
  expect(stored).toHaveLength(1)
  expect(stored[0]).toMatchObject({ origin: "pasted_link", candidateEmail: ADA.email })
  // The Hiring view's own copy never appears in the existing form.
  await expect(legacy.getByText(COPY.created, { exact: true })).toHaveCount(0)
  await expect(legacy.getByText(COPY.checkHelpSolo, { exact: true })).toHaveCount(0)
})

test("OUT-06 the whole Phase 2 run reached no live host: every api outbound request was a fixture host", async () => {
  // Runs last in this file; the log covers every earlier test in the run.
  const allowed = new Set(["boards-api.greenhouse.io", "api.lever.co", "api.ashbyhq.com"])
  expect(hosts(outboundRequests().map((r) => r.url)).filter((host) => !allowed.has(host))).toEqual([])
})
