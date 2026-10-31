import type { ReactNode } from "react"
import { matchPath } from "react-router-dom"

import { DashboardSkeleton } from "../ui/dashboard-skeleton"
import {
  AnswersSkeleton,
  ApplicationsListSkeleton,
  ExistingApplicationsSkeleton,
  JobSourcesSkeleton,
  PrivacySkeleton,
  ProfileSkeleton,
  SettingsSkeleton,
} from "../ui/setup-skeletons"
import {
  ApplicationDetailSkeleton,
  BlockedSkeleton,
  BreadcrumbSkeleton,
  DocumentsListSkeleton,
  GateStatusCardSkeleton,
  PostingDetailSkeleton,
  PostingsSkeleton,
  SampleReviewSkeleton,
  SampleTabsSkeleton,
  UncertainSkeleton,
} from "../ui/work-skeletons"
import { StackPostsSkeleton } from "../ui/stack-posts-skeletons"

export interface RouteSkeleton {
  /** The page's static AppShell title and description; none for a page titled by its data. */
  title?: string
  description?: string
  /** The page's content area as it will lay out once loaded. */
  content: ReactNode
}

const container = (width: string, children: ReactNode, gap = "gap-7") => (
  <div className={`flex w-full ${width} flex-col ${gap} px-4 lg:px-6`}>{children}</div>
)

/**
 * Titles are the pages' own copy (C-HOME-1/2, the slice copy objects). They
 * are repeated here as plain strings so the first-load skeleton stays free of
 * entity imports; a page test checks each title against the loaded page.
 */
const ROUTES: readonly [pattern: string, skeleton: () => RouteSkeleton][] = [
  ["/dashboard", () => ({ title: "Home", description: "What needs you, and what was sent today.", content: <DashboardSkeleton /> })],
  ["/profile", () => ({ title: "Career Profile", content: container("max-w-[960px]", <ProfileSkeleton />) })],
  ["/answers", () => ({ title: "Approved Answers", content: container("max-w-[760px]", <AnswersSkeleton />) })],
  ["/postings", () => ({ title: "Job Postings", content: <PostingsSkeleton /> })],
  [
    "/postings/:postingId",
    () => ({
      content: container(
        "max-w-[1120px]",
        <>
          <BreadcrumbSkeleton parentWidth="w-24" />
          <PostingDetailSkeleton />
        </>,
        "gap-4"
      ),
    }),
  ],
  ["/sources", () => ({ title: "Job Sources", content: container("max-w-[1120px]", <JobSourcesSkeleton />) })],
  [
    "/existing-applications",
    () => ({
      title: "Existing applications",
      description: "Jobs you applied to before Eve, so it never applies to them twice.",
      content: container("max-w-[1120px]", <ExistingApplicationsSkeleton />),
    }),
  ],
  ["/applications", () => ({ title: "Applications", content: container("max-w-[1120px]", <ApplicationsListSkeleton />, "gap-4") })],
  [
    "/applications/:applicationId",
    () => ({
      content: container(
        "max-w-[1120px]",
        <>
          <BreadcrumbSkeleton parentWidth="w-20" />
          <ApplicationDetailSkeleton />
        </>,
        "gap-4"
      ),
    }),
  ],
  ["/documents", () => ({ title: "Documents", content: container("max-w-[1120px]", <DocumentsListSkeleton />, "gap-4") })],
  ["/stack-posts", () => ({ title: "Stack posts", content: container("max-w-[1120px]", <StackPostsSkeleton />) })],
  [
    "/activation",
    () => ({
      title: "Activation Gate",
      content: (
        <div className="flex flex-col gap-6 px-4 lg:px-6">
          <GateStatusCardSkeleton />
          <SampleTabsSkeleton />
        </div>
      ),
    }),
  ],
  [
    "/activation/:applicationId",
    () => ({
      content: container(
        "mx-auto max-w-[1280px]",
        <>
          <BreadcrumbSkeleton parentWidth="w-28" />
          <SampleReviewSkeleton />
        </>,
        "gap-4"
      ),
    }),
  ],
  ["/blocked", () => ({ title: "Blocked Applications", content: <div className="flex flex-col gap-6 px-4 lg:px-6"><BlockedSkeleton /></div> })],
  ["/uncertain", () => ({ title: "Uncertain Submissions", content: <div className="flex flex-col gap-3 px-4 lg:px-6"><UncertainSkeleton /></div> })],
  ["/settings", () => ({ title: "Settings", content: container("max-w-[960px]", <SettingsSkeleton />) })],
  ["/privacy", () => ({ title: "Data and privacy", content: container("max-w-[960px]", <PrivacySkeleton />) })],
]

/** The skeleton for the dashboard page at `pathname`, or null for a path with no page skeleton. */
export function routeSkeleton(pathname: string): RouteSkeleton | null {
  for (const [pattern, skeleton] of ROUTES) {
    if (matchPath({ path: pattern, end: true }, pathname)) return skeleton()
  }
  return null
}
