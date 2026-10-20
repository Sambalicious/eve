import { Inject, Injectable } from "@nestjs/common"

import { APP_CONFIG } from "../../config/config.module.js"
import type { SharedRuntimeConfig } from "../../config/env.js"
import { AiProviderRepository } from "../../ai/ai-provider.repository.js"
import { ModelGateway } from "../../ai/model-gateway.js"
import { FORM_AGENT_LIMITS, FORM_AGENT_PURPOSE, type FormAgentInput, type FormAgentModel, type FormAgentResult, agentStepSchema, runFormAgent } from "./form-agent.js"

/**
 * Runs the form agent through ModelGateway (approval check, metering, one
 * provider request per step, Mastra structured output). With no approved
 * provider or no key it is unavailable, so leftover required fields block as
 * Missing Approved Answer before any slot is claimed (PRD 1.2 zero-call state).
 */
@Injectable()
export class FormAgentRunner {
  constructor(
    private readonly gateway: ModelGateway,
    private readonly approvals: AiProviderRepository,
    @Inject(APP_CONFIG) private readonly config: SharedRuntimeConfig
  ) {}

  async available(): Promise<boolean> {
    return this.config.anthropic.readApiKey() !== undefined && (await this.approvals.findApproval()) !== undefined
  }

  run(applicationId: string, input: Omit<FormAgentInput, "model">): Promise<FormAgentResult> {
    const model: FormAgentModel = {
      next: (request) =>
        this.gateway.generateObject({
          purpose: FORM_AGENT_PURPOSE,
          system: request.system,
          prompt: request.prompt,
          schema: agentStepSchema,
          maxOutputTokens: request.maxOutputTokens,
          timeoutMs: FORM_AGENT_LIMITS.stepTimeoutMs,
          applicationId,
        }),
    }
    return runFormAgent({ ...input, model })
  }
}
