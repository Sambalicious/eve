/**
 * The request dialog's own toaster and its two toast ids (design-spec r3
 * Toasts). One id per kind, so a new failure replaces the old toast in place.
 * The form derives its send id as `${toasterId}-send`.
 */
export const REQUEST_TOASTER = "request-access"

export const REQUEST_TOAST_IDS = {
  send: `${REQUEST_TOASTER}-send`,
  load: `${REQUEST_TOASTER}-load`,
} as const
