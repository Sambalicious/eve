import { Inject, Injectable } from "@nestjs/common"
import type { Kysely, Selectable } from "kysely"

import { DATABASE } from "../db/database.module.js"
import type { Database, GrossSalaryAnswerTable, PreferredNetPayTable } from "../db/schema.js"

export type GrossKind = GrossSalaryAnswerTable["kind"]
export type GrossRow = Selectable<GrossSalaryAnswerTable>
export type NetRow = Selectable<PreferredNetPayTable>

/**
 * Gross figures and the preferred net pay live in different tables. Nothing that
 * reads a gross figure can select the net row (AC 1.4).
 */
@Injectable()
export class SalaryRepository {
  constructor(@Inject(DATABASE) private readonly db: Kysely<Database>) {}

  findGross(kind: GrossKind): Promise<GrossRow | undefined> {
    return this.db.selectFrom("gross_salary_answer").selectAll().where("kind", "=", kind).executeTakeFirst()
  }

  async upsertGross(row: Omit<GrossRow, "amount" | "candidate_id"> & { amount: string }): Promise<void> {
    await this.db
      .insertInto("gross_salary_answer")
      .values(row)
      .onConflict((oc) =>
        oc.columns(["candidate_id", "kind"]).doUpdateSet({
          amount: row.amount,
          currency: row.currency,
          period: row.period,
          updated_at: row.updated_at,
        })
      )
      .execute()
  }

  async deleteGross(kind: GrossKind): Promise<void> {
    await this.db.deleteFrom("gross_salary_answer").where("kind", "=", kind).execute()
  }

  findNet(): Promise<NetRow | undefined> {
    return this.db.selectFrom("preferred_net_pay").selectAll().executeTakeFirst()
  }

  async upsertNet(amount: string, currency: string, updatedAt: Date): Promise<void> {
    await this.db
      .insertInto("preferred_net_pay")
      .values({ amount, currency, updated_at: updatedAt })
      .onConflict((oc) => oc.column("candidate_id").doUpdateSet({ amount, currency, updated_at: updatedAt }))
      .execute()
  }

  async deleteNet(): Promise<void> {
    await this.db.deleteFrom("preferred_net_pay").execute()
  }

  async readWorkAuthorization(): Promise<string> {
    const row = await this.db.selectFrom("candidate_setting").select("work_authorization").executeTakeFirstOrThrow()
    return row.work_authorization
  }

  async writeWorkAuthorization(value: string, updatedAt: Date): Promise<void> {
    await this.db.updateTable("candidate_setting").set({ work_authorization: value, updated_at: updatedAt }).execute()
  }
}
