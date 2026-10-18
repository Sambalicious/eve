import { careerProfileCopy } from "@/entities/career-profile"
import { Button } from "@/shared/ui/button"
import { ConfirmDialog } from "@/shared/ui/confirm-dialog"
import { useDiscardDraft } from "../model/use-edit-career-profile"

/** "Discard draft" with C-CONFIRM-17 (destructive). Shown for draft versions after version 1. */
export function DiscardDraftButton({ version }: { version: number }) {
  const { isConfirming, setIsConfirming, discard, isDiscarding } = useDiscardDraft(version)
  const copy = careerProfileCopy.confirmDiscard(version)
  return (
    <>
      <Button variant="outline" onClick={() => setIsConfirming(true)}>
        {careerProfileCopy.discardDraft}
      </Button>
      <ConfirmDialog
        open={isConfirming}
        onOpenChange={setIsConfirming}
        title={copy.title}
        body={copy.body}
        confirmLabel={copy.confirm}
        pendingLabel="Deleting…"
        isPending={isDiscarding}
        destructive
        onConfirm={discard}
      />
    </>
  )
}
