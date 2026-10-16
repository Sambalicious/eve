import * as React from "react"
import { AppSidebar } from "./app-sidebar"
import { SiteHeader } from "./site-header"
import { SiteFooter } from "./site-footer"
import { useSidebarConfig } from "@/shared/lib/use-sidebar-config"
import { SidebarInset, SidebarProvider } from "@/shared/ui/sidebar"

interface AppShellProps {
  children: React.ReactNode
  title?: string
  description?: string
}

export function AppShell({ children, title, description }: AppShellProps) {
  const { config } = useSidebarConfig()

  const sidebar = (
    <AppSidebar
      variant={config.variant}
      collapsible={config.collapsible}
      side={config.side}
    />
  )

  return (
    <SidebarProvider
      style={
        {
          "--sidebar-width": "16rem",
          "--sidebar-width-icon": "3rem",
          "--header-height": "calc(var(--spacing) * 14)",
        } as React.CSSProperties
      }
      className={config.collapsible === "none" ? "sidebar-none-mode" : ""}
    >
      {config.side === "left" && sidebar}
      <SidebarInset>
        <SiteHeader />
        <div className="flex flex-1 flex-col">
          <div className="@container/main flex flex-1 flex-col gap-2">
            <div className="flex flex-col gap-4 py-4 md:gap-6 md:py-6">
              {title && (
                <div className="px-4 lg:px-6">
                  <div className="flex flex-col gap-2">
                    <h1 className="text-2xl font-bold tracking-tight">
                      {title}
                    </h1>
                    {description && (
                      <p className="text-muted-foreground">{description}</p>
                    )}
                  </div>
                </div>
              )}
              {children}
            </div>
          </div>
        </div>
        <SiteFooter />
      </SidebarInset>
      {config.side === "right" && sidebar}
    </SidebarProvider>
  )
}
