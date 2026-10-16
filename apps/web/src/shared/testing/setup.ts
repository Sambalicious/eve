import "@testing-library/jest-dom/vitest"
import { cleanup, configure } from "@testing-library/react"
import { afterAll, afterEach, beforeAll } from "vitest"

import { server } from "./server"

// Pages are lazy routes. The first render in a file transforms the page module,
// which can take over Testing Library's 1 s default when the machine is busy
// (turbo runs the api's container tests at the same time).
configure({ asyncUtilTimeout: 5000 })

beforeAll(() => {
  installMatchMedia()
  server.listen({ onUnhandledFrame: "error" })
})
afterEach(() => {
  cleanup()
  server.resetHandlers()
  localStorage.clear()
})
afterAll(() => server.close())

/** jsdom has no matchMedia. The shell reads it for the theme and mobile layout. */
function installMatchMedia() {
  window.matchMedia = (query: string): MediaQueryList => ({
    matches: false,
    media: query,
    onchange: null,
    addEventListener: () => undefined,
    removeEventListener: () => undefined,
    addListener: () => undefined,
    removeListener: () => undefined,
    dispatchEvent: () => false,
  })
}
