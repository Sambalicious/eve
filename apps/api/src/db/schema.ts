import type { ColumnType, Generated } from "kysely"

export interface DashboardSessionTable {
  /** SHA-256 (hex) of the session ID held in the cookie. The raw ID is never stored. */
  id_hash: string
  csrf_token: string
  google_sub: string
  created_at: Generated<Date>
  last_active_at: Date
}

export interface SignInAttemptTable {
  /** SHA-256 (hex) of the attempt ID held in the short-lived attempt cookie. */
  id_hash: string
  state: string
  nonce: string
  code_verifier: string
  return_path: string
  created_at: Date
}

export interface AiProviderApprovalTable {
  provider: "anthropic"
  approved_at: Date
  /** `date` column; pg returns it as a Date at UTC midnight. */
  terms_checked_on: Date | string
  training_line: string
  retention_line: string
  whats_sent_line: string
}

export type AiCallStatus = "started" | "succeeded" | "invalid_output" | "provider_error" | "timed_out"

export interface AiCallTable {
  id: string
  purpose: string
  provider: string
  model: string
  status: AiCallStatus
  input_tokens: number | null
  output_tokens: number | null
  cache_read_input_tokens: number | null
  cache_creation_input_tokens: number | null
  resume_upload_id: string | null
  started_at: Date
  finished_at: Date | null
}

export type ResumeUploadStatus = "drafting" | "drafted" | "failed"

export interface ResumeUploadTable {
  id: string
  original_filename: string
  media_type: string
  byte_size: number
  sha256: string
  /** Server-generated file name inside RESUME_STORAGE_DIR; never derived from the upload. */
  storage_name: string
  status: ResumeUploadStatus
  failure_reason: string | null
  started_at: Date
  finished_at: Date | null
}

export type CareerProfileVersionStatus = "draft" | "approved" | "replaced"

/** Stored shape of a section; mirrors the contract's CareerProfileSection. */
export type StoredSection = {
  id: string
  kind: "experience" | "education" | "skills" | "summary" | "other"
  title: string
  organization: string | null
  period: string | null
  sourceQuote: string | null
  facts: { id: string; text: string; sourceQuote: string | null }[]
}

export interface CareerProfileVersionTable {
  version: number
  status: CareerProfileVersionStatus
  source: "resume" | "edit"
  resume_upload_id: string | null
  sections: ColumnType<StoredSection[], string, string>
  rejected_fact_count: Generated<number>
  created_at: Date
  approved_at: Date | null
}

export interface ApprovedAnswerTable {
  id: string
  answer_group: "standard" | "sensitive" | "custom"
  topic: string | null
  skill: string | null
  question: string | null
  answer_key: string
  value: string
  created_at: Date
  updated_at: Date
}

export interface GrossSalaryAnswerTable {
  kind: "gross_salary_policy" | "current_salary"
  /** numeric(12,2): pg returns a string. */
  amount: ColumnType<string, string, string>
  currency: string
  period: "year" | "month"
  updated_at: Date
}

export interface PreferredNetPayTable {
  singleton: Generated<boolean>
  amount: ColumnType<string, string, string>
  currency: string
  updated_at: Date
}

export interface CandidateSettingTable {
  singleton: Generated<boolean>
  work_authorization: string
  updated_at: Generated<Date>
}

export interface Database {
  dashboard_session: DashboardSessionTable
  sign_in_attempt: SignInAttemptTable
  ai_provider_approval: AiProviderApprovalTable
  ai_call: AiCallTable
  resume_upload: ResumeUploadTable
  career_profile_version: CareerProfileVersionTable
  approved_answer: ApprovedAnswerTable
  gross_salary_answer: GrossSalaryAnswerTable
  preferred_net_pay: PreferredNetPayTable
  candidate_setting: CandidateSettingTable
}
