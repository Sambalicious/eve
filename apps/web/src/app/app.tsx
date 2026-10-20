import { QueryClientProvider } from "@tanstack/react-query"
import { RouterProvider } from "react-router-dom"

import { Toaster } from "@/shared/ui/toast"
import { createApp } from "./create-app"
import { ThemeProvider } from "./providers/theme-provider"
import { SidebarConfigProvider } from "./providers/sidebar-config-provider"

type AppInstance = ReturnType<typeof createApp>

export function App({ app }: { app: AppInstance }) {
  return (
    <div className="font-sans antialiased">
      <QueryClientProvider client={app.queryClient}>
        <ThemeProvider
          defaultTheme="system"
          storageKey="eve-theme"
          legacyStorageKey="job-assistant-theme"
        >
          <SidebarConfigProvider>
            <Toaster>
              <RouterProvider router={app.router} />
            </Toaster>
          </SidebarConfigProvider>
        </ThemeProvider>
      </QueryClientProvider>
    </div>
  )
}
