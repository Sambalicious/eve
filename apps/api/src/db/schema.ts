import type { Generated } from "kysely"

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

export interface Database {
  dashboard_session: DashboardSessionTable
  sign_in_attempt: SignInAttemptTable
}
