import { SIGN_IN_PAGE_PATH } from "@eve/contracts"
import { createBrowserRouter, type RouteObject } from "react-router-dom"

import { clearSessionHint, sessionQueryKey, signInPathAfterUnauthorized } from "@/entities/session"
import type { ApiError } from "@/shared/api"
import { createAppQueryClient } from "./providers/query-client"
import { HydrateFallback, RootLayout } from "./router/root-layout"
import { RouteError } from "./router/route-error"
import { routes } from "./router/routes"

type AppRouter = ReturnType<typeof createBrowserRouter>
type RouterFactory = (routes: RouteObject[]) => AppRouter

/**
 * Builds the router and QueryClient together, because a 401 from any API call
 * has to send the Candidate to sign-in with the page they were on as `next`.
 * Tests pass a memory router factory.
 */
export function createApp(createRouter: RouterFactory = createBrowserRouter) {
  const sendToSignIn = (error: ApiError) => {
    const from = router.state.location
    queryClient.removeQueries({ queryKey: sessionQueryKey })
    clearSessionHint()
    if (from.pathname === SIGN_IN_PAGE_PATH) return
    void router.navigate(signInPathAfterUnauthorized(error, from), { replace: true })
  }
  const queryClient = createAppQueryClient(sendToSignIn)
  const router = createRouter([
    { element: <RootLayout />, HydrateFallback, errorElement: <RouteError />, children: routes },
  ])
  return { queryClient, router }
}
