import * as React from "react"
import {
  BriefcaseBusiness,
  CircleQuestionMark,
  Hand,
  ListChecks,
  FileText,
  History,
  LayoutDashboard,
  MessageSquareText,
  Rss,
  Settings,
  ShieldCheck,
  UserRoundCheck,
} from "lucide-react"
import { Link } from "react-router-dom"
import { Wordmark } from "@/shared/ui/logo"

import { useCareerProfileBadge } from "../model/use-career-profile-badge"
import { useNeedsYouBadges } from "../model/use-needs-you-badges"
import { NavMain, type NavItem } from "./nav-main"
import { NavUser } from "./nav-user"
import {
  Sidebar,
  SidebarContent,
  SidebarFooter,
  SidebarHeader,
  SidebarMenu,
  SidebarMenuButton,
  SidebarMenuItem,
} from "@/shared/ui/sidebar"

const user = {
  name: "Candidate",
  email: "",
  avatar: "",
}

/**
 * Navigation groups from design-spec.r2 (Navigation). Only routes that exist
 * are listed; the Needs you and Work groups and the other Setup items arrive
 * with their slices.
 */
function useNavGroups(): { label: string; items: NavItem[] }[] {
  const careerProfileBadge = useCareerProfileBadge()
  const needsYou = useNeedsYouBadges()
  return [
    {
      label: "Overview",
      items: [{ title: "Home", url: "/dashboard", icon: LayoutDashboard }],
    },
    {
      label: "Needs you",
      items: [
        { title: "Activation Gate", url: "/activation", icon: ListChecks, badge: needsYou.samples },
        { title: "Blocked Applications", url: "/blocked", icon: Hand, badge: needsYou.blocked },
        { title: "Uncertain Submissions", url: "/uncertain", icon: CircleQuestionMark, badge: needsYou.uncertain },
      ],
    },
    {
      label: "Work",
      items: [
        { title: "Job Postings", url: "/postings", icon: BriefcaseBusiness },
        { title: "Applications", url: "/applications", icon: History },
        { title: "Documents", url: "/documents", icon: FileText },
      ],
    },
    {
      label: "Setup",
      items: [
        {
          title: "Career Profile",
          url: "/profile",
          icon: UserRoundCheck,
          badge: careerProfileBadge,
        },
        { title: "Approved Answers", url: "/answers", icon: MessageSquareText },
        { title: "Job Sources", url: "/sources", icon: Rss },
        { title: "Settings", url: "/settings", icon: Settings },
        { title: "Data and privacy", url: "/privacy", icon: ShieldCheck },
      ],
    },
  ]
}

export function AppSidebar({ ...props }: React.ComponentProps<typeof Sidebar>) {
  const navGroups = useNavGroups()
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
        {navGroups.map((group) => (
          <NavMain key={group.label} label={group.label} items={group.items} />
        ))}
      </SidebarContent>
      <SidebarFooter>
        <NavUser user={user} />
      </SidebarFooter>
    </Sidebar>
  )
}
