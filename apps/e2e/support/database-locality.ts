/**
 * SEC-P2-01: the E2E fixtures connect as a superuser and run destructive deletes
 * (support/db.ts resetPostings). In E2E_BASE_URL mode the admin URL comes from
 * the environment, so refuse anything that is not a loopback database whose name
 * contains "e2e", unless the caller opts in explicitly.
 */
export const REMOTE_DB_OPT_IN = "E2E_ALLOW_REMOTE_DB"

const LOOPBACK_HOSTS = new Set(["127.0.0.1", "localhost", "[::1]", "::1"])

export function assertDisposableAdminUrl(adminUrl: string, env: Readonly<Record<string, string | undefined>> = process.env): void {
  if (env[REMOTE_DB_OPT_IN] === "1") return
  let host: string
  let database: string
  try {
    const url = new URL(adminUrl)
    host = url.hostname.toLowerCase()
    database = decodeURIComponent(url.pathname.replace(/^\//, ""))
  } catch {
    throw new Error(`E2E admin database URL cannot be parsed. Set ${REMOTE_DB_OPT_IN}=1 to skip the locality check.`)
  }
  if (!LOOPBACK_HOSTS.has(host) || !database.toLowerCase().includes("e2e")) {
    throw new Error(
      `E2E admin database must be on 127.0.0.1, localhost or ::1 and its name must contain "e2e" (got host "${host}", database "${database}"). ` +
        `The fixtures delete data as a superuser. Set ${REMOTE_DB_OPT_IN}=1 only for a disposable database.`,
    )
  }
}
