import { z } from "zod"

import { type AnthropicConfig, anthropicConfig } from "../config/env.js"

const workerEnvSchema = z.object({
  DATABASE_URL: z.url({ protocol: /^postgres(ql)?$/ }),
  /** Slice 3: posting evaluation goes through ModelGateway in the worker. Optional, as in the api. */
  ANTHROPIC_API_KEY: z.string().trim().min(1).optional(),
  ANTHROPIC_MODEL: z.string().trim().min(1).default("claude-haiku-5-5"),
})

export type WorkerConfig = Readonly<{ databaseUrl: string; anthropic: AnthropicConfig }>

/** The worker needs the database and the Anthropic settings; it must not require dashboard OAuth secrets. */
export function parseWorkerConfig(env: Readonly<Record<string, string | undefined>>): WorkerConfig {
  const result = workerEnvSchema.safeParse(env)
  if (!result.success) {
    const keys = [...new Set(result.error.issues.map((issue) => issue.path.join(".")))]
    throw new Error(`Invalid or missing environment variables: ${keys.join(", ")}`)
  }
  return {
    databaseUrl: result.data.DATABASE_URL,
    anthropic: anthropicConfig(result.data.ANTHROPIC_API_KEY, result.data.ANTHROPIC_MODEL),
  }
}
