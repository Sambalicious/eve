import { Body, Controller, Get, Header, HttpCode, Post } from "@nestjs/common"
import { type AiProviderResponse, approveAiProviderRequestSchema } from "@job-assistant/contracts"

import { parseRequest } from "../http/parse-body.js"
import { AiProviderService } from "./ai-provider.service.js"

@Controller("v1/ai-provider")
export class AiProviderController {
  constructor(private readonly service: AiProviderService) {}

  @Get()
  @Header("cache-control", "no-store")
  describe(): Promise<AiProviderResponse> {
    return this.service.describe()
  }

  /** The body names the terms version shown; a stale dashboard gets 400. */
  @Post("approval")
  @HttpCode(200)
  @Header("cache-control", "no-store")
  approve(@Body() body: unknown): Promise<AiProviderResponse> {
    parseRequest(approveAiProviderRequestSchema, body)
    return this.service.approve()
  }
}
