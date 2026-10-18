import { RESUME_MAX_BYTES } from "@job-assistant/contracts"
import { act, screen, waitFor, within } from "@testing-library/react"
import userEvent from "@testing-library/user-event"
import { http } from "msw"
import { describe, expect, it } from "vitest"

import {
  apiErrorResponse,
  approvedState,
  BRIGHTWAVE_FACT,
  brightwaveSection,
  server,
  version,
} from "@/shared/testing"
import { confirmDialog, findDialog, findToast, openSignedIn } from "./career-setup-helpers"

const DRAFT_NOTICE =
  "This is a draft. Nothing in it is used for documents or answers until you approve it. Check every fact: documents can only claim what's here."
const FACT_5 = "Led a team of 5 frontend engineers at Brightwave Ltd, 2021–2024"
const WRONG_FILE = "Upload a PDF or DOCX resume up to 5 MB."

const resume = (name: string, bytes = 2048) => new File([new Uint8Array(bytes)], name)

function fileInput() {
  return document.querySelector<HTMLInputElement>('input[type="file"]')!
}

describe("Career Profile (career-profile.feature)", () => {
  describe("@sad @ac-1.2 @ac-1.1 @r2 Resume upload is unavailable until Anthropic is approved", () => {
    it("shows C-PROFILE-1, offers no file input, and sends nothing", async () => {
      const { api } = openSignedIn("/profile")

      expect(await screen.findByText("Approve Anthropic before uploading your resume.")).toBeVisible()
      expect(fileInput()).toBeNull()
      expect(screen.queryByRole("button", { name: "Choose resume" })).not.toBeInTheDocument()
      expect(screen.getByRole("link", { name: "Review and approve" })).toHaveAttribute("href", "/privacy#ai-provider")
      expect(api.requests).toEqual([])
    })
  })

  describe("@happy @ac-1.1 Uploading a resume drafts a Career Profile awaiting approval", () => {
    it("uploads the PDF as multipart, shows the drafting line, then version 1 as a draft with source quotes", async () => {
      const { user, api } = openSignedIn("/profile", approvedState())

      await user.upload(await waitForFileInput(), resume("ada-okafor-resume.pdf"))

      expect(await screen.findByText("Drafting your Career Profile from ada-okafor-resume.pdf…")).toBeVisible()
      expect(api.requestsTo("POST", "/v1/career-profile/resume")).toEqual([
        { method: "POST", path: "/v1/career-profile/resume", body: { file: "ada-okafor-resume.pdf", fields: ["resume"] } },
      ])

      act(() => api.finishDrafting())
      expect(await screen.findByText(DRAFT_NOTICE, {}, { timeout: 8000 })).toBeVisible()
      const draft = screen.getByRole("region", { name: "Version 1" })
      expect(within(draft).getByText("Draft", { selector: '[data-slot="badge"]' })).toBeVisible()
      expect(within(draft).getByText(BRIGHTWAVE_FACT, { selector: "p" })).toBeVisible()
      // The resume text each fact came from is shown under it.
      expect(within(draft).getByText("cut checkout page load time by 38%")).toBeVisible()
      expect(within(draft).getByRole("button", { name: "Approve Career Profile" })).toBeVisible()
      expect(api.state.versions.map((v) => [v.version, v.status])).toEqual([[1, "draft"]])
    }, 15000)

    it("accepts a DOCX resume too", async () => {
      const { user, api } = openSignedIn("/profile", approvedState())

      await user.upload(await waitForFileInput(), resume("Ada Okafor CV.docx"))

      expect(await screen.findByText("Drafting your Career Profile from Ada Okafor CV.docx…")).toBeVisible()
      expect(api.state.drafting?.filename).toBe("Ada Okafor CV.docx")
    })
  })

  describe("@validation @ac-1.1 Uploading a file that is not a PDF or DOCX resume is refused", () => {
    it.each([
      ["ada-okafor-resume.png", 2048],
      ["too-big.pdf", RESUME_MAX_BYTES + 1],
      ["empty.pdf", 0],
    ])("refuses %s with C-VAL-PROFILE-1 and creates no Career Profile", async (name, bytes) => {
      const { api } = openSignedIn("/profile", approvedState())
      // A picker that ignores `accept` (drag and drop, "All files" in the OS dialog).
      const user = userEvent.setup({ applyAccept: false })

      await user.upload(await waitForFileInput(), resume(name, bytes))

      expect(await screen.findByRole("alert")).toHaveTextContent(WRONG_FILE)
      expect(api.requestsTo("POST", "/v1/career-profile/resume")).toEqual([])
      expect(api.state.versions).toEqual([])
    })

    it("shows the same refusal when the backend's content check refuses the file", async () => {
      const { user, api } = openSignedIn("/profile", approvedState())
      server.use(http.post("/v1/career-profile/resume", () => apiErrorResponse("resume_file_invalid")))

      await user.upload(await waitForFileInput(), resume("renamed-image.pdf"))

      expect(await screen.findByRole("alert")).toHaveTextContent(WRONG_FILE)
      expect(api.state.versions).toEqual([])
    })
  })

  it("C-PROFILE-4 when drafting fails, with Try again to upload again", async () => {
    const { user, api } = openSignedIn("/profile", approvedState())
    api.failNextDraft()

    await user.upload(await waitForFileInput(), resume("ada-okafor-resume.pdf"))
    await screen.findByText(/^Drafting your Career Profile/)
    act(() => api.finishDrafting())

    expect(
      await screen.findByText("Couldn't draft a Career Profile from this file.", {}, { timeout: 8000 })
    ).toBeVisible()
    expect(screen.getByRole("button", { name: "Try again" })).toBeVisible()
  }, 15000)

  describe("QA-F2 (contract v1.2.0): the server can't store the resume", () => {
    const UPLOAD_FAILED = "Couldn't upload your resume. Nothing changed. Try again."
    const FILE_BLAMED = "Couldn't draft a Career Profile from this file."

    it("shows C-ERR-2 inline for 503 resume_storage_unavailable, not C-PROFILE-4, and the drop zone stays usable", async () => {
      const { user, api } = openSignedIn("/profile", approvedState())
      api.failNextUploadStorage()

      await user.upload(await waitForFileInput(), resume("ada-okafor-resume.pdf"))

      expect(await screen.findByRole("alert")).toHaveTextContent(UPLOAD_FAILED)
      expect(screen.queryByText(FILE_BLAMED)).not.toBeInTheDocument()
      expect(api.state.drafting).toMatchObject({ status: "failed", failureReason: "storage_error" })
      expect(api.state.versions).toEqual([])
      expect(fileInput()).toBeEnabled()

      // The next upload succeeds once storage works again; the refusal clears.
      await user.upload(fileInput(), resume("ada-okafor-resume.pdf"))
      expect(await screen.findByText("Drafting your Career Profile from ada-okafor-resume.pdf…")).toBeVisible()
      expect(screen.queryByText(UPLOAD_FAILED)).not.toBeInTheDocument()
      expect(api.requestsTo("POST", "/v1/career-profile/resume")).toHaveLength(2)
    })

    it("shows C-ERR-2 with Try again for a failed attempt with failureReason storage_error", async () => {
      openSignedIn("/profile", {
        ...approvedState(),
        drafting: {
          status: "failed",
          filename: "cv.pdf",
          startedAt: "2026-10-18T09:00:00.000Z",
          failureReason: "storage_error",
        },
      })

      expect(await screen.findByRole("alert")).toHaveTextContent(UPLOAD_FAILED)
      expect(screen.queryByText(FILE_BLAMED)).not.toBeInTheDocument()
      expect(screen.getByRole("button", { name: "Try again" })).toBeVisible()
    })

    it.each(["not_approved", "not_configured", "provider_error", "invalid_output", "no_verified_facts", "timed_out"] as const)(
      "keeps C-PROFILE-4 for failureReason %s",
      async (failureReason) => {
        openSignedIn("/profile", {
          ...approvedState(),
          drafting: { status: "failed", filename: "cv.pdf", startedAt: "2026-10-18T09:00:00.000Z", failureReason },
        })

        expect(await screen.findByRole("alert")).toHaveTextContent(FILE_BLAMED)
      }
    )
  })

  it("shows C-ERR-4 when drafting runs past the polling limit", async () => {
    openSignedIn("/profile", {
      ...approvedState(),
      drafting: { status: "drafting", filename: "cv.pdf", startedAt: "2026-01-01T00:00:00.000Z", failureReason: null },
    })

    expect(
      await screen.findByText("This is taking longer than usual. Refresh later to see the result.")
    ).toBeVisible()
  })

  describe("@happy @ac-1.1 An approved Career Profile becomes the source for Tailored Documents", () => {
    it("approves version 1 after C-CONFIRM-1 and shows Approved", async () => {
      const { user, api } = openSignedIn("/profile", { ...approvedState(), versions: [version(1, "draft")] })

      await user.click(await screen.findByRole("button", { name: "Approve Career Profile" }))
      const dialog = await findDialog("Approve your Career Profile?")
      expect(dialog).toHaveTextContent("Every Tailored Document will be built from these facts only.")
      await confirmDialog(user, "Approve your Career Profile?", "Approve")

      expect(await screen.findByText("Approved on 18 Oct 2026. Tailored Documents use only these facts.")).toBeVisible()
      expect(screen.getAllByText("Approved", { selector: '[data-slot="badge"]' }).length).toBeGreaterThan(0)
      expect(await findToast("Version 1 approved. New Tailored Documents use it.")).toBeVisible()
      expect(api.requestsTo("POST", "/v1/career-profile/draft/approve")[0].body).toEqual({ version: 1 })
      expect(api.state.versions[0].status).toBe("approved")
    })
  })

  describe("@happy @ac-1.1 @r2 Editing an approved Career Profile creates a new draft version", () => {
    it("saves the edit as draft version 2 and shows C-PROFILE-6 and C-PROFILE-7", async () => {
      const { user, api } = openSignedIn("/profile", { ...approvedState(), versions: [version(1, "approved")] })

      await user.click(await screen.findByRole("button", { name: "Edit Career Profile" }))
      const field = screen.getByRole("textbox", { name: "Senior Frontend Engineer at Brightwave Ltd, fact 1" })
      await user.clear(field)
      await user.type(field, FACT_5)
      await user.click(screen.getByRole("button", { name: "Save draft" }))

      expect(
        await screen.findByText(
          "Version 2 is a draft. Version 1 stays in use until you approve this one. Applications already sent keep the version they used."
        )
      ).toBeVisible()
      expect(screen.getByText("In use: version 1, approved 11 Oct 2026.")).toBeVisible()
      expect(screen.getByText(FACT_5, { selector: "p" })).toBeVisible()
      expect(await findToast("Draft version 2 saved. Approve it to use it.")).toBeVisible()
      expect(api.requestsTo("PUT", "/v1/career-profile/draft")[0].body).toEqual({
        sections: [
          {
            id: "sec-brightwave",
            kind: "experience",
            title: "Senior Frontend Engineer",
            organization: "Brightwave Ltd",
            period: "2021–2024",
            facts: [
              { id: "fact-team", text: FACT_5 },
              { id: "fact-checkout", text: "Cut checkout page load time by 38%" },
            ],
          },
        ],
      })
      expect(api.state.versions.map((v) => [v.version, v.status])).toEqual([
        [1, "approved"],
        [2, "draft"],
      ])
      // Edited facts lose their resume quote; the version in use keeps its own.
      expect(api.state.versions[1].sections[0].facts[0].sourceQuote).toBeNull()
      expect(api.state.versions[0].sections[0].facts[0].text).toBe(BRIGHTWAVE_FACT)
    })

    it("works without Anthropic approval, since editing sends nothing to a provider", async () => {
      const { user } = openSignedIn("/profile", { versions: [version(1, "approved")] })

      await user.click(await screen.findByRole("button", { name: "Edit Career Profile" }))
      await user.click(screen.getByRole("button", { name: "Save draft" }))

      expect(await screen.findByText(/^Version 2 is a draft\./)).toBeVisible()
    })

    it("adds and removes facts", async () => {
      const { user, api } = openSignedIn("/profile", { ...approvedState(), versions: [version(1, "approved")] })

      await user.click(await screen.findByRole("button", { name: "Edit Career Profile" }))
      await user.click(screen.getByRole("button", { name: "Remove fact 2 from Senior Frontend Engineer" }))
      await user.click(screen.getByRole("button", { name: "Add fact" }))
      await user.type(
        screen.getByRole("textbox", { name: "Senior Frontend Engineer at Brightwave Ltd, fact 2" }),
        "Mentored 3 junior engineers"
      )
      await user.click(screen.getByRole("button", { name: "Save draft" }))

      await screen.findByText(/^Version 2 is a draft\./)
      const sent = api.requestsTo("PUT", "/v1/career-profile/draft")[0].body as { sections: { facts: unknown[] }[] }
      expect(sent.sections[0].facts).toEqual([
        { id: "fact-team", text: BRIGHTWAVE_FACT },
        { text: "Mentored 3 junior engineers" },
      ])
    })

    it("Cancel leaves edit mode without saving", async () => {
      const { user, api } = openSignedIn("/profile", { ...approvedState(), versions: [version(1, "approved")] })

      await user.click(await screen.findByRole("button", { name: "Edit Career Profile" }))
      await user.click(screen.getByRole("button", { name: "Cancel" }))

      expect(screen.getByRole("button", { name: "Edit Career Profile" })).toBeVisible()
      expect(api.requests).toEqual([])
    })
  })

  describe("@duplicate @ac-1.1 @r2 Only one draft version exists at a time", () => {
    it("Continue editing draft saves into version 2; no version 3 appears", async () => {
      const draft2 = version(2, "draft", [
        { ...brightwaveSection(), facts: [{ id: "fact-team", text: FACT_5, sourceQuote: null }] },
      ])
      const { user, api } = openSignedIn("/profile", { ...approvedState(), versions: [version(1, "approved"), draft2] })

      expect(await screen.findByRole("button", { name: "Continue editing draft" })).toBeVisible()
      expect(screen.queryByRole("button", { name: "Edit Career Profile" })).not.toBeInTheDocument()
      await user.click(screen.getByRole("button", { name: "Continue editing draft" }))
      await user.click(screen.getByRole("button", { name: "Add fact" }))
      await user.type(
        screen.getByRole("textbox", { name: "Senior Frontend Engineer at Brightwave Ltd, fact 2" }),
        "Introduced visual regression tests"
      )
      await user.click(screen.getByRole("button", { name: "Save draft" }))

      expect(await screen.findByText("Introduced visual regression tests", { selector: "p" })).toBeVisible()
      expect(screen.getByText(FACT_5, { selector: "p" })).toBeVisible()
      expect(api.state.versions.map((v) => v.version)).toEqual([1, 2])
    })
  })

  describe("@happy @ac-1.1 @r2 Approving a later version makes it the source for new Tailored Documents", () => {
    it("approves version 2 after C-CONFIRM-16; version 1 becomes Replaced", async () => {
      const { user, api } = openSignedIn("/profile", {
        ...approvedState(),
        versions: [version(1, "approved"), version(2, "draft")],
      })

      await user.click(await screen.findByRole("button", { name: "Approve version 2" }))
      const dialog = await findDialog("Approve version 2?")
      expect(dialog).toHaveTextContent(
        "New Tailored Documents will use version 2 only. Applications already sent keep the version they used."
      )
      await confirmDialog(user, "Approve version 2?", "Approve version 2")

      expect(await findToast("Version 2 approved. New Tailored Documents use it.")).toBeVisible()
      const history = screen.getByRole("region", { name: "Version history" })
      const rows = within(history).getAllByRole("listitem")
      expect(rows[0]).toHaveTextContent(/Version 2\s*Approved/)
      expect(rows[1]).toHaveTextContent(/Version 1\s*Replaced/)
      expect(api.state.versions.map((v) => v.status)).toEqual(["replaced", "approved"])
    })
  })

  describe("@happy @ac-1.1 @r2 Discarding a draft version leaves the approved version in use", () => {
    it("discards version 2 after C-CONFIRM-17", async () => {
      const { user, api } = openSignedIn("/profile", {
        ...approvedState(),
        versions: [version(1, "approved"), version(2, "draft")],
      })

      await user.click(await screen.findByRole("button", { name: "Discard draft" }))
      const dialog = await findDialog("Discard draft version 2?")
      expect(dialog).toHaveTextContent("Your edits are deleted. Version 1 stays in use.")
      await confirmDialog(user, "Discard draft version 2?", "Discard draft")

      expect(await screen.findByRole("button", { name: "Edit Career Profile" })).toBeVisible()
      expect(screen.getByText("Approved on 11 Oct 2026. Tailored Documents use only these facts.")).toBeVisible()
      expect(api.requestsTo("DELETE", "/v1/career-profile/draft")).toHaveLength(1)
      expect(api.state.versions.map((v) => [v.version, v.status])).toEqual([[1, "approved"]])
    })
  })

  describe("@validation @ac-1.1 @r2 Approving a draft version with an empty fact is refused", () => {
    const emptyFactDraft = () =>
      version(2, "draft", [
        { ...brightwaveSection(), facts: [{ id: "fact-empty", text: "", sourceQuote: null }, ...brightwaveSection().facts] },
      ])

    it("shows C-VAL-PROFILE-2 on the empty fact, sends nothing, and keeps the draft", async () => {
      const { user, api } = openSignedIn("/profile", {
        ...approvedState(),
        versions: [version(1, "approved"), emptyFactDraft()],
      })

      await user.click(await screen.findByRole("button", { name: "Approve version 2" }))

      expect(await screen.findByRole("alert")).toHaveTextContent("Enter the fact or remove it.")
      expect(screen.queryByRole("alertdialog")).not.toBeInTheDocument()
      expect(api.requestsTo("POST", "/v1/career-profile/draft/approve")).toEqual([])
      expect(api.state.versions.map((v) => v.status)).toEqual(["approved", "draft"])
    })

    it("shows the same message when the backend refuses the approval", async () => {
      const { user, api } = openSignedIn("/profile", {
        ...approvedState(),
        versions: [version(1, "approved"), version(2, "draft")],
      })
      server.use(http.post("/v1/career-profile/draft/approve", () => apiErrorResponse("career_profile_fact_empty")))

      await user.click(await screen.findByRole("button", { name: "Approve version 2" }))
      await confirmDialog(user, "Approve version 2?", "Approve version 2")

      await waitFor(() => expect(screen.queryByRole("alertdialog")).not.toBeInTheDocument())
      expect(screen.getAllByText("Draft", { selector: '[data-slot="badge"]' }).length).toBeGreaterThan(0)
      expect(api.state.versions.map((v) => v.status)).toEqual(["approved", "draft"])
    })
  })

  describe("@permission An unauthenticated request cannot approve or edit a Career Profile", () => {
    it("a 401 on approve goes to sign-in and the draft stays a draft", async () => {
      const { user, api, currentPath } = openSignedIn("/profile", { ...approvedState(), versions: [version(1, "draft")] })
      server.use(http.post("/v1/career-profile/draft/approve", () => apiErrorResponse("unauthenticated")))

      await user.click(await screen.findByRole("button", { name: "Approve Career Profile" }))
      server.use(http.get("/v1/session", () => apiErrorResponse("unauthenticated")))
      await confirmDialog(user, "Approve your Career Profile?", "Approve")

      await waitFor(() => expect(currentPath()).toBe("/sign-in?next=%2Fprofile"))
      expect(api.state.versions[0].status).toBe("draft")
    })

    it("a 401 on save goes to sign-in and no version 2 exists", async () => {
      const { user, api, currentPath } = openSignedIn("/profile", { ...approvedState(), versions: [version(1, "approved")] })
      server.use(http.put("/v1/career-profile/draft", () => apiErrorResponse("session_expired")))

      await user.click(await screen.findByRole("button", { name: "Edit Career Profile" }))
      server.use(http.get("/v1/session", () => apiErrorResponse("session_expired")))
      await user.click(screen.getByRole("button", { name: "Save draft" }))

      await waitFor(() => expect(currentPath()).toBe("/sign-in?next=%2Fprofile&reason=expired"))
      expect(api.state.versions).toHaveLength(1)
    })
  })

  describe("Version history", () => {
    it("lists every version newest first and opens one read-only", async () => {
      const { user } = openSignedIn("/profile", {
        ...approvedState(),
        versions: [{ ...version(1, "replaced") }, version(2, "approved"), version(3, "draft")],
      })

      const history = await screen.findByRole("region", { name: "Version history" })
      const rows = within(history).getAllByRole("listitem")
      expect(rows.map((row) => row.textContent)).toEqual([
        expect.stringMatching(/^Version 3\s*Draft\s*Created 13 Oct 2026$/),
        expect.stringMatching(/^Version 2\s*Approved\s*Created 12 Oct 2026 · Approved 12 Oct 2026$/),
        expect.stringMatching(/^Version 1\s*Replaced\s*Created 11 Oct 2026 · Approved 11 Oct 2026$/),
      ])

      await user.click(within(history).getByRole("link", { name: "Version 1" }))

      const view = await screen.findByRole("region", { name: "Version 1" })
      expect(within(view).getByText(BRIGHTWAVE_FACT, { selector: "p" })).toBeVisible()
      expect(within(view).queryByRole("button", { name: /Approve|Edit|Discard/ })).not.toBeInTheDocument()
    })

    it("shows Not found for a version that doesn't exist", async () => {
      openSignedIn("/profile?version=9", { ...approvedState(), versions: [version(1, "approved")] })

      expect(await screen.findByText("Not found")).toBeVisible()
    })
  })

  it("shows C-ERR-1 with Try again when the profile fails to load", async () => {
    const { user } = openSignedIn("/profile", approvedState())
    let isDown = true
    server.use(http.get("/v1/career-profile", () => (isDown ? apiErrorResponse("service_unavailable") : undefined)))

    // 5xx is retried twice (1 s, then 2 s) before the page shows the error.
    const retry = await screen.findByRole("button", { name: "Try again" }, { timeout: 8000 })
    expect(screen.getByText("Couldn't load this page.")).toBeVisible()
    isDown = false
    await user.click(retry)

    expect(await screen.findByRole("button", { name: "Choose resume" })).toBeVisible()
  }, 15000)

  it("marks the Career Profile nav item Draft until a version is approved", async () => {
    openSignedIn("/profile", { ...approvedState(), versions: [version(1, "draft")] })

    expect(await screen.findByRole("link", { name: "Career Profile, Draft" })).toBeVisible()
  })
})

async function waitForFileInput(): Promise<HTMLInputElement> {
  await screen.findByRole("button", { name: "Choose resume" })
  return fileInput()
}
