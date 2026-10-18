import type { AiProvider } from "@/entities/ai-provider"
import type { ApprovedAnswer, SalaryAnswers } from "@/entities/approved-answer"
import type { CareerProfile } from "@/entities/career-profile"

/** One checklist row's state: done, or the link label, or blocked by another item. */
export type SetupItemState = "done" | "start" | "continue" | "needs-anthropic"

export interface SetupItem {
  readonly id: "ai-provider" | "career-profile" | "approved-answers"
  readonly label: string
  readonly href: string
  readonly requiredForAutomaticSubmission: boolean
  readonly state: SetupItemState
}

export interface SetupData {
  readonly aiProvider: AiProvider
  readonly careerProfile: CareerProfile
  readonly answers: readonly ApprovedAnswer[]
  readonly salary: SalaryAnswers
}

/**
 * Items 1 to 3 of the F1 checklist, the ones slice 2 can derive from the API
 * (api-contract.md, Notes for the Frontend Engineer). Items 4 to 7 belong to
 * later slices and have no endpoints yet.
 */
export function deriveSetupItems({ aiProvider, careerProfile, answers, salary }: SetupData): SetupItem[] {
  const isApproved = aiProvider.approval !== null
  return [
    {
      id: "ai-provider",
      label: "Approve Anthropic as your AI provider",
      href: "/privacy#ai-provider",
      requiredForAutomaticSubmission: false,
      state: isApproved ? "done" : "start",
    },
    {
      id: "career-profile",
      label: "Upload your resume and approve your Career Profile",
      href: "/profile",
      requiredForAutomaticSubmission: true,
      state: careerProfileState(careerProfile, isApproved),
    },
    {
      id: "approved-answers",
      label: "Add Approved Answers and your gross-salary policy",
      href: "/answers",
      requiredForAutomaticSubmission: false,
      state: answersState(answers, salary),
    },
  ]
}

function careerProfileState(profile: CareerProfile, isAiProviderApproved: boolean): SetupItemState {
  if (profile.inUse) return "done"
  if (profile.draft || profile.drafting) return "continue"
  return isAiProviderApproved ? "start" : "needs-anthropic"
}

/** Done once there is at least one Approved Answer and a gross-salary policy, as the item's label says. */
function answersState(answers: readonly ApprovedAnswer[], salary: SalaryAnswers): SetupItemState {
  const hasAnswers = answers.length > 0
  const hasPolicy = salary.grossSalaryPolicy !== null
  if (hasAnswers && hasPolicy) return "done"
  return hasAnswers || hasPolicy ? "continue" : "start"
}
