import { DEFAULT_RETURN_PATH } from "@job-assistant/contracts"
import { useQuery } from "@tanstack/react-query"
import { Navigate, useSearchParams } from "react-router-dom"

import { sessionQueryOptions } from "@/entities/session"
import { Logo } from "@/shared/ui/logo"
import { signInCopy } from "../model/copy"
import { parseSignInQuery } from "../model/sign-in-query"
import { GoogleSignIn } from "./google-sign-in"

/**
 * A signed-in Candidate goes to Home. Otherwise, including when the session
 * check fails for another reason, the page offers Google sign-in.
 */
export function SignInPage() {
  const [searchParams] = useSearchParams()
  const session = useQuery(sessionQueryOptions())

  if (session.isSuccess) return <Navigate to={DEFAULT_RETURN_PATH} replace />

  return (
    <div className="bg-muted flex min-h-svh flex-col items-center justify-center gap-6 p-6 md:p-10">
      {!session.isPending && (
        <main className="flex w-full max-w-sm flex-col gap-6">
          <div className="flex items-center gap-2 self-center font-medium">
            <div className="bg-primary text-primary-foreground flex size-9 items-center justify-center rounded-md">
              <Logo size={24} />
            </div>
            Job Assistant
          </div>
          <GoogleSignIn {...parseSignInQuery(searchParams)} />
          <p className="text-muted-foreground text-center text-xs">
            {signInCopy.note}
          </p>
        </main>
      )}
    </div>
  )
}
