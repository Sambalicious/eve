import { useEffect, useId, useRef, useState } from "react"
import { Check, ChevronDown, CircleAlert, Copy, ExternalLink, ListChecks } from "lucide-react"
import { GOOGLE_ALERTS_URL, type StackSearchGroup } from "@eve/contracts"

import { stackPostsCopy as c } from "@/entities/stack-post"
import { Button } from "@/shared/ui/button"
import { ButtonLink } from "@/shared/ui/button-link"
import { Collapsible, CollapsibleContent, CollapsibleTrigger } from "@/shared/ui/collapsible"
import { QuietEmpty, Section, SectionNote } from "@/shared/ui/section"

const JOB_CRITERIA_LINK = "/settings#job-criteria"
const COPIED_MS = 2000

type QueryKind = "posts" | "articles"

/**
 * Search links (`#search-links`, design-spec B1): one row per group of up to 8
 * terms with three new-tab links and a collapsed Google Alerts queries panel.
 * Groups come from `buildStackSearchGroups`; this component makes no request.
 * `content` replaces the body for the loading and error states.
 */
export function SearchLinksSection({ groups, content }: { groups: readonly StackSearchGroup[] | undefined; content?: React.ReactNode }) {
  const [announcement, setAnnouncement] = useState("")
  const clearTimer = useRef<ReturnType<typeof setTimeout>>(undefined)
  useEffect(() => () => clearTimeout(clearTimer.current), [])

  const announce = (text: string) => {
    clearTimeout(clearTimer.current)
    setAnnouncement(text)
    clearTimer.current = setTimeout(() => setAnnouncement(""), COPIED_MS)
  }

  const hasGroups = groups !== undefined && groups.length > 0
  return (
    <Section
      id="search-links"
      title={c.linksTitle}
      description={hasGroups ? c.linksDesc : undefined}
      actions={
        hasGroups && (
          <ButtonLink variant="ghost" size="sm" to={JOB_CRITERIA_LINK}>
            {c.linksEdit}
          </ButtonLink>
        )
      }
    >
      <p role="status" aria-live="polite" className="sr-only">
        {announcement}
      </p>
      {groups === undefined ? (
        content
      ) : groups.length === 0 ? (
        <QuietEmpty
          icon={<ListChecks />}
          titleAs="h3"
          title={c.linksEmptyTitle}
          description={c.linksEmptyBody}
          action={
            <ButtonLink variant="outline" size="sm" to={JOB_CRITERIA_LINK}>
              {c.linksEmptyAction}
            </ButtonLink>
          }
        />
      ) : (
        <ul className="flex flex-col divide-y border-y">
          {groups.map((group, index) => (
            <GroupRow
              key={group.label}
              group={group}
              position={groups.length > 1 ? c.groupN(index + 1, groups.length) : null}
              onCopied={(kind) => announce(c.liveCopied[kind])}
            />
          ))}
        </ul>
      )}
    </Section>
  )
}

function SearchLink({ href, label, group }: { href: string; label: string; group: string }) {
  return (
    <a
      href={href}
      target="_blank"
      rel="noopener noreferrer"
      aria-label={c.linkSr(label, group)}
      className="inline-flex h-7 shrink-0 items-center gap-1 rounded-[min(var(--radius-md),12px)] border border-border bg-background px-2.5 text-[0.8rem] font-medium whitespace-nowrap transition-colors outline-none hover:bg-muted focus-visible:border-ring focus-visible:ring-3 focus-visible:ring-ring/40 pointer-coarse:h-10"
    >
      {label}
      <ExternalLink aria-hidden="true" className="size-3.5" />
    </a>
  )
}

function GroupRow({ group, position, onCopied }: { group: StackSearchGroup; position: string | null; onCopied: (kind: QueryKind) => void }) {
  const id = useId()
  const [open, setOpen] = useState(false)
  return (
    <li className="flex flex-col gap-2 py-3">
      {position && <span className="text-[0.78125rem] font-medium text-muted-foreground uppercase">{position}</span>}
      <Collapsible open={open} onOpenChange={setOpen}>
        <div className="flex flex-col gap-2 md:grid md:grid-cols-[minmax(0,20rem)_minmax(0,1fr)] md:gap-x-6">
          <span className="text-sm font-medium [overflow-wrap:anywhere]">{group.label}</span>
          <div className="flex flex-col items-start gap-2">
            <div className="flex flex-wrap gap-2">
              <SearchLink href={group.linkedin} label={c.linkLinkedIn} group={group.label} />
              <SearchLink href={group.googlePosts} label={c.linkGooglePosts} group={group.label} />
              <SearchLink href={group.googleArticles} label={c.linkGoogleArticles} group={group.label} />
            </div>
            <CollapsibleTrigger
              render={<Button variant="ghost" size="sm" className="-ml-2.5" />}
              aria-controls={`${id}-panel`}
              aria-label={c.alertsToggleSr(group.label)}
            >
              <ChevronDown
                aria-hidden="true"
                className={`transition-transform duration-180 ease-[cubic-bezier(0.25,1,0.5,1)] motion-reduce:transition-none ${open ? "rotate-0" : "-rotate-90"}`}
              />
              {c.alertsToggle}
            </CollapsibleTrigger>
          </div>
        </div>
        <CollapsibleContent id={`${id}-panel`} className="flex flex-col gap-3 pt-2">
          <p className="text-[0.8125rem] text-muted-foreground">
            {c.alertsHowTo}{" "}
            <a
              href={GOOGLE_ALERTS_URL}
              target="_blank"
              rel="noopener noreferrer"
              className="inline-flex items-center gap-1 font-medium text-foreground underline underline-offset-4"
            >
              {c.alertsOpen}
              <ExternalLink aria-hidden="true" className="size-3.5" />
              <span className="sr-only">{c.newTab}</span>
            </a>
          </p>
          <div className="grid gap-3 lg:grid-cols-2">
            <QueryBlock kind="posts" query={group.alertsPostsQuery} group={group.label} onCopied={onCopied} />
            <QueryBlock kind="articles" query={group.alertsArticlesQuery} group={group.label} onCopied={onCopied} />
          </div>
        </CollapsibleContent>
      </Collapsible>
    </li>
  )
}

function selectText(node: HTMLElement | null) {
  const selection = window.getSelection()
  if (!node || !selection) return
  const range = document.createRange()
  range.selectNodeContents(node)
  selection.removeAllRanges()
  selection.addRange(range)
}

/** One read-only query with its Copy button (design-spec F2). A refused copy selects the text and says so, never "copied". */
function QueryBlock({ kind, query, group, onCopied }: { kind: QueryKind; query: string; group: string; onCopied: (kind: QueryKind) => void }) {
  const textRef = useRef<HTMLElement>(null)
  const [state, setState] = useState<"idle" | "copied" | "failed">("idle")
  const resetTimer = useRef<ReturnType<typeof setTimeout>>(undefined)
  useEffect(() => () => clearTimeout(resetTimer.current), [])

  const copy = async () => {
    clearTimeout(resetTimer.current)
    try {
      if (!navigator.clipboard) throw new Error("Clipboard unavailable")
      await navigator.clipboard.writeText(query)
      setState("copied")
      onCopied(kind)
      resetTimer.current = setTimeout(() => setState("idle"), COPIED_MS)
    } catch {
      setState("failed")
      selectText(textRef.current)
    }
  }

  return (
    <div className="flex min-w-0 flex-col gap-1.5">
      <div className="flex items-center justify-between gap-2">
        <span className="text-[0.78125rem] font-medium text-muted-foreground uppercase">{c.queryLabel[kind]}</span>
        <Button variant="outline" size="sm" aria-label={c.copySr[kind](group)} onClick={() => void copy()}>
          {state === "copied" ? <Check aria-hidden="true" /> : <Copy aria-hidden="true" />}
          <span aria-hidden="true">{state === "copied" ? c.copied : c.copy}</span>
        </Button>
      </div>
      <SectionNote className="px-3 py-2.5">
        <code ref={textRef} aria-label={c.queryBlockSr[kind](group)} className="font-mono text-[0.78125rem] select-all [overflow-wrap:anywhere]">
          {query}
        </code>
      </SectionNote>
      {state === "failed" && (
        <p role="alert" className="flex items-start gap-1.5 text-sm text-destructive-text">
          <CircleAlert aria-hidden="true" className="mt-0.5 size-4 shrink-0" />
          {c.copyFailed}
        </p>
      )}
    </div>
  )
}
