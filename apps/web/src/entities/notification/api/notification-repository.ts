import { NOTIFICATION_STATUS_PATH, notificationStatusSchema, type NotificationStatus as NotificationStatusResponse } from "@eve/contracts"

import { apiRequest } from "@/shared/api"
import type { NotificationFailure, NotificationStatus } from "../model/notification"

export async function fetchNotificationStatus(): Promise<NotificationStatus> {
  const response = await apiRequest(NOTIFICATION_STATUS_PATH)
  return toNotificationStatus(notificationStatusSchema.parse(await response.json()))
}

function toNotificationStatus(body: NotificationStatusResponse): NotificationStatus {
  return { senderConfigured: body.senderConfigured, pendingCount: body.pendingCount, latestFailure: body.latestFailure && toFailure(body.latestFailure) }
}

/** The two Application emails open their Application; the daily summary has no page of its own, so it opens Home (api-contract v1.10.0). */
function toFailure(failure: NonNullable<NotificationStatusResponse["latestFailure"]>): NotificationFailure {
  return {
    failedAt: failure.failedAt,
    emailType: failure.emailType,
    targetPath: failure.applicationId ? `/applications/${failure.applicationId}` : "/dashboard",
  }
}
