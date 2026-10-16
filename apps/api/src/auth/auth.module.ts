import { Module } from "@nestjs/common"
import { APP_GUARD } from "@nestjs/core"

import { AuthController } from "./auth.controller.js"
import { AuthGuard } from "./auth.guard.js"
import { GoogleOidcClient } from "./google-oidc.client.js"
import { SessionController } from "./session.controller.js"
import { SessionRepository } from "./session.repository.js"
import { SessionService } from "./session.service.js"
import { SignInAttemptRepository } from "./sign-in-attempt.repository.js"
import { SignInService } from "./sign-in.service.js"

@Module({
  controllers: [AuthController, SessionController],
  providers: [
    GoogleOidcClient,
    SessionRepository,
    SignInAttemptRepository,
    SessionService,
    SignInService,
    { provide: APP_GUARD, useClass: AuthGuard },
  ],
})
export class AuthModule {}
