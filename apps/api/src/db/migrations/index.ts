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
import * as applyAnyway from "./0015-apply-anyway.js"

/**
 * Every migration, in order. Listing them statically keeps the compiled
 * output free of filesystem lookups. Never rename or reorder an entry.
 */
export const migrations: Record<string, Migration> = {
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
  "0015-apply-anyway": applyAnyway,
}
