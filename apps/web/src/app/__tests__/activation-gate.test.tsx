import { screen, waitFor, within } from "@testing-library/react"
import { describe, expect, it } from "vitest"

import { awaitingSample, rankedPosting, submission, submissionStatus } from "@/shared/testing"
import { findToast } from "./career-setup-helpers"
import { entry, openSubmission } from "./submission-helpers"

const C_GATE_1 =
  "Automatic submission stays off until you approve your Career Profile, mark existing applications complete, and approve 5 sample Applications."

const approvedSample = (counts: boolean, o = {}) =>
  submission({ kind: "sample", state: counts ? "confirmed" : "blocked", blockedReason: counts ? null : "login", sample: { state: "approved", rejectReason: null, counts }, ...o })

describe("Activation Gate (/activation)", () => {
  it("opens from the nav: gate card with the count, C-GATE-1, C-GATE-5 and the requirement rows", async () => {
    const { user, currentPath } = openSubmission("/dashboard", [entry(awaitingSample(), { roleTitle: "Sample one" })], {
      status: submissionStatus({ countingSamples: 2 }),
    })
    await user.click(await screen.findByRole("link", { name: "Activation Gate" }))
    expect(currentPath()).toBe("/activation")
    expect(await screen.findByRole("heading", { level: 2, name: "2 of 5 samples approved" })).toBeVisible()
    expect(screen.getByText(C_GATE_1)).toBeVisible()
    expect(
      screen.getByText("Only approved samples that reach a Confirmed or Uncertain Submission count. A sample that ends ineligible, duplicate or blocked doesn't count toward the 5.")
    ).toBeVisible()
    expect(screen.getByRole("progressbar")).toHaveAttribute("aria-valuenow", "2")
    expect(screen.getByText("Career Profile approved")).toBeVisible()
    expect(screen.getByText("5 samples approved")).toBeVisible()
  })

  it("lists samples in three tabs with counts; approved rows that didn't count show the badge and C-SAMPLE-10", async () => {
    const { user } = openSubmission(
      "/activation",
      [
        entry(awaitingSample(), { roleTitle: "Awaiting one", requisitionId: "R-1042" }),
        entry(approvedSample(true), { roleTitle: "Counted one" }),
        entry(approvedSample(false), { roleTitle: "Blocked one" }),
        entry(submission({ kind: "sample", sample: { state: "rejected", rejectReason: "Cover letter overstates team size", counts: false } }), { roleTitle: "Rejected one" }),
      ],
      { status: submissionStatus({ countingSamples: 1 }) }
    )

    expect(await screen.findByRole("tab", { name: "Awaiting review (1)" })).toBeVisible()
    expect(screen.getByRole("link", { name: "Review sample, Awaiting one at Acme Payments" })).toHaveAttribute("href", expect.stringMatching(/^\/activation\//))
    await user.click(screen.getByRole("tab", { name: "Approved (2)" }))
    const panel = screen.getByRole("tabpanel")
    expect(within(panel).getAllByText("Doesn't count")).toHaveLength(1)
    expect(panel).toHaveTextContent("This sample doesn't count toward the 5 because it wasn't submitted. 1 of 5 samples approved.")
    await user.click(screen.getByRole("tab", { name: "Rejected (1)" }))
    expect(screen.getByRole("tabpanel")).toHaveTextContent("Reason: Cover letter overstates team size")
  })

  it("a sample marked not submitted shows 'Doesn't count' with C-SAMPLE-12", async () => {
    const { user } = openSubmission("/activation?tab=approved", [
      entry(submission({ kind: "sample", state: "not_submitted", sample: { state: "approved", rejectReason: null, counts: false } }), {
        roleTitle: "Marked one",
        updatedAt: "2026-10-20T09:00:00.000Z",
      }),
    ])
    void user
    const panel = await screen.findByRole("tabpanel")
    await waitFor(() => expect(panel).toHaveTextContent("You marked this sample not submitted on 20 Oct 2026, so it no longer counts toward the 5."))
    expect(within(panel).getByText("Not submitted")).toBeVisible()
  })

  it.each([
    [{ countingSamples: 4 }, "Automatic submission can't be turned on yet. Still needed: approve 1 more sample Application."],
    [{ countingSamples: 3 }, "Automatic submission can't be turned on yet. Still needed: approve 2 more sample Applications."],
    [{ countingSamples: 5, existingApplicationsCompletedAt: null }, "Automatic submission can't be turned on yet. Still needed: mark existing applications complete."],
    [{ countingSamples: 5, careerProfileApproved: false }, "Automatic submission can't be turned on yet. Still needed: approve your Career Profile."],
    [
      { countingSamples: 0, careerProfileApproved: false, existingApplicationsCompletedAt: null },
      "Automatic submission can't be turned on yet. Still needed: approve your Career Profile, mark existing applications complete and approve 5 more sample Applications.",
    ],
  ])("turning on with requirements unmet shows C-GATE-3 (%o), focused, and sends nothing", async (status, message) => {
    const { user, api } = openSubmission("/activation", [], { status: submissionStatus(status) })
    const button = await screen.findByRole("button", { name: "Turn on automatic submission" })
    expect(button).toHaveAttribute("aria-disabled", "true")
    await user.click(button)
    const alert = await screen.findByRole("alert")
    expect(alert).toHaveTextContent(message)
    expect(alert).toHaveFocus()
    expect(api.requests.some((r) => r.path === "/v1/submission/automatic")).toBe(false)
  })

  it("after the gate passed: C-GATE-2 with the WAT time, then C-CONFIRM-4 turns automatic submission on", async () => {
    const { user, api } = openSubmission("/activation", [], { status: submissionStatus({ countingSamples: 5, gatePassedAt: "2026-10-21T13:30:00.000Z" }) })
    expect(await screen.findByText("Activation Gate passed on 21 Oct 2026, 14:30 WAT. You can turn on automatic submission.")).toBeVisible()
    await user.click(screen.getByRole("button", { name: "Turn on automatic submission" }))
    const dialog = await screen.findByRole("alertdialog", { name: "Turn on automatic submission?" })
    expect(dialog).toHaveTextContent(
      "The assistant will submit up to 5 Applications a day to eligible, strong-Match Job Postings without asking you first. You can pause it any time."
    )
    await user.click(within(dialog).getByRole("button", { name: "Turn on" }))
    expect(await screen.findByText("Automatic submission is on")).toBeVisible()
    expect(api.state.status.automaticEnabled).toBe(true)
  })

  it("empty: C-EMPTY-1, with Go to Career Profile only while unapproved", async () => {
    openSubmission("/activation", [], { status: submissionStatus({ countingSamples: 0, careerProfileApproved: false }) })
    expect(await screen.findByText("No samples yet")).toBeVisible()
    expect(screen.getByRole("link", { name: "Go to Career Profile" })).toHaveAttribute("href", "/profile")
  })
})

describe("Sample review (/activation/:applicationId)", () => {
  function openSample(sample = awaitingSample(), status = submissionStatus({ countingSamples: 2 })) {
    const posting = rankedPosting()
    const app = entry(sample, { jobPostingId: posting.id, company: "Acme Payments", requisitionId: "R-1042" })
    const opened = openSubmission(`/activation/${app.app.id}`, [app], { status }, { postings: [posting] })
    return { ...opened, app }
  }

  it("shows the Job Posting header, Eligibility, Match, both documents and the form answers section", async () => {
    openSample()
    expect(await screen.findByRole("heading", { level: 1, name: "Senior Frontend Engineer at Acme Payments" })).toBeVisible()
    expect(screen.getByText("R-1042")).toBeVisible()
    expect(screen.getByText("Career Profile version 1")).toBeVisible()
    expect(await screen.findByText("Application System")).toBeVisible()
    expect(screen.getByRole("tab", { name: "Resume" })).toBeVisible()
    expect(screen.getByRole("tab", { name: "Cover letter" })).toBeVisible()
    expect(screen.getByRole("heading", { name: "Form answers" })).toBeVisible()
    expect(await screen.findByRole("heading", { name: /Eligibility/ })).toBeVisible()
    expect(screen.getByRole("button", { name: "Approve and submit" })).toBeVisible()
    expect(screen.getByRole("button", { name: "Reject" })).toBeVisible()
  })

  it("approve: C-CONFIRM-3, then C-SAMPLE-1 replaces the action bar and the count rises", async () => {
    const { user, api } = openSample()
    await user.click(await screen.findByRole("button", { name: "Approve and submit" }))
    const dialog = await screen.findByRole("alertdialog", { name: "Approve and submit this Application?" })
    expect(dialog).toHaveTextContent("This sends the Application to Acme Payments now, with the documents and answers shown. It doesn't count toward the daily cap.")
    await user.click(within(dialog).getByRole("button", { name: "Approve and submit" }))
    expect(await screen.findByText("Submitted to Acme Payments. Confirmed by Confirmation page. 3 of 5 samples approved.")).toBeVisible()
    expect(screen.queryByRole("button", { name: "Approve and submit" })).not.toBeInTheDocument()
    expect(api.requests.filter((r) => r.path.endsWith("/sample/approve"))).toHaveLength(1)
  })

  it.each([
    ["uncertain", { state: "uncertain", submittedAt: "2026-10-20T09:15:00.000Z" }, "The form was submitted but no confirmation was seen. It's now an Uncertain Submission and won't be retried.", "This counts toward the 5. 3 of 5 samples approved.", "Resolve it"],
    ["uncertain", { state: "uncertain", captchaAfterSubmit: true, submittedAt: "2026-10-20T09:15:00.000Z" }, "The form was submitted, then a CAPTCHA appeared, so no confirmation was seen. It's now an Uncertain Submission and won't be retried.", "This counts toward the 5. 3 of 5 samples approved.", "Resolve it"],
    ["duplicate", { state: "not_submitted" }, "Not submitted. You already have an Application or existing application for requisition R-1042.", "This sample doesn't count toward the 5 because it wasn't submitted. 2 of 5 samples approved.", null],
    ["blocked", { state: "blocked", blockedReason: "missing_approved_answer", blockedDetail: "x" }, "Not submitted. It's now a Blocked Application: Missing Approved Answer.", "This sample doesn't count toward the 5 because it wasn't submitted. 2 of 5 samples approved.", "Open Blocked Application"],
    ["blocked", { state: "blocked", blockedReason: "automation_incomplete" }, "Not submitted. It's now a Blocked Application: Automation couldn't complete the form.", "This sample doesn't count toward the 5 because it wasn't submitted. 2 of 5 samples approved.", "Open Blocked Application"],
  ] as const)("result %s shows its line, count line and link", async (result, after, line, countLine, link) => {
    const { user, api } = openSample()
    api.state.nextSampleResult = () => ({ result, submission: after })
    await user.click(await screen.findByRole("button", { name: "Approve and submit" }))
    await user.click(within(await screen.findByRole("alertdialog")).getByRole("button", { name: "Approve and submit" }))
    expect(await screen.findByText(line)).toBeVisible()
    expect(screen.getByText(countLine)).toBeVisible()
    if (link) expect(screen.getByRole("link", { name: link })).toBeVisible()
  })

  it("a second approval shows C-SAMPLE-6 and submits nothing more", async () => {
    const { user, api, app } = openSample()
    await user.click(await screen.findByRole("button", { name: "Approve and submit" }))
    // A second tab approved it first.
    api.state.submissions[app.app.id] = { ...api.state.submissions[app.app.id], state: "confirmed", sample: { state: "approved", rejectReason: null, counts: true } }
    await user.click(within(await screen.findByRole("alertdialog")).getByRole("button", { name: "Approve and submit" }))
    expect(await screen.findByText("This sample was already approved. It was submitted once.")).toBeVisible()
  })

  it("reject needs a reason (C-VAL-SAMPLE-1), then rejects with C-SAMPLE-7 and stores the reason", async () => {
    const { user, api, app } = openSample()
    await user.click(await screen.findByRole("button", { name: "Reject" }))
    const dialog = await screen.findByRole("alertdialog", { name: "Reject this sample?" })
    await user.click(within(dialog).getByRole("button", { name: "Reject sample" }))
    expect(within(dialog).getByText("Enter a reason for rejecting this sample.")).toBeVisible()
    expect(api.state.submissions[app.app.id].sample?.state).toBe("awaiting_review")

    await user.type(within(dialog).getByRole("textbox", { name: /Why are you rejecting this sample\?/ }), "Cover letter overstates team size")
    await user.click(within(dialog).getByRole("button", { name: "Reject sample" }))
    expect(await findToast("Sample rejected. It wasn't submitted and doesn't count toward the 5.")).toBeVisible()
    expect(api.state.submissions[app.app.id].sample).toMatchObject({ state: "rejected", rejectReason: "Cover letter overstates team size" })
    expect(await screen.findByText("Cover letter overstates team size")).toBeVisible()
    expect(screen.queryByRole("button", { name: "Approve and submit" })).not.toBeInTheDocument()
  })
})
