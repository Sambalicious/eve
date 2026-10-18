import fastifyCookie from "@fastify/cookie"
import fastifyMultipart from "@fastify/multipart"
import { RESUME_MAX_BYTES } from "@job-assistant/contracts"
import type { INestApplication } from "@nestjs/common"
import { FastifyAdapter, type NestFastifyApplication } from "@nestjs/platform-fastify"

/** Shared Fastify setup for the api entry point and HTTP tests. */
export function createFastifyAdapter(): FastifyAdapter {
  return new FastifyAdapter({ logger: false })
}

export async function configureHttpApp(app: NestFastifyApplication): Promise<INestApplication> {
  await app.register(fastifyCookie)
  // Only the resume upload reads multipart. One file, no other fields, 5 MB.
  await app.register(fastifyMultipart, {
    limits: { files: 1, fields: 0, parts: 1, fileSize: RESUME_MAX_BYTES, headerPairs: 50 },
    throwFileSizeLimit: true,
  })
  app.enableShutdownHooks()
  return app
}
