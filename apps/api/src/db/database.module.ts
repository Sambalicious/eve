import {
  Global,
  Inject,
  Injectable,
  Module,
  type OnApplicationShutdown,
} from "@nestjs/common"
import type { Kysely } from "kysely"

import { APP_CONFIG } from "../config/config.module.js"
import type { SharedRuntimeConfig } from "../config/env.js"
import { createDatabase } from "./create-database.js"
import { DATABASE } from "./database-token.js"
import type { Database } from "./schema.js"
import { TenantDatabase } from "./tenant-database.js"

export { DATABASE }

@Injectable()
class DatabaseLifecycle implements OnApplicationShutdown {
  constructor(@Inject(DATABASE) private readonly db: Kysely<Database>) {}

  async onApplicationShutdown(): Promise<void> {
    await this.db.destroy()
  }
}

@Global()
@Module({
  providers: [
    {
      provide: DATABASE,
      inject: [APP_CONFIG],
      useFactory: (config: SharedRuntimeConfig) => createDatabase(config.databaseUrl),
    },
    DatabaseLifecycle,
    TenantDatabase,
  ],
  exports: [DATABASE, TenantDatabase],
})
export class DatabaseModule {}
