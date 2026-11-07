import * as React from "react"
import {
  BriefcaseBusiness,
  ClipboardList,
  CircleQuestionMark,
  Hand,
  ListChecks,
  FileText,
  History,
  LayoutDashboard,
  MessageSquareText,
  Newspaper,
  Rss,
  Settings,
  ShieldCheck,
  UserRoundCheck,
} from "lucide-react"
import { Link } from "react-router-dom"
import { Wordmark } from "@/shared/ui/logo"

import { useCareerProfileBadge } from "../model/use-career-profile-badge"
import { useNeedsYouBadges } from "../model/use-needs-you-badges"
import { useSidebarUser } from "../model/use-sidebar-user"
import { NavMain, type NavItem } from "./nav-main"
import { NavUser, NavUserSkeleton } from "./nav-user"
import {
  Sidebar,
  SidebarContent,
  SidebarFooter,
  SidebarHeader,
  SidebarMenu,
  SidebarMenuButton,
  SidebarMenuItem,
} from "@/shared/ui/sidebar"

type NavGroup = { label: string; items: NavItem[] }
type Badges = { profile?: string | null; samples?: string | null; blocked?: string | null; uncertain?: string | null }

/**
 * Navigation groups from design-spec.r2 (Navigation). Only routes that exist
 * are listed; the Needs you and Work groups and the other Setup items arrive
 * with their slices.
 */
function navGroups(badges: Badges): NavGroup[] {
  return [
    {
      label: "Overview",
      items: [{ title: "Home", url: "/dashboard", icon: LayoutDashboard }],
    },
    {
      label: "Needs you",
      items: [
        { title: "Activation Gate", url: "/activation", icon: ListChecks, badge: badges.samples },
        { title: "Blocked Applications", url: "/blocked", icon: Hand, badge: badges.blocked },
        { title: "Uncertain Submissions", url: "/uncertain", icon: CircleQuestionMark, badge: badges.uncertain },
      ],
    },
    {
      label: "Work",
      items: [
        { title: "Job Postings", url: "/postings", icon: BriefcaseBusiness },
        { title: "Applications", url: "/applications", icon: History },
        { title: "Documents", url: "/documents", icon: FileText },
        { title: "Stack posts", url: "/stack-posts", icon: Newspaper },
      ],
    },
    {
      label: "Setup",
      items: [
        { title: "Career Profile", url: "/profile", icon: UserRoundCheck, badge: badges.profile },
        { title: "Approved Answers", url: "/answers", icon: MessageSquareText },
        { title: "Job Sources", url: "/sources", icon: Rss },
        { title: "Existing applications", url: "/existing-applications", icon: ClipboardList },
        { title: "Settings", url: "/settings", icon: Settings },
        { title: "Data and privacy", url: "/privacy", icon: ShieldCheck },
      ],
    },
  ]
}

function SidebarFrame({
  groups,
  footer,
  ...props
}: React.ComponentProps<typeof Sidebar> & { groups: NavGroup[]; footer: React.ReactNode }) {
  return (
    <Sidebar {...props}>
      <SidebarHeader>
        <SidebarMenu>
          <SidebarMenuItem>
            <SidebarMenuButton
              size="lg"
              className="h-11 hover:bg-transparent active:bg-transparent"
              render={<Link to="/dashboard" aria-label="Eve" />}
            >
              <Wordmark className="px-0.5 text-sidebar-foreground" />
            </SidebarMenuButton>
          </SidebarMenuItem>
        </SidebarMenu>
      </SidebarHeader>
      <SidebarContent>
        {groups.map((group) => (
          <NavMain key={group.label} label={group.label} items={group.items} />
        ))}
      </SidebarContent>
      <SidebarFooter>{footer}</SidebarFooter>
    </Sidebar>
  )
}

export function AppSidebar(props: React.ComponentProps<typeof Sidebar>) {
  const profile = useCareerProfileBadge()
  const needsYou = useNeedsYouBadges()
  const user = useSidebarUser()
  return (
    <SidebarFrame
      {...props}
      groups={navGroups({ profile, ...needsYou })}
      footer={user ? <NavUser user={user} /> : <NavUserSkeleton />}
    />
  )
}

/**
 * The same sidebar before the session is confirmed: the navigation without
 * counts and the account button as a skeleton. It makes no API requests.
 */
export function AppSidebarSkeleton(props: React.ComponentProps<typeof Sidebar>) {
  return <SidebarFrame {...props} groups={navGroups({})} footer={<NavUserSkeleton />} />
}
