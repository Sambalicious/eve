import "reflect-metadata"

import { NestFactory } from "@nestjs/core"
import type { NestFastifyApplication } from "@nestjs/platform-fastify"

import { AppModule } from "./app.module.js"
import { parseConfig } from "./config/env.js"
import { configureHttpApp, createFastifyAdapter } from "./http/create-http-app.js"

const config = parseConfig(process.env)
const app = await NestFactory.create<NestFastifyApplication>(
  AppModule.forRoot(config),
  createFastifyAdapter(config)
)
await configureHttpApp(app, config)
await app.listen({ host: config.host, port: config.port })
