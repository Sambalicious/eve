import { Module } from "@nestjs/common"

import { AiModule } from "../ai/ai.module.js"
import { ApplicationsController, CandidateContactController, DocumentsListController } from "./documents.controller.js"
import { DocumentsRepository } from "./documents.repository.js"
import { DocumentsService } from "./documents.service.js"

/** Slice 4: Applications (prepared) and Tailored Documents (AC 5). */
@Module({
  imports: [AiModule],
  controllers: [ApplicationsController, DocumentsListController, CandidateContactController],
  providers: [DocumentsRepository, DocumentsService],
})
export class DocumentsModule {}
