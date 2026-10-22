import { Injectable } from "@nestjs/common"
import type { NotificationEmailType, NotificationStatus } from "@eve/contracts"

import type { NotificationKind } from "../db/schema.js"
import { NotificationRepository } from "./notification.repository.js"

const EMAIL_TYPE: Readonly<Record<Exclude<NotificationKind, "uncertain" | "cost_pause">, NotificationEmailType>> = {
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
    const [senderConfigured, pendingCount, failure, costPause] = await Promise.all([
      this.repository.senderConfigured(),
      this.repository.pendingCount(),
      this.repository.latestFailure(["confirmed", "blocked", "daily_summary"]),
      this.repository.latestFailure(["cost_pause"]),
    ])
    return {
      senderConfigured,
      pendingCount,
      latestFailure:
        failure && failure.kind !== "uncertain" && failure.kind !== "cost_pause"
          ? { failedAt: failure.last_failed_at.toISOString(), emailType: EMAIL_TYPE[failure.kind], applicationId: failure.application_id, watDay: failure.local_day }
          : null,
      costPauseEmailFailedAt: costPause ? costPause.last_failed_at.toISOString() : null,
    }
  }
}
