import { Module } from "@nestjs/common"

import { JobCriteriaController } from "./job-criteria.controller.js"
import { JobCriteriaRepository } from "./job-criteria.repository.js"
import { JobCriteriaService } from "./job-criteria.service.js"

/** EPIC-0004: the Candidate's Job criteria and the save-time re-decision. api process only. */
@Module({
  controllers: [JobCriteriaController],
  providers: [JobCriteriaRepository, JobCriteriaService],
})
export class JobCriteriaModule {}
