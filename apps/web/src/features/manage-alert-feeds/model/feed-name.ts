import { stackPostsCopy as c, type AlertFeed } from "@/entities/stack-post"

/** The feed's label, or "Alert feed" when it has none (C-SP-FEED-FALLBACK-NAME). */
export function feedName(feed: Pick<AlertFeed, "label">): string {
  return feed.label ?? c.feedFallbackName
}
