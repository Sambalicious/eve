import { type DynamicModule, Module } from "@nestjs/common"
import { APP_FILTER } from "@nestjs/core"

import { AuthModule } from "./auth/auth.module.js"
import { ConfigModule } from "./config/config.module.js"
import type { AppConfig } from "./config/env.js"
import { DatabaseModule } from "./db/database.module.js"
import { HealthModule } from "./health/health.module.js"
import { ApiExceptionFilter } from "./http/api-exception.filter.js"
import { ClockModule } from "./shared/clock.js"

/** The `api` process: authenticated REST under /v1. */
@Module({})
export class AppModule {
  static forRoot(config: AppConfig): DynamicModule {
    return {
      module: AppModule,
      imports: [
        ConfigModule.forRoot(config),
        ClockModule,
        DatabaseModule,
        HealthModule,
        AuthModule,
      ],
      providers: [{ provide: APP_FILTER, useClass: ApiExceptionFilter }],
    }
  }
}
