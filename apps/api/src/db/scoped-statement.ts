/**
 * Run a2c invariant 2: the text check TenantDatabase runs on every compiled
 * statement before a scope sends it. A scope is one transaction from open to
 * commit, so its statements may not end, restart, split or re-authorise that
 * transaction, and each call is one statement.
 *
 * The scanner follows Postgres's lexical rules for what can hide a `;` or a
 * keyword: single-quoted strings ('' escapes), E'' strings (backslash escapes),
 * quoted identifiers, dollar-quoted strings and nested block comments. Text it
 * cannot scan to the end is refused. The extended query protocol (invariant 1)
 * is the control for multiple statements; this check names the refusal first.
 */
export type RefusedStatement = "transaction_control" | "multiple_statements" | "unparsable"

/** Leading words that start a transaction-control statement on their own. */
const CONTROL_FIRST_WORDS: ReadonlySet<string> = new Set(["begin", "start", "commit", "end", "rollback", "abort", "savepoint", "release", "reset"])

type Scan = Readonly<{ statements: string[] }> | "unparsable"

const isIdentifierChar = (char: string | undefined) => char !== undefined && /[A-Za-z0-9_$]/.test(char)

/** Splits `text` at top-level semicolons; strings, identifiers and comments are blanked, so only code words remain. */
function scan(text: string): Scan {
  const statements: string[] = []
  let current = ""
  let i = 0
  while (i < text.length) {
    const char = text[i]!
    const next = text[i + 1]
    if (char === "-" && next === "-") {
      const end = text.indexOf("\n", i)
      i = end === -1 ? text.length : end + 1
      current += " "
    } else if (char === "/" && next === "*") {
      let depth = 1
      i += 2
      while (depth > 0) {
        if (i >= text.length) return "unparsable"
        if (text[i] === "/" && text[i + 1] === "*") {
          depth++
          i += 2
        } else if (text[i] === "*" && text[i + 1] === "/") {
          depth--
          i += 2
        } else i++
      }
      current += " "
    } else if (char === "'") {
      const escapes = (text[i - 1] === "E" || text[i - 1] === "e") && !isIdentifierChar(text[i - 2])
      i++
      for (;;) {
        if (i >= text.length) return "unparsable"
        if (escapes && text[i] === "\\") i += 2
        else if (text[i] === "'" && text[i + 1] === "'") i += 2
        else if (text[i] === "'") break
        else i++
      }
      i++
      current += " '' "
    } else if (char === '"') {
      i++
      for (;;) {
        if (i >= text.length) return "unparsable"
        if (text[i] === '"' && text[i + 1] === '"') i += 2
        else if (text[i] === '"') break
        else i++
      }
      i++
      current += ' "" '
    } else if (char === "$" && !isIdentifierChar(text[i - 1]) && /^\$(?:[A-Za-z_][A-Za-z0-9_]*)?\$/.test(text.slice(i))) {
      const tag = /^\$(?:[A-Za-z_][A-Za-z0-9_]*)?\$/.exec(text.slice(i))![0]
      const end = text.indexOf(tag, i + tag.length)
      if (end === -1) return "unparsable"
      i = end + tag.length
      current += " '' "
    } else if (char === ";") {
      statements.push(current)
      current = ""
      i++
    } else {
      current += char
      i++
    }
  }
  statements.push(current)
  return { statements: statements.filter((statement) => statement.trim() !== "") }
}

function isTransactionControl(code: string): boolean {
  const words = code.toLowerCase().match(/[a-z_][a-z0-9_$]*/g) ?? []
  if (!/^\s*[A-Za-z_]/.test(code)) return false
  const [first, second, third, fourth] = words
  if (first !== undefined && CONTROL_FIRST_WORDS.has(first)) return true
  if (first === "prepare" && second === "transaction") return true
  if (first !== "set") return false
  const rest = second === "local" || second === "session" ? [third, fourth] : [second, third]
  if (rest[0] === "transaction") return true
  if (second === "session" && (third === "authorization" || third === "characteristics")) return true
  if (second === "local" && third === "session" && fourth === "authorization") return true
  return rest[0] === "session" && rest[1] === "authorization"
}

/** Why a scope refuses `text`, or undefined when it may run. */
export function refusedStatementReason(text: string): RefusedStatement | undefined {
  const scanned = scan(text)
  if (scanned === "unparsable") return "unparsable"
  if (scanned.statements.length > 1) return "multiple_statements"
  const [statement] = scanned.statements
  if (statement !== undefined && isTransactionControl(statement)) return "transaction_control"
  return undefined
}
