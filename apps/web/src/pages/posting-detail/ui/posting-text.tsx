import { useId, useState } from "react"

import { jobPostingCopy } from "@/entities/job-posting"
import { Button } from "@/shared/ui/button"
import { Card, CardContent, CardHeader, CardTitle } from "@/shared/ui/card"

/**
 * The stored posting text, rendered as text (it is untrusted, never HTML).
 * Collapsed to 12 lines with "Show full posting".
 */
export function PostingText({ text }: { text: string }) {
  const id = useId()
  const [expanded, setExpanded] = useState(false)
  const isLong = text.split("\n").length > 12 || text.length > 1200
  return (
    <Card role="region" aria-labelledby={`${id}-heading`}>
      <CardHeader>
        <CardTitle>
          <h2 id={`${id}-heading`} className="text-lg font-semibold">
            Posting
          </h2>
        </CardTitle>
      </CardHeader>
      <CardContent className="flex flex-col items-start gap-2">
        <p
          id={`${id}-text`}
          className={`max-w-[72ch] text-sm whitespace-pre-line [overflow-wrap:anywhere] ${isLong && !expanded ? "line-clamp-12" : ""}`}
        >
          {text}
        </p>
        {isLong && (
          <Button variant="link" className="px-0" aria-expanded={expanded} aria-controls={`${id}-text`} onClick={() => setExpanded(!expanded)}>
            {expanded ? jobPostingCopy.showLess : jobPostingCopy.showFullPosting}
          </Button>
        )}
      </CardContent>
    </Card>
  )
}
