import fastifyCookie from "@fastify/cookie"
import type { INestApplication } from "@nestjs/common"
import { FastifyAdapter, type NestFastifyApplication } from "@nestjs/platform-fastify"

/** Shared Fastify setup for the api entry point and HTTP tests. */
export function createFastifyAdapter(): FastifyAdapter {
  return new FastifyAdapter({ logger: false })
}

export async function configureHttpApp(app: NestFastifyApplication): Promise<INestApplication> {
  await app.register(fastifyCookie)
  app.enableShutdownHooks()
  return app
}
