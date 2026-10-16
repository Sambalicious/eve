import type { ComponentType } from "react"
import { Navigate, type RouteObject } from "react-router-dom"

/**
 * Every page is code-split. With the data router, a route's code loads before
 * the navigation commits, and the root layout shows a progress bar meanwhile.
 */
function page(load: () => Promise<ComponentType>) {
  return async () => ({ Component: await load() })
}

export const routes: RouteObject[] = [
  { path: "/", element: <Navigate to="dashboard" replace /> },
  {
    path: "/dashboard",
    lazy: page(async () => (await import("@/pages/dashboard")).DashboardPage),
  },
  {
    path: "/sign-in",
    lazy: page(async () => (await import("@/pages/sign-in")).SignInPage),
  },
  {
    path: "/errors/internal-server-error",
    lazy: page(
      async () =>
        (await import("@/pages/internal-server-error")).InternalServerErrorPage
    ),
  },
  {
    path: "*",
    lazy: page(async () => (await import("@/pages/not-found")).NotFoundPage),
  },
]
