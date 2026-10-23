import { Injectable } from "@nestjs/common"
import type { NotificationEmailType, NotificationStatus } from "@eve/contracts"

import type { NotificationKind } from "../db/schema.js"
import { NotificationRepository } from "./notification.repository.js"

/** EPIC-0003 kinds: reported in `accessRequests`, never in `pendingCount` or `latestFailure`. */
const ACCESS_REQUEST_KINDS = ["access_request", "access_request_cap"] as const satisfies readonly NotificationKind[]

type CandidateEmailKind = Extract<NotificationKind, "confirmed" | "blocked" | "daily_summary">
const EMAIL_TYPE: Readonly<Record<CandidateEmailKind, NotificationEmailType>> = {
  confirmed: "confirmed_submission",
  blocked: "blocked_application",
  daily_summary: "daily_summary",
}

/** `GET /v1/notifications/status` (C-NOTIFY-1). Never returns the Gmail address or app password (AC 7.6). */
@Injectable()
export class NotificationStatusService {
  constructor(private readonly repository: NotificationRepository) {}

  /** The session Candidate's outbox only; the sender flag is the shared singleton. */
  async status(): Promise<NotificationStatus> {
    const [senderConfigured, pendingCount, failure, costPause, access] = await Promise.all([
      this.repository.senderConfigured(),
      this.repository.pendingCount(ACCESS_REQUEST_KINDS),
      this.repository.latestFailure(["confirmed", "blocked", "daily_summary"]),
      this.repository.latestFailure(["cost_pause"]),
      this.repository.accessRequestCounts(),
    ])
    return {
      senderConfigured,
      pendingCount,
      latestFailure:
        failure && isCandidateEmailKind(failure.kind)
          ? { failedAt: failure.last_failed_at.toISOString(), emailType: EMAIL_TYPE[failure.kind], applicationId: failure.application_id, watDay: failure.local_day }
          : null,
      costPauseEmailFailedAt: costPause ? costPause.last_failed_at.toISOString() : null,
      // EPIC-0003 (7.11): counts only. Visible to every signed-in session until EPIC-0002 adds the Operator role (OQ7).
      accessRequests: { waiting: senderConfigured ? 0 : access.waiting, failed: access.failed },
    }
  }
}

function isCandidateEmailKind(kind: NotificationKind): kind is CandidateEmailKind {
  return Object.hasOwn(EMAIL_TYPE, kind)
}
