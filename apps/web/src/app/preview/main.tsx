/**
 * Designer preview entry (dev only). Starts an MSW service worker with the
 * contract fakes for the chosen scenario, then boots the real app. Loaded only
 * by `preview.html`, which the dev server serves for app paths when
 * `EVE_PREVIEW=1`; `vite build` never includes it.
 */
import { setupWorker } from "msw/browser"

// Direct module imports: the testing index also loads the msw/node server, which can't run in a browser.
// contract-handlers comes first, as in the testing index: it imports the other fakes, which only call it lazily.
import { logoutEndpoint, signedInSession } from "@/shared/testing/contract-handlers"
import { createCareerSetupApi } from "@/shared/testing/career-setup-api"
import { createControlsApi } from "@/shared/testing/controls-api"
import { createDiscoveryApi } from "@/shared/testing/discovery-api"
import { createDocumentsApi } from "@/shared/testing/documents-api"
import { createHiringSearchInputsApi, OPERATOR_PREFERENCES } from "@/shared/testing/hiring-search-inputs-api"
import { createStackPostsApi } from "@/shared/testing/stack-posts-api"
import { freshNotificationHandlers } from "@/shared/testing/notifications-api"
import { createSubmissionApi } from "@/shared/testing/submission-api"
import { createPreferencesApi } from "@/shared/testing/preferences-api"
import { previewCareer, scenarios, type ScenarioName } from "./scenarios"

const SCENARIO_KEY = "eve-preview-scenario"

function chosenScenario(): ScenarioName {
  const fromUrl = new URLSearchParams(window.location.search).get("scenario")
  const name = fromUrl ?? sessionStorage.getItem(SCENARIO_KEY) ?? "board"
  const valid = (name in scenarios ? name : "board") as ScenarioName
  sessionStorage.setItem(SCENARIO_KEY, valid)
  return valid
}

async function start() {
  const name = chosenScenario()
  const scenario = scenarios[name]
  const discovery = createDiscoveryApi(scenario.discovery)
  const documents = createDocumentsApi()
  const worker = setupWorker(
    signedInSession,
    logoutEndpoint,
    ...createCareerSetupApi({ ...previewCareer, ...("career" in scenario ? scenario.career : {}) }).handlers,
    ...createControlsApi().handlers,
    ...discovery.handlers,
    ...documents.handlers,
    ...createSubmissionApi(documents).handlers,
    ...createStackPostsApi("stack" in scenario ? scenario.stack : {}).handlers,
    ...createHiringSearchInputsApi({ preferences: OPERATOR_PREFERENCES }).handlers,
    ...freshNotificationHandlers,
    ...createPreferencesApi({ now: () => new Date(), ...("preferences" in scenario ? scenario.preferences : {}) }).handlers
  )
  await worker.start({ quiet: true })
  // Drop the scenario parameter so the app sees its own URL; the choice stays in sessionStorage for reloads.
  const url = new URL(window.location.href)
  url.searchParams.delete("scenario")
  window.history.replaceState(null, "", `${url.pathname}${url.search}${url.hash}`)
  console.info(`[preview] scenario "${name}": ${scenario.description}`)
  if (url.pathname === "/preview/step-3") return (await import("./step3-mount")).mountStep3()
  await import("@/app/main")
}

void start()
