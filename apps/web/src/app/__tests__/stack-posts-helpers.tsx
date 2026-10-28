import { screen, waitFor, within } from "@testing-library/react"
import userEvent from "@testing-library/user-event"
import { expect } from "vitest"
import type { JobCriteriaResponse } from "@eve/contracts"

import {
  controls,
  createCareerSetupApi,
  defaultJobCriteria,
  createControlsApi,
  createStackPostsApi,
  server,
  signedInSession,
  type ControlsApiState,
  type StackPostsApiState,
} from "@/shared/testing"
import { renderApp } from "./test-app"

/**
 * Signs in and installs the Job criteria, controls and Stack posts fakes, then
 * opens `path` (default `/stack-posts`). Criteria default to empty lists.
 */
export function openStackPosts(
  options: {
    path?: string
    criteria?: Pick<Partial<JobCriteriaResponse>, "frameworks" | "technologies">
    stack?: Partial<StackPostsApiState>
    globalPaused?: boolean
    controls?: Partial<ControlsApiState>
  } = {}
) {
  const career = createCareerSetupApi({
    jobCriteria: { ...defaultJobCriteria(), version: 1, ...options.criteria },
  })
  const controlsApi = createControlsApi({ controls: controls({ globalPaused: options.globalPaused ?? false }), ...options.controls })
  // OWN-1: the feeds responses carry the same global pause flag as the controls fake.
  const stack = createStackPostsApi({ globalPaused: controlsApi.state.controls.globalPaused, ...options.stack })
  server.use(signedInSession, ...career.handlers, ...controlsApi.handlers, ...stack.handlers)
  const user = userEvent.setup({ delay: null })
  return { ...renderApp(options.path ?? "/stack-posts"), career, stack, user }
}

export const region = (name: "Search links" | "Alert feeds" | "Posts") => screen.findByRole("region", { name })

export async function feedsRegion() {
  return region("Alert feeds")
}

/** The Alert feeds region once its data has loaded (the not-recorded panel or the recorded line is shown). */
export async function loadedFeeds() {
  const feeds = await feedsRegion()
  await waitFor(() =>
    expect(
      within(feeds).queryByText("You haven't recorded permitted use") ?? within(feeds).queryByText(/^Permitted use recorded/)
    ).not.toBeNull()
  )
  return feeds
}

/** The Posts region once its rows or its empty state are shown. */
export async function loadedPosts() {
  const posts = await region("Posts")
  await waitFor(() => expect(posts.querySelector("ol:not([aria-hidden]), h3")).not.toBeNull())
  return posts
}

/** The titles of the listed posts, in order. */
export function postTitles(posts: HTMLElement) {
  return within(posts).getAllByRole("listitem").map((li) => li.getAttribute("aria-label"))
}
