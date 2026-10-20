import { Controller, Get, Header, HttpCode, Param, Post, Query } from "@nestjs/common"
import { type FormAnswersResponse, type PrepareSamplesResult, type SamplesResponse, type SubmissionSummary, sampleStateSchema } from "@job-assistant/contracts"
import { z } from "zod"

import { ApiException } from "../http/api-exception.js"
import { parseRequest } from "../http/parse-body.js"
import { SampleService } from "./sample.service.js"

/** Activation Gate samples, the dashboard counts and sample form answers (v1.7.0). Session- and CSRF-guarded globally. */
@Controller("v1")
export class SampleController {
  constructor(private readonly service: SampleService) {}

  @Get("samples")
  @Header("cache-control", "no-store")
  list(@Query("state") state: unknown): Promise<SamplesResponse> {
    return this.service.list(parseRequest(sampleStateSchema, state))
  }

  @Post("samples/prepare")
  @HttpCode(200)
  @Header("cache-control", "no-store")
  prepare(): Promise<PrepareSamplesResult> {
    return this.service.prepare()
  }

  @Get("submissions/summary")
  @Header("cache-control", "no-store")
  summary(): Promise<SubmissionSummary> {
    return this.service.summary()
  }

  @Get("applications/:id/form-answers")
  @Header("cache-control", "no-store")
  formAnswers(@Param("id") id: string): Promise<FormAnswersResponse> {
    if (!z.uuid().safeParse(id).success) throw new ApiException("not_found")
    return this.service.formAnswers(id)
  }
}
