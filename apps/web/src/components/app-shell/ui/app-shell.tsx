import * as React from "react"
import { AppSidebar } from "./app-sidebar"
import { AutomationBanner } from "./automation-banner"
import { SiteHeader } from "./site-header"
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
        <AutomationBanner />
        <div className="flex flex-1 flex-col">
          <div className="@container/main flex flex-1 flex-col gap-2">
            <div className="mx-auto flex w-full max-w-[1280px] flex-col gap-5 pt-6 pb-12 md:gap-7 md:pt-10 md:pb-16">
              {title && (
                <div className="px-4 pb-1 lg:px-6">
                  <div className="flex flex-col gap-1.5">
                    <h1 className="font-display text-[1.875rem] leading-[1.15] font-semibold tracking-[-0.02em] md:text-[2.25rem]">
                      {title}
                    </h1>
                    {description && (
                      <p className="max-w-[60ch] text-[0.9375rem] text-muted-foreground">
                        {description}
                      </p>
                    )}
                  </div>
                </div>
              )}
              {children}
            </div>
          </div>
        </div>
      </SidebarInset>
      {config.side === "right" && sidebar}
    </SidebarProvider>
  )
}
