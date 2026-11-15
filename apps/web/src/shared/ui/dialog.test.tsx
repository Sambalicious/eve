import { fireEvent, render, screen } from "@testing-library/react"
import userEvent from "@testing-library/user-event"
import { describe, expect, it, vi } from "vitest"

import { Dialog, DialogContent, DialogHeader, DialogTitle } from "./dialog"

/**
 * `dismissDisabled` (Check this job while a request is in flight): every close
 * path the dialog owns does nothing, and its Close is disabled and dimmed.
 * With it off, the same paths close the dialog as before.
 */
function Harness({
  dismissDisabled = false,
  onOpenChange,
}: {
  dismissDisabled?: boolean
  onOpenChange: (open: boolean) => void
}) {
  return (
    <Dialog open onOpenChange={onOpenChange} dismissDisabled={dismissDisabled}>
      <DialogContent>
        <DialogHeader>
          <DialogTitle>Check this job</DialogTitle>
        </DialogHeader>
        <p>Body</p>
      </DialogContent>
    </Dialog>
  )
}

function overlay() {
  return document.querySelector('[data-slot="dialog-overlay"]') as HTMLElement
}

describe("Dialog dismissDisabled", () => {
  it("blocks Escape, an overlay press and the Close button: onOpenChange is never called", async () => {
    const user = userEvent.setup()
    const onOpenChange = vi.fn()
    render(<Harness dismissDisabled onOpenChange={onOpenChange} />)

    await user.keyboard("{Escape}")
    await user.click(overlay())
    fireEvent.click(screen.getByRole("button", { name: "Close" }))

    expect(onOpenChange).not.toHaveBeenCalled()
    expect(screen.getByRole("dialog", { name: "Check this job" })).toBeInTheDocument()
  })

  it("disables the Close button while a request is in flight", () => {
    render(<Harness dismissDisabled onOpenChange={() => {}} />)

    const close = screen.getByRole("button", { name: "Close" })
    expect(close).toBeDisabled()
    expect(close).toHaveAttribute("data-slot", "dialog-close")
  })

  it("keeps the default behaviour: Escape and Close both ask to close", async () => {
    const user = userEvent.setup()
    const onOpenChange = vi.fn()
    render(<Harness onOpenChange={onOpenChange} />)

    expect(screen.getByRole("button", { name: "Close" })).not.toBeDisabled()
    await user.keyboard("{Escape}")
    expect(onOpenChange).toHaveBeenCalledTimes(1)
    expect(onOpenChange.mock.calls[0]![0]).toBe(false)

    await user.click(screen.getByRole("button", { name: "Close" }))
    expect(onOpenChange).toHaveBeenCalledTimes(2)
    expect(onOpenChange.mock.calls[1]![0]).toBe(false)
  })

  it("keeps the default overlay dismissal", async () => {
    const user = userEvent.setup()
    const onOpenChange = vi.fn()
    render(<Harness onOpenChange={onOpenChange} />)

    await user.click(overlay())
    expect(onOpenChange).toHaveBeenCalledTimes(1)
    expect(onOpenChange.mock.calls[0]![0]).toBe(false)
  })

  it("puts Close at the title's first line, with the coarse-pointer target sizes", () => {
    render(<Harness onOpenChange={() => {}} />)

    const close = screen.getByRole("button", { name: "Close" })
    expect(close).toHaveClass(
      "absolute",
      "top-[20.5px]",
      "right-4",
      "size-8",
      "pointer-coarse:top-[16.5px]",
      "pointer-coarse:right-3",
      "pointer-coarse:size-10"
    )
    expect(close).not.toHaveClass("top-2", "right-2")
    // The ghost icon button is unchanged; only its geometry moved.
    expect(close).toHaveClass("hover:bg-muted")
    expect(close.querySelector(".sr-only")).toHaveTextContent("Close")
  })
})
