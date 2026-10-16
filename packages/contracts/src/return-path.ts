import { DEFAULT_RETURN_PATH, SIGN_IN_PAGE_PATH } from "./auth.js"

const MAX_RETURN_PATH_LENGTH = 2048
const PLACEHOLDER_ORIGIN = "https://return-path.invalid"
const DEL = 0x7f
const FIRST_PRINTABLE = 0x20

/**
 * Returns a same-origin dashboard path (path, query, and hash) to send the
 * Candidate to after sign-in, or `/dashboard` when `candidate` is missing,
 * absolute, protocol-relative, an API path, the sign-in page, or malformed.
 */
export function toSafeReturnPath(candidate: unknown): string {
  if (typeof candidate !== "string") return DEFAULT_RETURN_PATH
  if (!isSyntacticallySafe(candidate)) return DEFAULT_RETURN_PATH

  const resolved = new URL(candidate, PLACEHOLDER_ORIGIN)
  if (resolved.origin !== PLACEHOLDER_ORIGIN) return DEFAULT_RETURN_PATH
  if (!isDashboardPath(resolved.pathname)) return DEFAULT_RETURN_PATH

  return `${resolved.pathname}${resolved.search}${resolved.hash}`
}

function isSyntacticallySafe(candidate: string): boolean {
  return (
    candidate.length > 0 &&
    candidate.length <= MAX_RETURN_PATH_LENGTH &&
    candidate.startsWith("/") &&
    !candidate.startsWith("//") &&
    !hasUnsafeCharacter(candidate)
  )
}

/** C0 controls and DEL are stripped by URL parsers; browsers read "\\" as "/". */
function hasUnsafeCharacter(candidate: string): boolean {
  for (const character of candidate) {
    const code = character.charCodeAt(0)
    if (code < FIRST_PRINTABLE || code === DEL || character === "\\") return true
  }
  return false
}

function isDashboardPath(pathname: string): boolean {
  const isApi = pathname === "/v1" || pathname.startsWith("/v1/")
  const isSignIn =
    pathname === SIGN_IN_PAGE_PATH || pathname.startsWith(`${SIGN_IN_PAGE_PATH}/`)
  return !isApi && !isSignIn
}
