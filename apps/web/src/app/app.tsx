import { createBrowserRouter, RouterProvider } from "react-router-dom"
import { Toaster } from "@/shared/ui/toast"
import { ThemeProvider } from "./providers/theme-provider"
import { SidebarConfigProvider } from "./providers/sidebar-config-provider"
import { RootFallback, RootLayout } from "./router/root-layout"
import { routes } from "./router/routes"

const router = createBrowserRouter([
  {
    element: <RootLayout />,
    HydrateFallback: RootFallback,
    children: routes,
  },
])

export function App() {
  return (
    <div
      className="font-sans antialiased"
      style={{ fontFamily: "var(--font-inter)" }}
    >
      <ThemeProvider defaultTheme="system" storageKey="job-assistant-theme">
        <SidebarConfigProvider>
          <Toaster>
            <RouterProvider router={router} />
          </Toaster>
        </SidebarConfigProvider>
      </ThemeProvider>
    </div>
  )
}
