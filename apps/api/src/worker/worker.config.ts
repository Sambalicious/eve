import { z } from "zod"

import { type AnthropicConfig, anthropicConfig, optionalApiKeySchema } from "../config/env.js"

const workerEnvSchema = z.object({
  DATABASE_URL: z.url({ protocol: /^postgres(ql)?$/ }),
  /** Slice 3: posting evaluation goes through ModelGateway in the worker. Optional, as in the api. */
  ANTHROPIC_API_KEY: optionalApiKeySchema,
  ANTHROPIC_MODEL: z.string().trim().min(1).default("claude-haiku-5-5"),
  /** Slice 5: the submission service reads Tailored Document files to upload them. */
  DOCUMENT_STORAGE_DIR: z.string().trim().min(1).default("/data/documents"),
  /** ADR 0008: the Playwright MCP browser is off unless this is exactly "1". */
  SUBMISSION_BROWSER_ENABLED: z.string().optional(),
  SUBMISSION_BROWSER_MCP_URL: z.url({ protocol: /^https?$/ }).default("http://browser:8931/mcp"),
  SUBMISSION_UPLOAD_DIR: z.string().trim().min(1).default("/data/uploads"),
  SUBMISSION_UPLOAD_DIR_IN_BROWSER: z.string().trim().min(1).default("/home/node/uploads"),
  SUBMISSION_EGRESS_ALLOWLIST_FILE: z.string().trim().min(1).default("/data/egress/allowlist.txt"),
  /** Repair wave 3 (SEC-515): the form agent is off unless this is exactly "1" (default "0"). */
  SUBMISSION_FORM_AGENT_ENABLED: z.string().optional(),
  /** JSON object: application host -> reviewed extra hosts its form needs. */
  SUBMISSION_REVIEWED_HOSTS_FILE: z.string().trim().min(1).optional(),
})

export type BrowserConfig = Readonly<{
  mcpUrl: string
  uploadDir: string
  uploadDirInBrowser: string
  allowlistFile: string
  reviewedHostsFile: string | null
}>

export type WorkerConfig = Readonly<{
  databaseUrl: string
  anthropic: AnthropicConfig
  documentStorageDir: string
  /** Off unless SUBMISSION_FORM_AGENT_ENABLED=1. */
  formAgentEnabled?: boolean
  /** Null: no browser, so the worker cannot submit (the default). */
  browser?: BrowserConfig | null
}>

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
    documentStorageDir: result.data.DOCUMENT_STORAGE_DIR,
    formAgentEnabled: result.data.SUBMISSION_FORM_AGENT_ENABLED === "1",
    browser:
      result.data.SUBMISSION_BROWSER_ENABLED === "1"
        ? {
            mcpUrl: result.data.SUBMISSION_BROWSER_MCP_URL,
            uploadDir: result.data.SUBMISSION_UPLOAD_DIR,
            uploadDirInBrowser: result.data.SUBMISSION_UPLOAD_DIR_IN_BROWSER,
            allowlistFile: result.data.SUBMISSION_EGRESS_ALLOWLIST_FILE,
            reviewedHostsFile: result.data.SUBMISSION_REVIEWED_HOSTS_FILE ?? null,
          }
        : null,
  }
}
