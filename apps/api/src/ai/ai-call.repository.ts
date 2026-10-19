import { Inject, Injectable } from "@nestjs/common"
import type { Kysely } from "kysely"

import { DATABASE } from "../db/database.module.js"
import type { AiCallStatus, Database } from "../db/schema.js"

export type TokenUsage = Readonly<{
  inputTokens: number | null
  outputTokens: number | null
  cacheReadInputTokens: number | null
  cacheCreationInputTokens: number | null
}>

export const NO_USAGE: TokenUsage = {
  inputTokens: null,
  outputTokens: null,
  cacheReadInputTokens: null,
  cacheCreationInputTokens: null,
}

/** Per-call token metering. Rows hold no career data; the cost ceiling reads them later. */
@Injectable()
export class AiCallRepository {
  constructor(@Inject(DATABASE) private readonly db: Kysely<Database>) {}

  async start(call: {
    id: string
    purpose: string
    model: string
    resumeUploadId: string | null
    jobPostingId?: string | null
    applicationId?: string | null
    startedAt: Date
  }): Promise<void> {
    await this.db
      .insertInto("ai_call")
      .values({
        id: call.id,
        purpose: call.purpose,
        provider: "anthropic",
        model: call.model,
        status: "started",
        resume_upload_id: call.resumeUploadId,
        job_posting_id: call.jobPostingId ?? null,
        application_id: call.applicationId ?? null,
        started_at: call.startedAt,
      })
      .execute()
  }

  async finish(id: string, status: Exclude<AiCallStatus, "started">, usage: TokenUsage, finishedAt: Date): Promise<void> {
    await this.db
      .updateTable("ai_call")
      .set({
        status,
        input_tokens: usage.inputTokens,
        output_tokens: usage.outputTokens,
        cache_read_input_tokens: usage.cacheReadInputTokens,
        cache_creation_input_tokens: usage.cacheCreationInputTokens,
        finished_at: finishedAt,
      })
      .where("id", "=", id)
      .execute()
  }
}
