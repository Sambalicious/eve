import { Module } from "@nestjs/common"

import { AiModule } from "../ai/ai.module.js"
import { ApplicationsController, AtsMinimumController, CandidateContactController, DocumentsListController } from "./documents.controller.js"
import { DocumentSweep } from "./document-sweep.js"
import { DocumentsRepository } from "./documents.repository.js"
import { DocumentsService } from "./documents.service.js"

/** Slice 4: Applications (prepared) and Tailored Documents (AC 5). Api only: the hourly DocumentSweep needs the read-write document volume (E4.4). */
@Module({
  imports: [AiModule],
  controllers: [ApplicationsController, DocumentsListController, CandidateContactController, AtsMinimumController],
  providers: [DocumentsRepository, DocumentsService, DocumentSweep],
})
export class DocumentsModule {}
