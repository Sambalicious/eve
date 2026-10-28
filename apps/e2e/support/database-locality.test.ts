import { strict as assert } from "node:assert"
import { describe, it } from "node:test"

import { assertDisposableAdminUrl, REMOTE_DB_OPT_IN } from "./database-locality.ts"

/** SEC-P2-01: the fixtures run destructive superuser deletes, so the admin URL must be a local e2e database. */
describe("assertDisposableAdminUrl (SEC-P2-01)", () => {
  it("accepts a loopback e2e database", () => {
    for (const url of [
      "postgres://postgres:e2e-admin@127.0.0.1:55432/eve_e2e",
      "postgresql://u:p@localhost:5432/eve_e2e",
      "postgres://u:p@[::1]:5432/my_e2e_db",
      "postgres://u:p@LOCALHOST/eve_e2e?sslmode=disable",
    ]) {
      assert.doesNotThrow(() => assertDisposableAdminUrl(url, {}), url)
    }
  })

  it("refuses a remote host, a non-e2e database name or an unparsable URL", () => {
    for (const url of [
      "postgres://u:p@db.internal:5432/eve_e2e",
      "postgres://u:p@10.0.0.5:5432/eve_e2e",
      "postgres://u:p@127.0.0.1.evil.example:5432/eve_e2e",
      "postgres://u:p@localhost.evil.example/eve_e2e",
      "postgres://u:p@127.0.0.1:5432/eve",
      "postgres://u:p@127.0.0.1:5432/postgres",
      "postgres://u:p@127.0.0.1:5432/",
      "not a url",
    ]) {
      assert.throws(() => assertDisposableAdminUrl(url, {}), new RegExp(REMOTE_DB_OPT_IN), url)
    }
  })

  it(`allows any URL only when ${REMOTE_DB_OPT_IN}=1`, () => {
    assert.doesNotThrow(() => assertDisposableAdminUrl("postgres://u:p@db.internal/eve", { [REMOTE_DB_OPT_IN]: "1" }))
    for (const value of ["", "0", "true", "yes"]) {
      assert.throws(() => assertDisposableAdminUrl("postgres://u:p@db.internal/eve", { [REMOTE_DB_OPT_IN]: value }), value)
    }
  })

  it("never puts the password in the error", () => {
    assert.throws(
      () => assertDisposableAdminUrl("postgres://u:SECRET-PASSWORD@db.internal/eve", {}),
      (error: Error) => !error.message.includes("SECRET-PASSWORD"),
    )
  })
})
