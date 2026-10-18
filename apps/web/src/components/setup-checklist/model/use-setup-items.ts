import { useQueries } from "@tanstack/react-query"

import { aiProviderQueryOptions } from "@/entities/ai-provider"
import { approvedAnswersQueryOptions, salaryQueryOptions } from "@/entities/approved-answer"
import { careerProfileQueryOptions } from "@/entities/career-profile"
import { deriveSetupItems, type SetupItem } from "./setup-items"

/** The checklist items, or null while any of their data is loading or failed. */
export function useSetupItems(): { items: SetupItem[] | null; isError: boolean; retry: () => void } {
  return useQueries({
    queries: [
      aiProviderQueryOptions(),
      careerProfileQueryOptions(),
      approvedAnswersQueryOptions(),
      salaryQueryOptions(),
    ],
    combine: ([aiProvider, careerProfile, answers, salary]) => ({
      items:
        aiProvider.data && careerProfile.data && answers.data && salary.data
          ? deriveSetupItems({
              aiProvider: aiProvider.data,
              careerProfile: careerProfile.data,
              answers: answers.data,
              salary: salary.data,
            })
          : null,
      isError: [aiProvider, careerProfile, answers, salary].some((query) => query.isError),
      retry: () => {
        for (const query of [aiProvider, careerProfile, answers, salary]) if (query.isError) void query.refetch()
      },
    }),
  })
}
