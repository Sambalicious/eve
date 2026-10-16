import type { ComponentType } from "react"
import { SIGN_IN_PAGE_PATH } from "@job-assistant/contracts"
import { Navigate, type RouteObject } from "react-router-dom"

import { RequireSession } from "./require-session"

/** Code-split page modules, one per route. */
const pages = {
  signIn: async () => (await import("@/pages/sign-in")).SignInPage,
  dashboard: async () => (await import("@/pages/dashboard")).DashboardPage,
  internalServerError: async () =>
    (await import("@/pages/internal-server-error")).InternalServerErrorPage,
  notFound: async () => (await import("@/pages/not-found")).NotFoundPage,
} satisfies Record<string, () => Promise<ComponentType>>

/**
 * With the data router, a route's code loads before the navigation commits,
 * and the root layout shows a progress bar meanwhile.
 */
function page(load: () => Promise<ComponentType>) {
  return async () => ({ Component: await load() })
}

/** Loads every page module now, so later navigations do not wait for code. */
export async function preloadPages(): Promise<void> {
  await Promise.all(Object.values(pages).map((load) => load()))
}

/** Every route except the sign-in page needs a session (design-spec.r1.md, global prerequisites). */
export const routes: RouteObject[] = [
  { path: SIGN_IN_PAGE_PATH, lazy: page(pages.signIn) },
  {
    element: <RequireSession />,
    children: [
      { path: "/", element: <Navigate to="dashboard" replace /> },
      { path: "/dashboard", lazy: page(pages.dashboard) },
      { path: "/errors/internal-server-error", lazy: page(pages.internalServerError) },
      { path: "*", lazy: page(pages.notFound) },
    ],
  },
]
