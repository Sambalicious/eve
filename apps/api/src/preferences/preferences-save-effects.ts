import { Injectable } from "@nestjs/common"
import type { PreferencesValues } from "@eve/contracts"

import type { CandidateTx } from "../db/tenant-database.js"

export type SavedVersion = Readonly<{
  candidateId: string
  /** The version this save wrote. */
  version: number
  /** The values it replaced; null for the first save (version 1). */
  previous: PreferencesValues | null
  values: PreferencesValues
}>

/**
 * The seam for what a save does besides storing the record. It runs inside
 * the save's transaction, after `job_preferences_version` V and
 * `job_preferences` are written and while the head row is held FOR UPDATE, so
 * a failure here rolls the save back too (R6-AC11).
 *
 * B1 unit 2 stores the record only, so this does nothing. Unit 5 adds the
 * keyword and family re-decision of the Candidate's `candidate_posting` rows
 * here (contract "Side effects" step 2, stamping `preferences_version = V`).
 * Unit 7 adds the lock order (architecture.r6 "Lock order and SEC-014"):
 * `job_preferences` FOR UPDATE is already the first lock this transaction
 * takes, before any `candidate_posting` row.
 */
@Injectable()
export class PreferencesSaveEffects {
  /** Intentionally empty until B1 unit 5: the save stores the record only. */
  afterSave(trx: CandidateTx, saved: SavedVersion): Promise<void> {
    void trx
    void saved
    return Promise.resolve()
  }
}
