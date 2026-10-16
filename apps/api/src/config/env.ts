import { z } from "zod"

const DEFAULT_PORT = 3000

const envSchema = z.object({
  NODE_ENV: z.enum(["development", "test", "production"]).default("development"),
  HOST: z.string().min(1).default("0.0.0.0"),
  PORT: z.coerce.number().int().min(1).max(65535).default(DEFAULT_PORT),
  DATABASE_URL: z.url({ protocol: /^postgres(ql)?$/ }),
  /** Origin the Candidate's browser uses for the dashboard and /v1, e.g. https://jobs.example.com. */
  PUBLIC_ORIGIN: z
    .url({ protocol: /^https?$/ })
    .transform((value) => new URL(value).origin),
  GOOGLE_CLIENT_ID: z.string().min(1),
  GOOGLE_CLIENT_SECRET: z.string().min(1),
  /** ID token `sub` of the Google account bound to the Candidate at installation (ADR 0007). */
  CANDIDATE_GOOGLE_SUB: z.string().min(1),
})

export type AppConfig = Readonly<{
  nodeEnv: "development" | "test" | "production"
  host: string
  port: number
  databaseUrl: string
  publicOrigin: string
  googleClientId: string
  googleClientSecret: string
  candidateGoogleSub: string
}>

export class InvalidConfigError extends Error {
  constructor(readonly invalidKeys: readonly string[]) {
    super(`Invalid or missing environment variables: ${invalidKeys.join(", ")}`)
    this.name = "InvalidConfigError"
  }
}

/** Parses process environment once at boot. Error messages name keys, never values. */
export function parseConfig(env: Readonly<Record<string, string | undefined>>): AppConfig {
  const result = envSchema.safeParse(env)
  if (!result.success) {
    const keys = [...new Set(result.error.issues.map((issue) => issue.path.join(".")))]
    throw new InvalidConfigError(keys)
  }
  const parsed = result.data
  return {
    nodeEnv: parsed.NODE_ENV,
    host: parsed.HOST,
    port: parsed.PORT,
    databaseUrl: parsed.DATABASE_URL,
    publicOrigin: parsed.PUBLIC_ORIGIN,
    googleClientId: parsed.GOOGLE_CLIENT_ID,
    googleClientSecret: parsed.GOOGLE_CLIENT_SECRET,
    candidateGoogleSub: parsed.CANDIDATE_GOOGLE_SUB,
  }
}
