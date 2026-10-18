import { useState } from "react"
import { useQuery } from "@tanstack/react-query"
import { ArrowLeft, Info } from "lucide-react"
import { Link, useSearchParams } from "react-router-dom"

import { AppShell } from "@/components/app-shell"
import { aiProviderQueryOptions } from "@/entities/ai-provider"
import {
  careerProfileCopy,
  careerProfileQueryOptions,
  profileVersionQueryOptions,
  ProfileSections,
  VersionStatusBadge,
  type CareerProfile,
  type ProfileVersion,
} from "@/entities/career-profile"
import { ApproveDraftButton, useApproveCareerProfile } from "@/features/approve-career-profile"
import { CareerProfileEditor, DiscardDraftButton } from "@/features/edit-career-profile"
import { DraftingStatus, ResumeDropZone } from "@/features/upload-resume"
import { hasErrorCode } from "@/shared/api"
import { formatWatDate } from "@/shared/lib/format-wat"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { Alert, AlertDescription } from "@/shared/ui/alert"
import { Button } from "@/shared/ui/button"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { Skeleton } from "@/shared/ui/skeleton"
import { canUploadResume, toProfileView } from "../model/profile-view"
import { VersionHistory } from "./version-history"

/** Career Profile (`/profile`): upload, review, approve, edit, version history. */
export function ProfilePage() {
  useDocumentTitle(careerProfileCopy.pageTitle)
  const [searchParams] = useSearchParams()
  const viewedVersion = Number(searchParams.get("version")) || null
  const profile = useQuery(careerProfileQueryOptions())
  const aiProvider = useQuery(aiProviderQueryOptions())

  return (
    <AppShell title={careerProfileCopy.pageTitle}>
      <div className="mx-auto flex w-full max-w-[960px] flex-col gap-6 px-4 lg:px-6">
        {profile.isError || aiProvider.isError ? (
          <LoadErrorAlert
            onRetry={() => {
              if (profile.isError) void profile.refetch()
              if (aiProvider.isError) void aiProvider.refetch()
            }}
          />
        ) : profile.data && aiProvider.data ? (
          viewedVersion ? (
            <ReadOnlyVersion version={viewedVersion} />
          ) : (
            <CareerProfileContent profile={profile.data} isAiProviderApproved={aiProvider.data.approval !== null} />
          )
        ) : (
          <ProfileSkeleton />
        )}
      </div>
    </AppShell>
  )
}

function CareerProfileContent({ profile, isAiProviderApproved }: { profile: CareerProfile; isAiProviderApproved: boolean }) {
  const [isEditing, setIsEditing] = useState(false)
  const view = toProfileView(profile)

  return (
    <>
      {profile.drafting && <DraftingStatus drafting={profile.drafting} />}
      {canUploadResume(profile) && (
        <ResumeDropZone isAiProviderApproved={isAiProviderApproved} isRetry={profile.drafting?.status === "failed"} />
      )}
      {view.kind === "first-draft" && <FirstDraft draft={view.draft} />}
      {view.kind === "approved" &&
        (isEditing ? (
          <EditMode version={view.inUse} onClose={() => setIsEditing(false)} />
        ) : (
          <ApprovedVersion inUse={view.inUse} onEdit={() => setIsEditing(true)} />
        ))}
      {view.kind === "later-draft" &&
        (isEditing ? (
          <EditMode version={view.draft} onClose={() => setIsEditing(false)} />
        ) : (
          <LaterDraft draft={view.draft} inUse={view.inUse} onEdit={() => setIsEditing(true)} />
        ))}
      {!isEditing && <VersionHistory history={profile.history} />}
    </>
  )
}

function VersionHeader({ version }: { version: ProfileVersion }) {
  return (
    <div className="flex flex-wrap items-center gap-2">
      <VersionStatusBadge status={version.status} />
      <span className="text-sm font-medium tabular-nums">{careerProfileCopy.versionLabel(version.version)}</span>
    </div>
  )
}

function Notice({ children }: { children: string }) {
  return (
    <Alert role="note">
      <Info aria-hidden="true" />
      <AlertDescription className="text-foreground">{children}</AlertDescription>
    </Alert>
  )
}

/** Version 1, drafted from the resume: "Draft" badge, C-PROFILE-3, "Approve Career Profile". */
function FirstDraft({ draft }: { draft: ProfileVersion }) {
  const approval = useApproveCareerProfile(draft)
  return (
    <section aria-label={careerProfileCopy.versionLabel(draft.version)} className="flex flex-col gap-4">
      <VersionHeader version={draft} />
      <Notice>{careerProfileCopy.draftNotice}</Notice>
      <ProfileSections
        sections={draft.sections}
        invalidFactIds={approval.refusedFactIds}
        invalidFactMessage={careerProfileCopy.emptyFact}
      />
      <div className="flex flex-wrap gap-2">
        <ApproveDraftButton
          draft={draft}
          onRequestApproval={approval.requestApproval}
          isConfirming={approval.isConfirming}
          onConfirmingChange={approval.setIsConfirming}
          onConfirm={approval.confirm}
          isApproving={approval.isApproving}
        />
      </div>
    </section>
  )
}

function ApprovedVersion({ inUse, onEdit }: { inUse: ProfileVersion; onEdit: () => void }) {
  return (
    <section aria-label={careerProfileCopy.versionLabel(inUse.version)} className="flex flex-col gap-4">
      <VersionHeader version={inUse} />
      {inUse.approvedAt && <p className="text-sm">{careerProfileCopy.approved(formatWatDate(inUse.approvedAt))}</p>}
      <div>
        <Button variant="outline" onClick={onEdit}>
          {careerProfileCopy.editProfile}
        </Button>
      </div>
      <ProfileSections sections={inUse.sections} />
    </section>
  )
}

/** Version n > 1: C-PROFILE-6, C-PROFILE-7, "Approve version {n}", "Discard draft". */
function LaterDraft({ draft, inUse, onEdit }: { draft: ProfileVersion; inUse: ProfileVersion; onEdit: () => void }) {
  const approval = useApproveCareerProfile(draft)
  return (
    <section aria-label={careerProfileCopy.versionLabel(draft.version)} className="flex flex-col gap-4">
      <VersionHeader version={draft} />
      {inUse.approvedAt && (
        <p className="text-sm text-muted-foreground">
          {careerProfileCopy.inUseLine(inUse.version, formatWatDate(inUse.approvedAt))}
        </p>
      )}
      <Notice>{careerProfileCopy.draftVersionNotice(draft.version)}</Notice>
      <div className="flex flex-wrap gap-2">
        <ApproveDraftButton
          draft={draft}
          onRequestApproval={approval.requestApproval}
          isConfirming={approval.isConfirming}
          onConfirmingChange={approval.setIsConfirming}
          onConfirm={approval.confirm}
          isApproving={approval.isApproving}
        />
        <Button variant="outline" onClick={onEdit}>
          {careerProfileCopy.continueEditing}
        </Button>
        <DiscardDraftButton version={draft.version} />
      </div>
      <ProfileSections
        sections={draft.sections}
        invalidFactIds={approval.refusedFactIds}
        invalidFactMessage={careerProfileCopy.emptyFact}
      />
    </section>
  )
}

function EditMode({ version, onClose }: { version: ProfileVersion; onClose: () => void }) {
  return (
    <section aria-label={careerProfileCopy.editProfile} className="flex flex-col gap-4">
      <VersionHeader version={version} />
      <CareerProfileEditor sections={version.sections} onClose={onClose} />
    </section>
  )
}

/** One version, read-only, from "Version history" or a "Career Profile version {n}" link. */
function ReadOnlyVersion({ version }: { version: number }) {
  const query = useQuery(profileVersionQueryOptions(version))
  return (
    <section aria-label={careerProfileCopy.versionLabel(version)} className="flex flex-col gap-4">
      <div>
        {/* OPEN[designer]: no copy for leaving the read-only version view */}
        <Button variant="ghost" size="sm" render={<Link to="/profile" />}>
          <ArrowLeft aria-hidden="true" />
          {careerProfileCopy.pageTitle}
        </Button>
      </div>
      {hasErrorCode(query.error, "not_found") ? (
        // C-ERR-3's text names only Applications and Job Postings, so only its title is used (OPEN[designer]).
        <p className="text-sm font-medium">Not found</p>
      ) : query.isError ? (
        <LoadErrorAlert onRetry={() => void query.refetch()} />
      ) : query.data ? (
        <>
          <VersionHeader version={query.data} />
          <ProfileSections sections={query.data.sections} />
        </>
      ) : (
        <ProfileSkeleton />
      )}
    </section>
  )
}

function ProfileSkeleton() {
  return (
    <div className="flex flex-col gap-4" aria-hidden="true">
      <Skeleton className="h-5 w-40" />
      <Skeleton className="h-24 w-full" />
      <Skeleton className="h-4 w-3/4" />
      <Skeleton className="h-4 w-2/3" />
    </div>
  )
}
