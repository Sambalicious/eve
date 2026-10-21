import { Inject, Injectable } from "@nestjs/common"
import type { Kysely, Selectable } from "kysely"

import { DATABASE } from "../db/database.module.js"
import type { ApprovedAnswerTable, Database } from "../db/schema.js"

export type ApprovedAnswerRow = Selectable<ApprovedAnswerTable>

const UNIQUE_VIOLATION = "23505"

@Injectable()
export class ApprovedAnswersRepository {
  constructor(@Inject(DATABASE) private readonly db: Kysely<Database>) {}

  list(): Promise<ApprovedAnswerRow[]> {
    return this.db
      .selectFrom("approved_answer")
      .selectAll()
      .orderBy("answer_group")
      .orderBy("created_at")
      .orderBy("id")
      .execute()
  }

  /** Returns undefined when an answer for the same question already exists. */
  async insert(row: Omit<ApprovedAnswerRow, "candidate_id">): Promise<ApprovedAnswerRow | undefined> {
    try {
      return await this.db.insertInto("approved_answer").values(row).returningAll().executeTakeFirstOrThrow()
    } catch (error) {
      if ((error as { code?: string }).code === UNIQUE_VIOLATION) return undefined
      throw error
    }
  }

  updateValue(id: string, value: string, updatedAt: Date): Promise<ApprovedAnswerRow | undefined> {
    return this.db
      .updateTable("approved_answer")
      .set({ value, updated_at: updatedAt })
      .where("id", "=", id)
      .returningAll()
      .executeTakeFirst()
  }

  async delete(id: string): Promise<boolean> {
    const result = await this.db.deleteFrom("approved_answer").where("id", "=", id).executeTakeFirst()
    return result.numDeletedRows > 0n
  }
}
