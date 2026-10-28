import { Controller, Get, Header } from "@nestjs/common"
import type { MeResponse } from "@eve/contracts"

import { CandidateIdentityRepository } from "../auth/candidate-identity.repository.js"
import { CurrentSession } from "../auth/current-session.decorator.js"
import type { ActiveSession } from "../auth/session.service.js"
import { ApiException } from "../http/api-exception.js"
import { capabilityFor } from "../shared/converted-features.js"

/**
 * `GET /v1/me` (EPIC-0002 A2, architecture r4 "API fields the dashboard
 * needs"): the session Candidate's ID, email, role and capabilities. Reads only
 * the caller's identity row.
 */
@Controller("v1/me")
export class MeController {
  constructor(private readonly identities: CandidateIdentityRepository) {}

  @Get()
  @Header("cache-control", "no-store")
  async me(@CurrentSession() session: ActiveSession): Promise<MeResponse> {
    const row = await this.identities.identity(session.candidateId)
    if (!row) throw new ApiException("unauthenticated")
    const isOperator = row.role === "operator"
    return {
      candidateId: row.id,
      email: row.email,
      isOperator,
      capabilities: {
        submission: capabilityFor("submission", isOperator),
        notifications: capabilityFor("notifications", isOperator),
        spend: capabilityFor("spend", isOperator),
      },
    }
  }
}
