import { Link } from "react-router-dom"

import { careerProfileCopy, VersionStatusBadge, type ProfileVersionSummary } from "@/entities/career-profile"
import { formatWatDate } from "@/shared/lib/format-wat"

/**
 * "Version history" (F1 step 3b): every version, newest first, with status,
 * created and approved dates. Selecting a version opens it read-only. "Used by
 * {k} Applications" is omitted: the contract has no per-version count yet.
 */
export function VersionHistory({ history }: { history: readonly ProfileVersionSummary[] }) {
  if (history.length === 0) return null
  return (
    <section aria-labelledby="version-history-heading" className="flex flex-col gap-3">
      <h2 id="version-history-heading" className="text-lg font-semibold">
        {careerProfileCopy.versionHistory}
      </h2>
      <ol className="flex flex-col divide-y rounded-xl border">
        {history.map((entry) => (
          <li key={entry.version} className="flex flex-wrap items-center gap-x-3 gap-y-1 px-4 py-3">
            <Link
              to={`/profile?version=${entry.version}`}
              className="text-sm font-medium underline-offset-4 hover:underline"
            >
              {careerProfileCopy.versionLabel(entry.version)}
            </Link>
            <VersionStatusBadge status={entry.status} />
            <span className="text-xs text-muted-foreground tabular-nums">
              {/* OPEN[designer]: "Created" and "Approved" labels are taken from the spec's prose, not the catalogue */}
              Created {formatWatDate(entry.createdAt)}
              {entry.approvedAt && ` · Approved ${formatWatDate(entry.approvedAt)}`}
            </span>
          </li>
        ))}
      </ol>
    </section>
  )
}
