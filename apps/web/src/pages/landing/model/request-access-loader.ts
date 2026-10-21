import type { ComponentType } from "react"

import type { RequestAccessFormProps } from "@/features/request-access"

type FormModule = { RequestAccessForm: ComponentType<RequestAccessFormProps> }

let pending: Promise<FormModule> | null = null

/**
 * Loads the request form chunk once (architecture r1 8.1). Hover, focus and
 * press share one request; a failure clears the memo so Retry imports again.
 * Called only from event handlers, never on load or idle.
 */
export function loadRequestAccessForm(): Promise<FormModule> {
  pending ??= import("@/features/request-access").catch((error: unknown) => {
    pending = null
    throw error
  })
  return pending
}
