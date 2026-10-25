import { screen } from "@testing-library/react"
import userEvent from "@testing-library/user-event"
import { DEFAULT_TARGET_ROLE_FAMILIES } from "@eve/contracts"

import {
  controls,
  createCareerSetupApi,
  createControlsApi,
  createDiscoveryApi,
  createStackPostsApi,
  server,
  signedInSession,
  type DiscoveryState,
} from "@/shared/testing"
import { renderApp } from "./test-app"

/**
 * Signs in, installs the Job criteria, controls, Stack posts and Job Postings
 * fakes (the last owns `POST /v1/job-postings/links`), then opens `path`
 * (default: the Hiring view).
 */
export function openHiring(
  options: { path?: string; discovery?: Partial<DiscoveryState> } = {}
) {
  const career = createCareerSetupApi({
    jobCriteria: {
      minCoreMatchPercent: 70,
      frameworks: [],
      technologies: [],
      targetRoleFamilies: [...DEFAULT_TARGET_ROLE_FAMILIES],
      seniorityFloor: "hide_entry_level",
      version: 1,
    },
  })
  const discovery = createDiscoveryApi(options.discovery)
  const stack = createStackPostsApi()
  const controlsApi = createControlsApi({
    controls: controls({ globalPaused: false }),
  })
  server.use(
    signedInSession,
    ...career.handlers,
    ...controlsApi.handlers,
    ...stack.handlers,
    ...discovery.handlers
  )
  const user = userEvent.setup({ delay: null })
  return {
    ...renderApp(options.path ?? "/stack-posts?view=hiring"),
    discovery,
    stack,
    user,
  }
}

export const checkRegion = () =>
  screen.findByRole("region", { name: "Check this job" })
export const applicationLink = () =>
  screen.findByRole("textbox", { name: "Application link" })
export const checkLink = () =>
  screen.getByRole("button", { name: "Check link" })

/** Paste requests the Job Postings fake recorded. */
export const pastes = (discovery: ReturnType<typeof createDiscoveryApi>) =>
  discovery.requests.filter((r) => r.path === "/v1/job-postings/links")
