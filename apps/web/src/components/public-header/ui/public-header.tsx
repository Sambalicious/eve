import { Link } from "react-router-dom"

import { ButtonLink } from "@/shared/ui/button-link"
import { Wordmark } from "@/shared/ui/logo"

export interface PublicHeaderLabels {
  homeLink: string
  nav: string
  accessLink: string
  signIn: string
  dashboard: string
}

interface PublicHeaderProps {
  labels: PublicHeaderLabels
  /** `dashboard` on `/about` with a session (landing.header.dashboard). */
  cta: "sign-in" | "dashboard"
  /** The "How access works" jump; the page marks sections revealed and moves focus. */
  onAccessLink?: (event: React.MouseEvent<HTMLAnchorElement>) => void
}

/**
 * Public header (design-spec r1 2.2, shared with the signed-out Privacy page):
 * wordmark, one text link, one outline button. Sticky and translucent, with
 * the app header's scroll edge. Never a filled button (AC 1.3).
 */
export function PublicHeader({ labels, cta, onAccessLink }: PublicHeaderProps) {
  return (
    <header className="public-header sticky top-0 z-10 border-b">
      <div className="mx-auto flex h-14 max-w-[1120px] items-center justify-between gap-2 px-4 lg:px-6">
        <Link to="/" aria-label={labels.homeLink} className="landing-link -m-1 rounded-sm p-1">
          <Wordmark className="text-foreground" />
        </Link>
        <nav aria-label={labels.nav} className="flex items-center gap-2 md:gap-4">
          <a
            href="#access"
            onClick={onAccessLink}
            className="landing-link landing-quiet-link rounded-sm text-sm font-medium max-[359px]:hidden"
          >
            {labels.accessLink}
          </a>
          {cta === "dashboard" ? (
            <ButtonLink to="/dashboard" variant="outline">
              {labels.dashboard}
            </ButtonLink>
          ) : (
            <ButtonLink to="/sign-in" variant="outline">
              {labels.signIn}
            </ButtonLink>
          )}
        </nav>
      </div>
    </header>
  )
}
