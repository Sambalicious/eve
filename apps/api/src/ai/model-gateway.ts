import { randomUUID } from "node:crypto"

import { Inject, Injectable } from "@nestjs/common"
import type { z } from "zod"

import { APP_CONFIG } from "../config/config.module.js"
import type { SharedRuntimeConfig } from "../config/env.js"
import { CLOCK, type Clock } from "../shared/clock.js"
import { AiCallRepository, NO_USAGE } from "./ai-call.repository.js"
import { AiProviderRepository } from "./ai-provider.repository.js"
import { INVALID_OUTPUT, MODEL_CLIENT, type ModelClient } from "./model-client.js"

export type GatewayRequest<Schema extends z.ZodType> = Readonly<{
  purpose: string
  system: string
  prompt: string
  schema: Schema
  maxOutputTokens: number
  timeoutMs: number
  resumeUploadId?: string
  jobPostingId?: string
  applicationId?: string
}>

/** Why no object came back. Each value is safe to store and show. */
export type GatewayFailure = "not_approved" | "not_configured" | "provider_error" | "invalid_output" | "timed_out"

export type GatewayResult<T> =
  | Readonly<{ ok: true; object: T }>
  | Readonly<{ ok: false; failure: GatewayFailure }>

/**
 * The only way career data reaches a model (ADR 0006). Order matters: approval
 * check, key check, metering row, one provider request, metering update. With no
 * approval the client is never called, so no request leaves the process.
 * The schema is re-checked here: backend code, not the model, decides validity.
 */
@Injectable()
export class ModelGateway {
  constructor(
    private readonly approvals: AiProviderRepository,
    private readonly calls: AiCallRepository,
    @Inject(MODEL_CLIENT) private readonly client: ModelClient,
    @Inject(APP_CONFIG) private readonly config: SharedRuntimeConfig,
    @Inject(CLOCK) private readonly clock: Clock
  ) {}

  async generateObject<Schema extends z.ZodType>(
    request: GatewayRequest<Schema>
  ): Promise<GatewayResult<z.output<Schema>>> {
    if (!(await this.approvals.findApproval())) return { ok: false, failure: "not_approved" }
    const apiKey = this.config.anthropic.readApiKey()
    if (apiKey === undefined) return { ok: false, failure: "not_configured" }

    const callId = randomUUID()
    await this.calls.start({
      id: callId,
      purpose: request.purpose,
      model: this.config.anthropic.model,
      resumeUploadId: request.resumeUploadId ?? null,
      jobPostingId: request.jobPostingId ?? null,
      applicationId: request.applicationId ?? null,
      startedAt: this.clock.now(),
    })
    const abort = new AbortController()
    const call = this.client.generateObject({
      apiKey,
      model: this.config.anthropic.model,
      system: request.system,
      prompt: request.prompt,
      schema: request.schema,
      maxOutputTokens: request.maxOutputTokens,
      abortSignal: abort.signal,
    })
    // The client may settle (or reject) after the deadline; that late result is
    // ignored on purpose so it can neither surface as an unhandled rejection nor
    // be used after the call was recorded as timed out.
    call.catch(() => undefined)
    const outcome = await settleWithin(call, request.timeoutMs)
    if (outcome.kind === "timed_out") {
      abort.abort()
      await this.calls.finish(callId, "timed_out", NO_USAGE, this.clock.now())
      return { ok: false, failure: "timed_out" }
    }
    if (outcome.kind === "rejected") {
      // The error may quote the request or response; it is dropped, never logged.
      await this.calls.finish(callId, "provider_error", NO_USAGE, this.clock.now())
      return { ok: false, failure: "provider_error" }
    }
    const result = outcome.value
    const parsed = result.object === INVALID_OUTPUT ? undefined : request.schema.safeParse(result.object)
    const valid = parsed?.success === true
    await this.calls.finish(callId, valid ? "succeeded" : "invalid_output", result.usage, this.clock.now())
    return valid ? { ok: true, object: parsed.data } : { ok: false, failure: "invalid_output" }
  }
}

type Settled<T> = { kind: "value"; value: T } | { kind: "rejected" } | { kind: "timed_out" }

/** Waits for `promise` up to `timeoutMs`, without ever rejecting. */
async function settleWithin<T>(promise: Promise<T>, timeoutMs: number): Promise<Settled<T>> {
  let timer: NodeJS.Timeout | undefined
  const deadline = new Promise<Settled<T>>((resolve) => {
    timer = setTimeout(() => resolve({ kind: "timed_out" }), timeoutMs)
  })
  try {
    return await Promise.race([
      promise.then(
        (value): Settled<T> => ({ kind: "value", value }),
        (): Settled<T> => ({ kind: "rejected" })
      ),
      deadline,
    ])
  } finally {
    clearTimeout(timer)
  }
}
