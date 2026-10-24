import { describe, expect, it } from "vitest"

import { extendedProtocolForScopes, scopedCheckout } from "./scoped-checkout.js"

/**
 * Run a2c invariant 1, no database: a fake pg pool records what each query
 * call hands the client, so the test sees whether a scope's checkout forces
 * the extended query protocol.
 */
type Sent = { text: unknown; values: unknown; queryMode: unknown }

function fakePool() {
  const sent: Sent[] = []
  const makeClient = () => ({
    query(config: unknown, values?: unknown): Promise<unknown> {
      const record = typeof config === "string" ? { text: config, values, queryMode: undefined } : { ...(config as Record<string, unknown>) }
      sent.push({ text: record.text, values: record.values, queryMode: record.queryMode })
      return Promise.resolve({ rows: [] })
    },
    release(): void {},
  })
  const idle = [makeClient(), makeClient()]
  const pool = {
    connect: async () => {
      const client = idle.shift() ?? makeClient()
      // pg-pool installs a fresh release function on every checkout.
      client.release = () => void idle.unshift(client)
      return client
    },
  }
  extendedProtocolForScopes(pool as never)
  return { pool: pool as unknown as { connect(): Promise<{ query(text: string, values?: unknown[]): Promise<unknown>; release(): void }> }, sent }
}

describe("scoped checkout: a scope's pooled connection runs every statement through the extended protocol", () => {
  it("a query on the connection a scope checked out is sent in extended mode, with its parameters", async () => {
    const { pool, sent } = fakePool()
    await scopedCheckout(async () => {
      const client = await pool.connect()
      await client.query("select 1")
      await client.query("select $1::int", [2])
      client.release()
    })
    expect(sent).toEqual([
      { text: "select 1", values: undefined, queryMode: "extended" },
      { text: "select $1::int", values: [2], queryMode: "extended" },
    ])
  })

  it("a checkout outside any scope is sent as given", async () => {
    const { pool, sent } = fakePool()
    const client = await pool.connect()
    await client.query("select 1")
    client.release()
    expect(sent).toEqual([{ text: "select 1", values: undefined, queryMode: undefined }])
  })

  it("only the scope's first checkout is claimed; the same client after release is unmarked", async () => {
    const { pool, sent } = fakePool()
    await scopedCheckout(async () => {
      const first = await pool.connect()
      const second = await pool.connect()
      await second.query("select 2")
      second.release()
      first.release()
    })
    const again = await pool.connect()
    await again.query("select 3")
    again.release()
    expect(sent.map((s) => s.queryMode)).toEqual([undefined, undefined])
  })
})
