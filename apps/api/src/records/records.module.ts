import { Module } from "@nestjs/common"

import { RecordsController } from "./records.controller.js"
import { RecordsService } from "./records.service.js"

/** Manual Outcomes and deletion of detailed records (api only). */
@Module({
  controllers: [RecordsController],
  providers: [RecordsService],
})
export class RecordsModule {}
