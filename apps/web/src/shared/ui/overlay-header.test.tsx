import { render, screen } from "@testing-library/react"
import { describe, expect, it } from "vitest"

import { Dialog, DialogContent } from "./dialog"
import { OverlayHeader } from "./overlay-header"

describe("OverlayHeader", () => {
  it("puts the title and a named close control in one header row with a divider", () => {
    render(
      <Dialog open>
        <DialogContent showCloseButton={false}>
          <OverlayHeader title="Request access" closeLabel="Close" />
        </DialogContent>
      </Dialog>
    )
    const dialog = screen.getByRole("dialog", { name: "Request access" })
    const header = dialog.querySelector('[data-slot="overlay-header"]')!
    expect(header).toHaveClass("border-b")
    expect(header).toContainElement(screen.getByRole("heading", { name: "Request access" }))
    expect(header).toContainElement(screen.getByRole("button", { name: "Close" }))
  })

  it("with closePlacement end, puts the close control after the body in DOM order", () => {
    render(
      <Dialog open>
        <DialogContent showCloseButton={false}>
          <OverlayHeader title="Request access" closeLabel="Close" closePlacement="end">
            <input aria-label="Email" />
          </OverlayHeader>
        </DialogContent>
      </Dialog>
    )
    const email = screen.getByRole("textbox", { name: "Email" })
    const close = screen.getByRole("button", { name: "Close" })
    expect(email.compareDocumentPosition(close) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy()
    expect(screen.getByRole("dialog").querySelector('[data-slot="overlay-header"]')).toHaveClass("border-b")
  })
})
