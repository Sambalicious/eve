import { toast } from "@/shared/ui/toast"

/** C-ERR-2: "Couldn't {action}. Nothing changed. Try again." */
export function actionFailedMessage(action: string): string {
  return `Couldn't ${action}. Nothing changed. Try again.`
}

/** Shows C-ERR-2 as an error toast (role="alert"). */
export function toastActionFailed(action: string): void {
  toast.add({ title: actionFailedMessage(action), type: "error", priority: "high" })
}

/** A success toast (role="status"), such as "Saved.". */
export function toastSuccess(title: string): void {
  toast.add({ title, type: "success" })
}

/** An error toast (role="alert") with a refusal the API explained, such as a contract error message. */
export function toastError(title: string): void {
  toast.add({ title, type: "error", priority: "high" })
}
