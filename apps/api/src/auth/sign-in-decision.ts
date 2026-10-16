/** The ID token claims the decision needs, after the OIDC library has verified the token. */
export type VerifiedIdentity = Readonly<{
  sub: string
  email: string | undefined
  emailVerified: boolean
}>

export type SignInDecision =
  | { kind: "accepted"; googleSub: string }
  | { kind: "refused"; displayEmail: string | undefined }

/**
 * Only the Google account bound to the Candidate may sign in (ADR 0007). The
 * email is shown back on refusal only when Google says it is verified.
 */
export function decideSignIn(identity: VerifiedIdentity, boundSub: string): SignInDecision {
  const displayEmail = identity.emailVerified ? identity.email : undefined
  if (identity.sub !== boundSub || !identity.emailVerified) {
    return { kind: "refused", displayEmail }
  }
  return { kind: "accepted", googleSub: identity.sub }
}
