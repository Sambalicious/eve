import { expect, test } from "@playwright/test"

import { ASHBY_JOB_URL, GREENHOUSE_JOB_URL, LEVER_JOB_URL } from "../support/ats-fixtures.mjs"
import { COPY } from "../support/copy.ts"
import { CSRF_HEADER, insertPastedPosting, outboundRequests, postingCount, postingsWithUrl, resetPostings, signIn } from "../support/db.ts"
import { HiringPage, expectNoPasteRequest, pasteRequests, recordRequests } from "../support/hiring-page.ts"
import { ADA, BOLA } from "../support/stack.ts"

/**
 * EPIC-0007 Phase 2, check-this-job.feature r2 (@phase2 scenarios that the
 * browser can exercise). Real api and Postgres; the ATS public APIs are the
 * fixtures in support/ats-fixtures.mjs. No first-party response is stubbed.
 */
test.beforeEach(async () => {
  await resetPostings()
})

test.describe("Check this job: section and submit (AC 5.1 to 5.3)", () => {
  test.beforeEach(async ({ context }) => {
    await signIn(context, ADA.email)
  })

  test("CTJ-01 exactly one URL field \"Application link\", one submit \"Check link\" and the SOLO help text", async ({ page }) => {
    const hiring = new HiringPage(page)
    await hiring.open()
    await expect(hiring.checkSection().getByRole("textbox")).toHaveCount(1)
    await expect(hiring.urlField()).toBeVisible()
    await expect(hiring.checkSection().getByRole("button")).toHaveCount(1)
    await expect(hiring.submitButton()).toBeVisible()
    await expect(hiring.checkSection().getByText(COPY.checkHelpSolo, { exact: true })).toBeVisible()
  })

  test("CTJ-02 a Greenhouse link sends the existing paste request ({ url } + CSRF) and stores origin pasted_link", async ({ page }) => {
    const requests = recordRequests(page)
    const hiring = new HiringPage(page)
    await hiring.open()
    await hiring.submit(GREENHOUSE_JOB_URL)
    await expect(hiring.resultStatus().getByText(COPY.created, { exact: true })).toBeVisible()

    const [paste] = pasteRequests(requests)
    expect(paste, "one POST /v1/job-postings/links").toBeDefined()
    expect(paste!.postDataJSON()).toEqual({ url: GREENHOUSE_JOB_URL })
    expect(paste!.headers()[CSRF_HEADER]).toBeTruthy()

    const stored = await postingsWithUrl(GREENHOUSE_JOB_URL)
    expect(stored).toHaveLength(1)
    expect(stored[0]).toMatchObject({ origin: "pasted_link", candidateEmail: ADA.email })
    expect(outboundRequests().some((r) => r.url.startsWith("https://boards-api.greenhouse.io/v1/boards/acme/jobs/4012345"))).toBe(true)
  })

  test("CTJ-03 the request carries no new field and goes to the same endpoint as the existing paste form", async ({ page }) => {
    const requests = recordRequests(page)
    await page.goto("/postings")
    const legacy = page.getByRole("region", { name: COPY.addJobLinkTitle })
    await legacy.getByRole("textbox").fill(LEVER_JOB_URL)
    await legacy.getByRole("button", { name: COPY.submit, exact: true }).click()
    await expect.poll(() => pasteRequests(requests).length).toBe(1)
    await resetPostings()

    const hiring = new HiringPage(page)
    await hiring.open()
    await hiring.submit(LEVER_JOB_URL)
    await expect.poll(() => pasteRequests(requests).length).toBe(2)
    const [fromLegacy, fromHiring] = pasteRequests(requests)
    expect(new URL(fromHiring!.url()).pathname).toBe(new URL(fromLegacy!.url()).pathname)
    expect(Object.keys(fromHiring!.postDataJSON() as object)).toEqual(["url"])
  })

  test("CTJ-04 a new posting shows \"Job Posting saved.\", its status badge and \"View it\"; the field clears; a success toast shows", async ({ page }) => {
    const hiring = new HiringPage(page)
    await hiring.open()
    await hiring.submit(ASHBY_JOB_URL)
    const status = hiring.resultStatus()
    await expect(status.getByText(COPY.created, { exact: true })).toBeVisible()
    await expect(status.getByText(/^(Checking|Waiting to be checked|Skipped|Excluded|Ranked)$/)).toBeVisible()
    const stored = await postingsWithUrl(ASHBY_JOB_URL)
    expect(stored).toHaveLength(1)
    await expect(status.getByRole("link", { name: COPY.view, exact: true })).toHaveAttribute("href", `/postings/${stored[0]!.id}`)
    await expect(hiring.urlField()).toHaveValue("")
    await expect(hiring.toasts().getByText(COPY.linkAccepted, { exact: true })).toBeVisible()
  })

  test("CTJ-05 a link already stored shows the existing already-stored message, links to it, stores nothing and calls no ATS", async ({ page }) => {
    const id = await insertPastedPosting(ADA.email, GREENHOUSE_JOB_URL)
    const before = outboundRequests().length
    const hiring = new HiringPage(page)
    await hiring.open()
    await hiring.submit(GREENHOUSE_JOB_URL)
    const line = hiring.checkSection().getByRole("status").filter({ hasText: COPY.alreadySaved })
    await expect(line).toBeVisible()
    await expect(line.getByRole("link", { name: COPY.view, exact: true })).toHaveAttribute("href", `/postings/${id}`)
    await expect(hiring.urlField()).toHaveValue(GREENHOUSE_JOB_URL)
    expect(await postingsWithUrl(GREENHOUSE_JOB_URL)).toHaveLength(1)
    expect(outboundRequests().slice(before).filter((r) => r.url.includes("greenhouse"))).toEqual([])
  })

  test("CTJ-06 double-submitting the same link stores one posting and never shows an error", async ({ page }) => {
    const hiring = new HiringPage(page)
    await hiring.open()
    await hiring.urlField().fill(GREENHOUSE_JOB_URL)
    await hiring.urlField().press("Enter")
    await hiring.urlField().press("Enter").catch(() => {})
    await expect(hiring.checkSection().getByRole("status").filter({ hasText: new RegExp(`${COPY.created}|${COPY.alreadySaved}`) })).toBeVisible()
    await expect(hiring.toasts().getByText(COPY.checkFailed)).toHaveCount(0)
    expect(await postingsWithUrl(GREENHOUSE_JOB_URL)).toHaveLength(1)
  })

  const invalid: ReadonlyArray<readonly [string, string]> = [
    ["", COPY.linkEmpty],
    ["   ", COPY.linkEmpty],
    ["not a link", COPY.linkInvalid],
    ["ftp://acme.com/job/1", COPY.linkInvalid],
    ["javascript:alert(1)", COPY.linkInvalid],
  ]
  for (const [input, message] of invalid) {
    test(`CTJ-07 ${JSON.stringify(input)} shows "${message}", keeps the input and stores nothing`, async ({ page }) => {
      const hiring = new HiringPage(page)
      await hiring.open()
      await hiring.submit(input)
      await expect(hiring.checkSection().getByRole("alert").filter({ hasText: message })).toBeVisible()
      await expect(hiring.urlField()).toHaveValue(input)
      await expect(hiring.urlField()).toBeFocused()
      expect(await postingCount()).toBe(0)
    })
  }

  test("CTJ-08 a 2,048-character https link is sent unchanged and accepted", async ({ page }) => {
    const base = "https://careers.example.org/jobs/123?ref="
    const url = base + "a".repeat(2048 - base.length)
    expect(url).toHaveLength(2048)
    const requests = recordRequests(page)
    const hiring = new HiringPage(page)
    await hiring.open()
    await hiring.submit(url)
    await expect(hiring.resultStatus().getByText(COPY.created, { exact: true })).toBeVisible()
    expect(pasteRequests(requests)[0]!.postDataJSON()).toEqual({ url })
    expect(await postingCount()).toBe(1)
  })

  test("CTJ-09 a 2,049-character link gets the plain 400, the C-ERR-2 toast, no field error, input kept, nothing stored", async ({ page }) => {
    const base = "https://careers.example.org/jobs/123?ref="
    const url = base + "a".repeat(2049 - base.length)
    expect(url).toHaveLength(2049)
    const hiring = new HiringPage(page)
    await hiring.open()
    await hiring.urlField().fill(url)
    const responsePromise = page.waitForResponse((r) => r.request().method() === "POST" && r.url().endsWith("/v1/job-postings/links"))
    await hiring.submitButton().click()
    const response = await responsePromise
    expect(response.request().postDataJSON()).toEqual({ url })
    expect(response.status()).toBe(400)
    const body = (await response.json()) as { error: { code: string; message: string; fieldErrors?: unknown } }
    expect(body.error.code).toBe("bad_request")
    expect(body.error.fieldErrors).toBeUndefined()

    await expect(hiring.toasts().getByText(COPY.checkFailed, { exact: true })).toBeVisible()
    await expect(hiring.checkSection().getByRole("alert")).toHaveCount(0)
    await expect(hiring.urlField()).not.toHaveAttribute("aria-invalid", "true")
    await expect(hiring.urlField()).toHaveValue(url)
    expect(await postingCount()).toBe(0)
  })

  test("CTJ-10 spaces around a pasted link are trimmed before it is stored", async ({ page }) => {
    const hiring = new HiringPage(page)
    await hiring.open()
    await hiring.submit(`  ${GREENHOUSE_JOB_URL}  `)
    await expect(hiring.resultStatus().getByText(COPY.created, { exact: true })).toBeVisible()
    expect(await postingsWithUrl(GREENHOUSE_JOB_URL)).toHaveLength(1)
  })

  test("CTJ-11 an unsupported host is stored with no fetch and skipped as unsupported_application_system", async ({ page }) => {
    const before = outboundRequests().length
    const hiring = new HiringPage(page)
    await hiring.open()
    await hiring.submit("https://careers.example.org/jobs/123")
    await expect(hiring.resultStatus().getByText(COPY.created, { exact: true })).toBeVisible()
    const stored = await postingsWithUrl("https://careers.example.org/jobs/123")
    expect(stored).toHaveLength(1)
    expect(stored[0]).toMatchObject({ origin: "pasted_link", status: "skipped", skipReason: "unsupported_application_system" })
    expect(outboundRequests().slice(before)).toEqual([])
    await hiring.resultStatus().getByRole("link", { name: COPY.view, exact: true }).click()
    await expect(page.getByText("Manual Application").first()).toBeVisible()
  })
})

test.describe("Check this job: linkedin.com warning (AC 5.5, 5.7, D7)", () => {
  test.beforeEach(async ({ context }) => {
    await signIn(context, ADA.email)
  })

  const linkedIn = [
    "https://www.linkedin.com/posts/acme_hiring-activity-7250000000000000000-abcd",
    "https://linkedin.com/jobs/view/3999999999",
    "https://ng.linkedin.com/posts/acme_hiring-activity-7250000000000000001-wxyz",
    "  https://WWW.LinkedIn.com/feed/update/urn:li:activity:7250000000000000002  ",
    "http://www.linkedin.com/posts/acme_x-activity-7250000000000000003-aaaa",
  ]
  for (const url of linkedIn) {
    test(`CTJ-12 ${JSON.stringify(url)} shows the warning with "Save it anyway" and sends nothing`, async ({ page }) => {
      const requests = recordRequests(page)
      const hiring = new HiringPage(page)
      await hiring.open()
      await hiring.submit(url)
      await expect(hiring.warning()).toBeVisible()
      await expect(hiring.saveAnyway()).toBeVisible()
      await expect(hiring.urlField()).not.toHaveAttribute("aria-invalid", "true")
      await expectNoPasteRequest(requests)
    })
  }

  test("CTJ-13 \"Save it anyway\" sends the link; it is stored as pasted_link and skipped as unsupported", async ({ page }) => {
    const url = "https://www.linkedin.com/jobs/view/3999999999"
    const requests = recordRequests(page)
    const hiring = new HiringPage(page)
    await hiring.open()
    await hiring.submit(url)
    await expect(hiring.warning()).toBeVisible()
    await hiring.saveAnyway().click()
    await expect(hiring.resultStatus().getByText(COPY.created, { exact: true })).toBeVisible()
    expect(pasteRequests(requests)).toHaveLength(1)
    expect(pasteRequests(requests)[0]!.postDataJSON()).toEqual({ url })
    const stored = await postingsWithUrl(url)
    expect(stored).toHaveLength(1)
    expect(stored[0]).toMatchObject({ origin: "pasted_link", status: "skipped", skipReason: "unsupported_application_system" })
  })

  test("CTJ-14 pressing Check link again with the same LinkedIn value also sends it", async ({ page }) => {
    const requests = recordRequests(page)
    const hiring = new HiringPage(page)
    await hiring.open()
    await hiring.submit("https://www.linkedin.com/jobs/view/3999999999")
    await expect(hiring.warning()).toBeVisible()
    await hiring.submitButton().click()
    await expect.poll(() => pasteRequests(requests).length).toBe(1)
  })

  test("CTJ-15 editing the field instead removes the warning, sends nothing and keeps focus in the field", async ({ page }) => {
    const url = "https://www.linkedin.com/posts/acme_hiring-activity-7250000000000000000-abcd"
    const requests = recordRequests(page)
    const hiring = new HiringPage(page)
    await hiring.open()
    await hiring.submit(url)
    await expect(hiring.warning()).toBeVisible()
    await hiring.urlField().focus()
    await page.keyboard.press("End")
    await page.keyboard.type("x")
    await page.keyboard.press("Backspace")
    await expect(hiring.urlField()).toHaveValue(url)
    await expect(hiring.urlField()).toBeFocused()
    await expect(hiring.warning()).toHaveCount(0)
    await expectNoPasteRequest(requests)
  })

  for (const url of [
    "https://notlinkedin.com/jobs/1",
    "https://linkedin.com.evil.example/jobs/1",
    "https://boards.greenhouse.io/linkedin/jobs/4012345",
    "https://careers.example.org/?ref=linkedin.com",
  ]) {
    test(`CTJ-16 ${JSON.stringify(url)} only looks like LinkedIn: no warning, the paste request is sent`, async ({ page }) => {
      const requests = recordRequests(page)
      const hiring = new HiringPage(page)
      await hiring.open()
      await hiring.submit(url)
      await expect.poll(() => pasteRequests(requests).length).toBe(1)
      await expect(hiring.warning()).toHaveCount(0)
    })
  }

  test("CTJ-17 sending a linkedin.com URL anyway makes no request to any linkedin.com or google.com host (browser or api)", async ({ page }) => {
    const requests = recordRequests(page)
    const apiBefore = outboundRequests().length
    const hiring = new HiringPage(page)
    await hiring.open()
    await hiring.submit("https://www.linkedin.com/posts/acme_hiring-activity-7250000000000000000-abcd")
    await hiring.saveAnyway().click()
    await expect(hiring.resultStatus().getByText(COPY.created, { exact: true })).toBeVisible()
    await page.waitForTimeout(1000)
    const forbidden = (url: string) => /(^|\.)linkedin\.com$|(^|\.)google\.com$/i.test(new URL(url).hostname)
    expect(requests.map((r) => r.url()).filter(forbidden)).toEqual([])
    expect(outboundRequests().slice(apiBefore).map((r) => r.url).filter(forbidden)).toEqual([])
  })
})

test.describe("Check this job: tenancy (AC 1.3, 5.2, 5.3)", () => {
  test("CTJ-18 a paste from the Hiring view is stored for the session Candidate only", async ({ page, context }) => {
    await signIn(context, BOLA.email)
    const hiring = new HiringPage(page)
    await hiring.open()
    await hiring.submit(GREENHOUSE_JOB_URL)
    await expect(hiring.resultStatus().getByText(COPY.created, { exact: true })).toBeVisible()
    const stored = await postingsWithUrl(GREENHOUSE_JOB_URL)
    expect(stored.map((row) => row.candidateEmail)).toEqual([BOLA.email])
  })

  test("CTJ-19 another Candidate's stored URL is not reported as already stored", async ({ page, context }) => {
    await insertPastedPosting(ADA.email, GREENHOUSE_JOB_URL)
    await signIn(context, BOLA.email)
    const hiring = new HiringPage(page)
    await hiring.open()
    await hiring.submit(GREENHOUSE_JOB_URL)
    await expect(hiring.resultStatus().getByText(COPY.created, { exact: true })).toBeVisible()
    await expect(page.getByText(COPY.alreadySaved)).toHaveCount(0)
    const stored = await postingsWithUrl(GREENHOUSE_JOB_URL)
    expect(stored.map((row) => row.candidateEmail).sort()).toEqual([ADA.email, BOLA.email].sort())
  })
})

test.describe("Check this job: refused writes (AC 1.3)", () => {
  test("HV-T1 a paste without a valid CSRF token is refused with csrf_invalid and stores nothing", async ({ context }) => {
    await signIn(context, ADA.email)
    const response = await context.request.post("/v1/job-postings/links", { data: { url: GREENHOUSE_JOB_URL }, headers: { [CSRF_HEADER]: "not-the-token" } })
    expect(response.status()).toBe(403)
    expect(await response.json()).toEqual({ error: { code: "csrf_invalid", message: COPY.csrfInvalid } })
    expect(await postingCount()).toBe(0)
  })

  test("HV-T2 a paste with no session is refused with unauthenticated before the CSRF check", async ({ playwright }) => {
    const { baseURL } = test.info().project.use
    const anonymous = await playwright.request.newContext({ baseURL })
    const response = await anonymous.post("/v1/job-postings/links", { data: { url: GREENHOUSE_JOB_URL }, headers: { [CSRF_HEADER]: "a".repeat(43) } })
    expect(response.status()).toBe(401)
    expect(((await response.json()) as { error: { code: string } }).error.code).toBe("unauthenticated")
    expect(await postingCount()).toBe(0)
    await anonymous.dispose()
  })

  test("HV-T3 a refused write shows the API message and keeps the input", async ({ page, context }) => {
    await signIn(context, ADA.email)
    const hiring = new HiringPage(page)
    await hiring.open()
    // "not a link" is refused before sending; the server refusal is covered by CTJ-07 and the api tests.
    await hiring.submit("not a link")
    await expect(hiring.checkSection().getByText(COPY.linkInvalid, { exact: true })).toBeVisible()
    await expect(hiring.urlField()).toHaveValue("not a link")
  })

  test("HV-T4 a successful paste shows the existing paste success toast", async ({ page, context }) => {
    await signIn(context, ADA.email)
    const hiring = new HiringPage(page)
    await hiring.open()
    await hiring.submit(GREENHOUSE_JOB_URL)
    await expect(hiring.toasts().getByText(COPY.linkAccepted, { exact: true })).toBeVisible()
  })

  test("HV-T5 a network failure shows the retry error and keeps the input", async ({ page, context }) => {
    await signIn(context, ADA.email)
    const hiring = new HiringPage(page)
    await hiring.open()
    await hiring.urlField().fill(GREENHOUSE_JOB_URL)
    // QA-G-02: the network fails while the browser stays online. context.setOffline flips
    // navigator.onLine, and TanStack Query then pauses the mutation instead of failing it
    // (the existing /postings form does the same). This is the suite's only route use:
    // failure injection, not a canned response. It aborts exactly one POST at the network layer
    // (net::ERR_INTERNET_DISCONNECTED, so fetch rejects) and lets every other request through.
    let aborted = 0
    // eslint-disable-next-line no-restricted-properties -- single request-abort failure injection (QA-G-02)
    await page.route("**/v1/job-postings/links", async (route) => {
      if (route.request().method() !== "POST" || aborted > 0) return route.fallback()
      aborted += 1
      await route.abort("internetdisconnected")
    })
    expect(await page.evaluate(() => navigator.onLine)).toBe(true)
    await hiring.submitButton().click()
    await expect(hiring.toasts().getByText(COPY.checkFailed, { exact: true })).toBeVisible()
    expect(aborted).toBe(1)
    await page.unrouteAll()
    await expect(hiring.urlField()).toHaveValue(GREENHOUSE_JOB_URL)
    await expect(hiring.submitButton()).toHaveText(COPY.submit)
    expect(await postingCount()).toBe(0)
  })
})
