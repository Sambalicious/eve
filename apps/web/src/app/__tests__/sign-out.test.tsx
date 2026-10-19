import { CSRF_HEADER } from "@job-assistant/contracts"
import { screen, waitFor } from "@testing-library/react"
import userEvent from "@testing-library/user-event"
import { http, HttpResponse } from "msw"
import { describe, expect, it } from "vitest"

import { renderApp } from "./test-app"
import {
  apiErrorResponse,
  noSession,
  server,
  signedInSession,
  TEST_CSRF_TOKEN,
} from "@/shared/testing"

async function openAccountMenu() {
  server.use(signedInSession)
  const user = userEvent.setup({ delay: null })
  const view = renderApp("/dashboard")
  await screen.findByRole("heading", { name: "Home" })
  await user.click(screen.getByRole("button", { name: /candidate/i }))
  const signOut = await screen.findByRole("menuitem", { name: "Sign out" })
  return { ...view, user, signOut }
}

describe("sign out", () => {
  it("ends the session with the CSRF token and lands on sign-in", async () => {
    const csrfHeaders: (string | null)[] = []
    server.use(
      http.post("/v1/auth/logout", ({ request }) => {
        csrfHeaders.push(request.headers.get(CSRF_HEADER))
        server.use(noSession)
        return new HttpResponse(null, { status: 204 })
      })
    )
    const { user, signOut, currentPath } = await openAccountMenu()

    await user.click(signOut)

    expect(await screen.findByRole("button", { name: "Sign in with Google" })).toBeVisible()
    expect(csrfHeaders).toEqual([TEST_CSRF_TOKEN])
    expect(currentPath()).toBe("/sign-in")
    expect(screen.queryByRole("status")).not.toBeInTheDocument()
  })

  it("lands on sign-in when the session had already ended", async () => {
    server.use(http.post("/v1/auth/logout", () => apiErrorResponse("session_expired")))
    const { user, signOut, currentPath } = await openAccountMenu()
    server.use(noSession)

    await user.click(signOut)

    await waitFor(() => expect(currentPath()).toBe("/sign-in"))
  })

  it("stays signed in and says so when sign-out fails", async () => {
    server.use(http.post("/v1/auth/logout", () => apiErrorResponse("internal_error")))
    const { user, signOut, currentPath } = await openAccountMenu()

    await user.click(signOut)

    const [message] = await screen.findAllByText(
      "Couldn't sign out. Nothing changed. Try again."
    )
    expect(message.closest('[data-slot="toast"]')).toBeVisible()
    expect(currentPath()).toBe("/dashboard")
  })
})
