import { screen, within } from "@testing-library/react"
import userEvent from "@testing-library/user-event"

import {
  createCareerSetupApi,
  server,
  signedInSession,
  type CareerSetupState,
} from "@/shared/testing"
import { renderApp } from "./test-app"

/** Signs in, installs the stateful slice 2 API with `initial` state, and opens `path`. */
export function openSignedIn(path: string, initial: Partial<CareerSetupState> = {}) {
  const api = createCareerSetupApi(initial)
  server.use(signedInSession, ...api.handlers)
  const user = userEvent.setup()
  const view = renderApp(path)
  return { ...view, api, user }
}

/** The open alert dialog (Base UI renders it in a portal). */
export async function findDialog(name: string) {
  return screen.findByRole("alertdialog", { name })
}

export async function confirmDialog(user: ReturnType<typeof userEvent.setup>, name: string, button: string) {
  const dialog = await findDialog(name)
  await user.click(within(dialog).getByRole("button", { name: button }))
}

/** A toast's visible text (Base UI toasts render title text once per toast). */
export async function findToast(text: string) {
  const [match] = await screen.findAllByText(text)
  return match.closest('[data-slot="toast"]')
}
