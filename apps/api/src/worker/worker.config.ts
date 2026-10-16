import { z } from "zod"

const workerEnvSchema = z.object({
  DATABASE_URL: z.url({ protocol: /^postgres(ql)?$/ }),
})

export type WorkerConfig = Readonly<{ databaseUrl: string }>

/** The worker needs only the database; it must not require dashboard OAuth secrets. */
export function parseWorkerConfig(env: Readonly<Record<string, string | undefined>>): WorkerConfig {
  const result = workerEnvSchema.safeParse(env)
  if (!result.success) {
    const keys = [...new Set(result.error.issues.map((issue) => issue.path.join(".")))]
    throw new Error(`Invalid or missing environment variables: ${keys.join(", ")}`)
  }
  return { databaseUrl: result.data.DATABASE_URL }
}
