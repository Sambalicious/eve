import { Module } from "@nestjs/common"

import { SubmissionRepository } from "../submission/submission.repository.js"
import { ExtensionController } from "./extension.controller.js"
import { ExtensionService } from "./extension.service.js"

/**
 * ADR 0016 slice 1: the endpoint the side-loaded browser extension calls to
 * fill a form in the Candidate's own tab. It reuses the submission module's
 * answer sources, and adds no write path of its own.
 */
@Module({
  controllers: [ExtensionController],
  providers: [ExtensionService, SubmissionRepository],
})
export class ExtensionModule {}
