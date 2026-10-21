import { useCallback, useRef, useState, type ComponentType } from "react"
import { CircleAlert } from "lucide-react"

import type { RequestAccessFormProps } from "@/features/request-access"
import { Alert, AlertDescription } from "@/shared/ui/alert"
import { Button } from "@/shared/ui/button"
import { Dialog, DialogClose, DialogPortal, DialogTrigger } from "@/shared/ui/dialog"
import { OverlayHeader } from "@/shared/ui/overlay-header"
import { Dialog as DialogPrimitive } from "@base-ui/react/dialog"
import { landingCopy } from "../model/copy"
import { loadRequestAccessForm } from "../model/request-access-loader"

const c = landingCopy.request
type Form = ComponentType<RequestAccessFormProps>
type Chunk = { status: "loading" } | { status: "ready"; Form: Form } | { status: "failed" }

/**
 * The section 6 "Request access" button and its dialog shell (design-spec r2
 * S2, architecture r1 8.1 to 8.4). The shell and header are in the landing
 * chunk; the form loads on hover, focus or press. While it loads the body is
 * a text-free skeleton; a failed load shows a retry panel.
 */
export function RequestAccess() {
  const [open, setOpen] = useState(false)
  const [openCount, setOpenCount] = useState(0)
  const [openedAt, setOpenedAt] = useState(0)
  const [chunk, setChunk] = useState<Chunk>({ status: "loading" })
  const [announcement, setAnnouncement] = useState("")
  const panelRef = useRef<HTMLDivElement>(null)

  const load = useCallback(() => {
    loadRequestAccessForm().then(
      (module) => setChunk({ status: "ready", Form: module.RequestAccessForm }),
      () => {
        setChunk((current) => (current.status === "ready" ? current : { status: "failed" }))
        setAnnouncement(c.errorLoad)
      }
    )
  }, [])

  const prefetch = useCallback(() => {
    void loadRequestAccessForm().catch(() => undefined)
  }, [])

  return (
    <Dialog
      open={open}
      onOpenChange={(next) => {
        setOpen(next)
        if (next) {
          setOpenCount((n) => n + 1)
          setOpenedAt(Date.now())
          setAnnouncement("")
          setChunk((current) => (current.status === "ready" ? current : { status: "loading" }))
          load()
        }
      }}
    >
      <DialogTrigger
        render={<Button variant="outline" />}
        onPointerEnter={(event) => {
          if (event.pointerType === "mouse" && window.matchMedia("(hover: hover)").matches) prefetch()
        }}
        onFocus={prefetch}
      >
        {landingCopy.access.requestButton}
      </DialogTrigger>
      <DialogPortal>
        <DialogPrimitive.Backdrop className="request-dialog-backdrop fixed inset-0 isolate z-50 bg-(--scrim)" />
        <DialogPrimitive.Popup
          ref={panelRef}
          initialFocus={panelRef}
          tabIndex={-1}
          aria-modal="true"
          className="request-dialog fixed top-1/2 left-1/2 z-50 flex max-h-[calc(100dvh-32px)] w-[min(440px,calc(100%-32px))] flex-col rounded-2xl bg-popover text-sm text-popover-foreground shadow-overlay ring-1 ring-border outline-none"
        >
          <OverlayHeader title={c.title} closeLabel={c.closeLabel} closePlacement="end">
            {chunk.status === "ready" ? (
              <chunk.Form key={openCount} openedAt={openedAt} onAnnounce={setAnnouncement} />
            ) : chunk.status === "failed" ? (
              <LoadFailed
                onRetry={() => {
                  setAnnouncement("")
                  setChunk({ status: "loading" })
                  load()
                }}
              />
            ) : (
              <Skeleton />
            )}
          </OverlayHeader>
          <div role="status" aria-live="polite" className="sr-only">
            {announcement}
          </div>
        </DialogPrimitive.Popup>
      </DialogPortal>
    </Dialog>
  )
}

/** Three muted bars (label 80×12, field full×40, field full×100). No text, no spinner. */
function Skeleton() {
  return (
    <div aria-busy="true" data-testid="request-skeleton" className="grid gap-3 px-6 pt-5 pb-6">
      <div className="h-3 w-20 rounded bg-muted" />
      <div className="h-10 rounded-lg bg-muted" />
      <div className="h-[100px] rounded-lg bg-muted" />
    </div>
  )
}

function LoadFailed({ onRetry }: { onRetry: () => void }) {
  return (
    <div className="grid gap-5 px-6 pt-5 pb-6">
      <Alert role={undefined} variant="destructive">
        <CircleAlert aria-hidden="true" />
        <AlertDescription>
          <div className="flex flex-wrap items-center justify-between gap-x-3 gap-y-2">
            <span className="min-w-0 flex-1 basis-48">{c.errorLoad}</span>
            <Button type="button" variant="outline" size="sm" onClick={onRetry}>
              {c.retry}
            </Button>
          </div>
        </AlertDescription>
      </Alert>
      <div className="flex justify-end">
        <DialogClose render={<Button variant="ghost" />}>{c.closeLabel}</DialogClose>
      </div>
    </div>
  )
}
