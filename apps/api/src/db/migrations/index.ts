import type { Migration } from "kysely/migration"

import * as dashboardAuth from "./0001-dashboard-auth.js"
import * as careerProfile from "./0002-career-profile.js"
import * as salaryAmountMax from "./0003-salary-amount-max.js"
import * as discovery from "./0004-discovery.js"
import * as applicationsDocuments from "./0005-applications-documents.js"
import * as submission from "./0006-submission.js"
import * as submissionReview from "./0007-submission-review.js"
import * as submissionRepair from "./0008-submission-repair.js"
import * as notificationSender from "./0009-notification-sender.js"
import * as costCeiling from "./0010-cost-ceiling.js"
import * as postingsPagingFilter from "./0011-postings-paging-filter.js"
import * as jobCriteria from "./0012-job-criteria.js"
import * as stackPosts from "./0013-stack-posts.js"
import * as accessRequest from "./0014-access-request.js"
import { type MultiCandidateContext, multiCandidateMigration } from "./0015-multi-candidate.js"
import * as rowLevelSecurity from "./0016-row-level-security.js"
import * as ownerPreferences from "./0017-owner-preferences.js"
import * as candidatePosting from "./0018-candidate-posting.js"

/** Migrations that need nothing from the environment. */
const STATIC_MIGRATIONS: Record<string, Migration> = {
  "0001-dashboard-auth": dashboardAuth,
  "0002-career-profile": careerProfile,
  "0003-salary-amount-max": salaryAmountMax,
  "0004-discovery": discovery,
  "0005-applications-documents": applicationsDocuments,
  "0006-submission": submission,
  "0007-submission-review": submissionReview,
  "0008-submission-repair": submissionRepair,
  "0009-notification-sender": notificationSender,
  "0010-cost-ceiling": costCeiling,
  "0011-postings-paging-filter": postingsPagingFilter,
  "0012-job-criteria": jobCriteria,
  "0013-stack-posts": stackPosts,
  "0014-access-request": accessRequest,
}

/**
 * Every migration, in order. Listing them statically keeps the compiled
 * output free of filesystem lookups. Never rename or reorder an entry.
 * 0012 is EPIC-0004 (job criteria); 0013 is EPIC-0005 (stack posts); 0014 is
 * EPIC-0003 (access requests, merged first); EPIC-0002 A1 is 0015 to 0018.
 * D19 (r5-addendum): no number is reserved, merge order decides, and a
 * migration that has run on production is never renamed.
 */
export function migrationsFor(context: MultiCandidateContext): Record<string, Migration> {
  return { ...STATIC_MIGRATIONS, "0015-multi-candidate": multiCandidateMigration(context), "0016-row-level-security": rowLevelSecurity, "0017-owner-preferences": ownerPreferences, "0018-candidate-posting": candidatePosting }
}

/** With no bound owner `sub`: enough for an empty database (a fresh install or a test template). */
export const migrations: Record<string, Migration> = migrationsFor({ operatorGoogleSub: undefined })
