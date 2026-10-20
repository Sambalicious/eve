/**
 * Deterministic page rules (architecture r1 journey 2 steps 3 and 10; AC 6.12
 * to 6.14). Code reads the page; no model judges a block or a confirmation.
 */

export type PageBlock = Readonly<{ reason: "login" | "email_verification" | "captcha" | "assessment"; detail: string }>

const LOGIN = /\b(sign in|log in|login|create an account|create account|register to (continue|apply)|password)\b/i
const VERIFY = /\b(verify (your )?email|verification code|enter the code (we|sent)|confirm your email)\b/i
// A visible challenge, not an invisible reCAPTCHA badge ("protected by reCAPTCHA").
const CAPTCHA = /\b(i'?m not a robot|complete the captcha|captcha challenge|solve the (puzzle|challenge)|select all (images|squares))\b/i
const ASSESSMENT = /\b(?:required )?(?:skills )?(assessment|coding (exercise|challenge|test)|skills test|take-home)\b[:\s"“]*([^"”\n.]{0,80})/i

/** A block the form shows before any click, or null. Login wins: the assistant never signs in or creates accounts. */
export function detectPageBlock(text: string): PageBlock | null {
  if (LOGIN.test(text)) return { reason: "login", detail: "The form needs you to sign in to an account. The assistant doesn't sign in or create accounts." }
  if (VERIFY.test(text)) return { reason: "email_verification", detail: "The form asks to verify an email address. The assistant doesn't complete verification." }
  if (CAPTCHA.test(text)) return { reason: "captcha", detail: "The form shows a CAPTCHA. The assistant doesn't solve CAPTCHAs." }
  const assessment = ASSESSMENT.exec(text)
  if (assessment) {
    const title = (assessment[3] ?? "").trim() || assessment[1] || "assessment"
    return { reason: "assessment", detail: `The form includes an assessment: "${title}". Only you can take it.` }
  }
  return null
}

export type Evidence = Readonly<{ kind: "confirmation_page" | "application_id"; text: string }>

const APPLICATION_ID = /\b(?:application (?:id|number|reference)|reference (?:number|id)|confirmation (?:number|id))\s*[:#]?\s*([A-Z0-9][A-Z0-9-]{3,40})\b/i
const CONFIRMATION = /\b(thank you for (applying|your application)|application (has been )?(received|submitted)|we('ve| have) received your application|your application was submitted)\b[^\n]{0,120}/i

/** AC 6.13: confirmation evidence parsed by code, an application ID first. Null means Uncertain. */
export function parseConfirmation(text: string): Evidence | null {
  const id = APPLICATION_ID.exec(text)
  if (id?.[1]) return { kind: "application_id", text: id[1] }
  const page = CONFIRMATION.exec(text)
  if (page) return { kind: "confirmation_page", text: page[0].trim() }
  return null
}

/** OQ-A2: a CAPTCHA seen after the click is noted on the Uncertain Submission. */
export function captchaVisible(text: string): boolean {
  return CAPTCHA.test(text)
}
