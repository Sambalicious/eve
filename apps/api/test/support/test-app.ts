import type { INestApplication, Type } from "@nestjs/common"
import type { NestFastifyApplication } from "@nestjs/platform-fastify"
import { Test } from "@nestjs/testing"

import { AppModule } from "../../src/app.module.js"
import type { AppConfig } from "../../src/config/env.js"
import { configureHttpApp, createFastifyAdapter } from "../../src/http/create-http-app.js"
import { CLOCK } from "../../src/shared/clock.js"
import type { TestClock } from "./test-clock.js"

export const TEST_CLIENT_ID = "test-client.apps.googleusercontent.com"
export const TEST_CLIENT_SECRET = "test-client-secret"
export const PUBLIC_ORIGIN = "https://dashboard.test"
/** Google `sub` of "ada.okafor@gmail.com", bound to the Candidate at installation. */
export const CANDIDATE_SUB = "100000000000000000001"
export const CANDIDATE_EMAIL = "ada.okafor@gmail.com"
export const OTHER_SUB = "100000000000000000999"
export const OTHER_EMAIL = "someone.else@gmail.com"

export function testConfig(databaseUrl: string): AppConfig {
  return {
    nodeEnv: "test",
    host: "127.0.0.1",
    port: 0,
    databaseUrl,
    publicOrigin: PUBLIC_ORIGIN,
    googleClientId: TEST_CLIENT_ID,
    googleClientSecret: TEST_CLIENT_SECRET,
    candidateGoogleSub: CANDIDATE_SUB,
  }
}

/**
 * Boots the real api application on Fastify. Only the clock is replaced; extra
 * controllers let tests prove the global guard covers future /v1 routes.
 */
export async function createTestApp(options: {
  databaseUrl: string
  clock: TestClock
  extraControllers?: Type[]
}): Promise<INestApplication> {
  const moduleRef = await Test.createTestingModule({
    imports: [AppModule.forRoot(testConfig(options.databaseUrl))],
    controllers: options.extraControllers ?? [],
  })
    .overrideProvider(CLOCK)
    .useValue(options.clock)
    .compile()
  const app = moduleRef.createNestApplication<NestFastifyApplication>(createFastifyAdapter())
  await configureHttpApp(app)
  await app.init()
  await app.getHttpAdapter().getInstance().ready()
  return app
}
