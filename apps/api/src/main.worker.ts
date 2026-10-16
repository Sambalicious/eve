import "reflect-metadata"

import { NestFactory } from "@nestjs/core"

import { parseWorkerConfig } from "./worker/worker.config.js"
import { WorkerModule } from "./worker/worker.module.js"

const app = await NestFactory.createApplicationContext(
  WorkerModule.forRoot(parseWorkerConfig(process.env))
)
app.enableShutdownHooks()
await app.init()
