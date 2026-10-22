import { CalendarDays, ChevronLeft, ChevronRight, ExternalLink, FileText, MessageSquare, Rss } from "lucide-react"
import { cn } from "cn"

import { stackPostsCopy as c, type StackPost } from "@/entities/stack-post"
import { Badge } from "@/shared/ui/badge"
import { buttonVariants } from "@/shared/ui/button"
import { ButtonLink } from "@/shared/ui/button-link"

const MAX_CHIPS = 4

/** "from React posts", or "from Alert feed …654321" for an unlabelled feed, or "Removed feed". */
function sourceText(source: StackPost["source"]): string {
  if (!source) return c.sourceRemoved
  return c.source(source.label ?? `${c.feedFallbackName} ${source.maskedUrl}`)
}

/**
 * Stack posts rows (design-spec B3): title link to the canonical LinkedIn URL in
 * a new tab, kind badge, 2-line snippet, then date, matched technologies and
 * source. Title and snippet render as text, never HTML. No link to any Eve
 * action (AC 9.1).
 */
export function StackPostList({ posts }: { posts: readonly StackPost[] }) {
  return (
    <ol className="flex flex-col divide-y border-y">
      {posts.map((post) => (
        <StackPostRow key={post.id} post={post} />
      ))}
    </ol>
  )
}

function StackPostRow({ post }: { post: StackPost }) {
  const title = post.title || c.untitled[post.kind]
  const chips = post.matchedTechnologies.slice(0, MAX_CHIPS)
  const more = post.matchedTechnologies.length - chips.length
  return (
    <li aria-label={title} className="flex flex-col gap-1 py-3">
      <div className="flex flex-wrap items-start gap-x-2 gap-y-1">
        <a
          href={post.canonicalUrl}
          target="_blank"
          rel="noopener noreferrer"
          aria-label={`${title} ${c.newTab}`}
          dir="auto"
          className={cn(
            "line-clamp-2 min-w-0 text-sm font-medium [overflow-wrap:anywhere] underline-offset-4 hover:underline",
            !post.title && "text-muted-foreground"
          )}
        >
          {title}
          <ExternalLink aria-hidden="true" className="ml-1 inline size-3.5 align-[-0.125em] text-muted-foreground" />
        </a>
        <Badge variant="outline">
          {post.kind === "post" ? <MessageSquare aria-hidden="true" /> : <FileText aria-hidden="true" />}
          {c.kind[post.kind]}
        </Badge>
      </div>
      {post.snippet && (
        <p dir="auto" className="line-clamp-2 max-w-[80ch] text-[0.8125rem] text-muted-foreground [overflow-wrap:anywhere]">
          {post.snippet}
        </p>
      )}
      <p className="flex flex-wrap items-center gap-x-1.5 gap-y-1 text-[0.78125rem] text-muted-foreground">
        <span className="inline-flex items-center gap-1 tabular-nums whitespace-nowrap">
          <CalendarDays aria-hidden="true" className="size-3.5" />
          {post.dateKind === "found" ? c.found(post.date) : c.posted(post.date)}
        </span>
        {chips.length > 0 ? (
          <span className="inline-flex min-w-0 items-center gap-1">
            <Separator />
            <span className="inline-flex min-w-0 flex-wrap items-center gap-1">
              <span className="sr-only">{c.techSr}</span>
              {chips.map((tech) => (
                <Badge key={tech} variant="secondary" className="max-w-full">
                  <span className="truncate">{tech}</span>
                </Badge>
              ))}
              {more > 0 && (
                <Badge variant="secondary">
                  <span aria-hidden="true">{c.techMore(more)}</span>
                  <span className="sr-only">{c.techMoreSr(more)}</span>
                </Badge>
              )}
            </span>
          </span>
        ) : (
          <span className="inline-flex items-center gap-1.5">
            <Separator />
            {c.noTech}
          </span>
        )}
        <span className="inline-flex items-center gap-1 [overflow-wrap:anywhere]">
          <Separator />
          <Rss aria-hidden="true" className="size-3.5 shrink-0" />
          {sourceText(post.source)}
        </span>
      </p>
    </li>
  )
}

/** The "·" between meta items. It sits inside the item after it, so a wrapped line never ends with it (design-review N-2). */
function Separator() {
  return <span aria-hidden="true" className="mr-0.5">·</span>
}

/**
 * Previous / status / Next (design-spec B3). Both controls always render; the
 * unavailable one is `aria-disabled` and not focusable as a link. Pages are
 * real `?page=n` links, so Back and middle-click work.
 */
export function StackPostPagination({ page, totalPages }: { page: number; totalPages: number }) {
  const hasPrev = page > 1
  const hasNext = page < totalPages
  return (
    <nav aria-label={c.pageNavSr} className="flex flex-col gap-2 pt-3 sm:flex-row sm:items-center sm:justify-between">
      <p className="text-[0.8125rem] text-muted-foreground tabular-nums">{c.pageStatus(page, totalPages)}</p>
      <div className="flex justify-between gap-2 sm:justify-end">
        <PageLink to={hasPrev ? `?page=${page - 1}` : null}>
          <ChevronLeft aria-hidden="true" />
          {c.pagePrev}
        </PageLink>
        <PageLink to={hasNext ? `?page=${page + 1}` : null}>
          {c.pageNext}
          <ChevronRight aria-hidden="true" />
        </PageLink>
      </div>
    </nav>
  )
}

function PageLink({ to, children }: { to: string | null; children: React.ReactNode }) {
  if (to === null) {
    return (
      <a role="link" aria-disabled="true" className={cn(buttonVariants({ variant: "outline", size: "sm" }), "pointer-events-none opacity-50")}>
        {children}
      </a>
    )
  }
  // ButtonLink merges the variant through cn(), so the outline border wins over the base border-transparent (DR-E5-01).
  return (
    <ButtonLink to={to} variant="outline" size="sm">
      {children}
    </ButtonLink>
  )
}
