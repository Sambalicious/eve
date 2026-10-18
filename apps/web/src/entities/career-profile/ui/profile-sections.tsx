import { CircleAlert } from "lucide-react"

import type { ProfileSection } from "../model/career-profile"

interface ProfileSectionsProps {
  sections: readonly ProfileSection[]
  /** Facts to mark with `invalidFactMessage`, such as empty facts refused on approval. */
  invalidFactIds?: readonly string[]
  invalidFactMessage?: string
}

/**
 * Read-only facts grouped by role: title, employer and dates, then each fact
 * with its fact ID in mono and the resume text it came from. A fact without
 * a source quote was written or edited by the Candidate.
 */
export function ProfileSections({ sections, invalidFactIds = [], invalidFactMessage }: ProfileSectionsProps) {
  return (
    <div className="flex flex-col gap-6">
      {sections.map((section) => (
        <section key={section.id} aria-labelledby={`section-${section.id}`} className="flex min-w-0 flex-col gap-3">
          <SectionHeading section={section} />
          <ul className="flex flex-col gap-3">
            {section.facts.map((fact) => (
              <li key={fact.id} className="flex min-w-0 flex-col gap-1">
                <p className="text-sm [overflow-wrap:anywhere]">{fact.text}</p>
                {invalidFactMessage && invalidFactIds.includes(fact.id) && (
                  <p role="alert" className="flex items-start gap-2 text-sm text-destructive-text">
                    <CircleAlert aria-hidden="true" className="mt-0.5 size-4 shrink-0" />
                    {invalidFactMessage}
                  </p>
                )}
                <p className="font-mono text-[13px] text-muted-foreground [overflow-wrap:anywhere]">
                  {fact.id}
                </p>
                {fact.sourceQuote !== null && (
                  <blockquote className="max-w-[72ch] border-l-2 border-border pl-3 text-sm text-muted-foreground italic [overflow-wrap:anywhere]">
                    {/* OPEN[designer]: no visible label for resume quotes in design-spec.r2 */}
                    <span className="sr-only">From your resume: </span>
                    {fact.sourceQuote}
                  </blockquote>
                )}
              </li>
            ))}
          </ul>
        </section>
      ))}
    </div>
  )
}

function SectionHeading({ section }: { section: ProfileSection }) {
  const meta = [section.organization, section.period].filter((part) => part !== null && part !== "")
  return (
    <div className="flex min-w-0 flex-col gap-0.5">
      <h3 id={`section-${section.id}`} className="text-base font-semibold [overflow-wrap:anywhere]">
        {section.title}
      </h3>
      {meta.length > 0 && (
        <p className="text-sm text-muted-foreground tabular-nums [overflow-wrap:anywhere]">{meta.join(" · ")}</p>
      )}
    </div>
  )
}
