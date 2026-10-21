import { Inject, Injectable } from "@nestjs/common"
import type { NotificationEmailType, NotificationStatus } from "@eve/contracts"
import type { Kysely } from "kysely"

import { DATABASE } from "../db/database.module.js"
import type { Database, NotificationKind } from "../db/schema.js"
import { NotificationRepository } from "./notification.repository.js"

const EMAIL_TYPE: Readonly<Record<Exclude<NotificationKind, "uncertain" | "cost_pause">, NotificationEmailType>> = {
  confirmed: "confirmed_submission",
  blocked: "blocked_application",
  daily_summary: "daily_summary",
}

/** `GET /v1/notifications/status` (C-NOTIFY-1). Never returns the Gmail address or app password (AC 7.6). */
@Injectable()
export class NotificationStatusService {
  constructor(
    private readonly repository: NotificationRepository,
    @Inject(DATABASE) private readonly db: Kysely<Database>
  ) {}

  async status(): Promise<NotificationStatus> {
    const [sender, pending, failure, costPause] = await Promise.all([
      this.db.selectFrom("notification_sender_state").select("configured").executeTakeFirst(),
      this.db.selectFrom("notification_outbox").select((eb) => eb.fn.countAll<string>().as("count")).where("status", "in", ["pending", "sending"]).executeTakeFirstOrThrow(),
      this.repository.latestFailure(["confirmed", "blocked", "daily_summary"]),
      this.repository.latestFailure(["cost_pause"]),
    ])
    return {
      senderConfigured: sender?.configured ?? false,
      pendingCount: Number(pending.count),
      latestFailure:
        failure && failure.kind !== "uncertain" && failure.kind !== "cost_pause"
          ? { failedAt: failure.last_failed_at.toISOString(), emailType: EMAIL_TYPE[failure.kind], applicationId: failure.application_id, watDay: failure.local_day }
          : null,
      costPauseEmailFailedAt: costPause ? costPause.last_failed_at.toISOString() : null,
    }
  }
}
