import { useId, useRef, useState, type DragEvent } from "react"
import { CircleAlert, Lock, Upload } from "lucide-react"
import { Link } from "react-router-dom"

import { careerProfileCopy } from "@/entities/career-profile"
import { cn } from "@/shared/lib/utils"
import { Button } from "@/shared/ui/button"
import { ButtonSpinner } from "@/shared/ui/button-spinner"
import { RESUME_ACCEPT } from "../model/resume-file"
import { useUploadResume } from "../model/use-upload-resume"

interface ResumeDropZoneProps {
  /** False until Anthropic is approved: the zone is unavailable and shows C-PROFILE-1. */
  isAiProviderApproved: boolean
  /** After a failed drafting attempt the button reads "Try again" (C-PROFILE-4's action). */
  isRetry?: boolean
}

/**
 * Drop or pick a PDF or DOCX resume. Disabled with C-PROFILE-1 until Anthropic
 * is approved, so nothing can be sent before then. Refusals stay inline.
 */
export function ResumeDropZone({ isAiProviderApproved, isRetry = false }: ResumeDropZoneProps) {
  const inputId = useId()
  const errorId = useId()
  const inputRef = useRef<HTMLInputElement>(null)
  const [isDragOver, setIsDragOver] = useState(false)
  const { upload, isUploading, refusal } = useUploadResume()
  const isAvailable = isAiProviderApproved && !isUploading

  const pick = (files: FileList | null) => {
    const file = files?.[0]
    if (file) upload(file)
    if (inputRef.current) inputRef.current.value = ""
  }

  const onDrop = (event: DragEvent<HTMLDivElement>) => {
    event.preventDefault()
    setIsDragOver(false)
    if (isAvailable) pick(event.dataTransfer.files)
  }

  if (!isAiProviderApproved) {
    return (
      <div className="flex flex-col items-start gap-3 rounded-xl border border-dashed p-6 text-sm">
        <p className="flex items-center gap-2 font-medium">
          <Lock aria-hidden="true" className="size-4 shrink-0 text-muted-foreground" />
          {careerProfileCopy.uploadDisabled}
        </p>
        <Button variant="outline" size="sm" render={<Link to="/privacy#ai-provider" />}>
          {/* OPEN[designer]: no copy for this link; reuses C-AI-1's action label */}
          Review and approve
        </Button>
      </div>
    )
  }

  return (
    <div className="flex flex-col gap-2">
      <div
        onDragOver={(event) => {
          event.preventDefault()
          setIsDragOver(true)
        }}
        onDragLeave={() => setIsDragOver(false)}
        onDrop={onDrop}
        className={cn(
          "flex flex-col items-center gap-3 rounded-xl border border-dashed p-6 text-center text-sm transition-colors duration-150",
          isDragOver && "border-primary bg-muted/50"
        )}
      >
        <Upload aria-hidden="true" className="size-6 text-muted-foreground" />
        <input
          ref={inputRef}
          id={inputId}
          type="file"
          accept={RESUME_ACCEPT}
          className="sr-only"
          disabled={!isAvailable}
          aria-describedby={refusal ? errorId : undefined}
          aria-invalid={refusal ? true : undefined}
          onChange={(event) => pick(event.target.files)}
        />
        {/* OPEN[designer]: "Choose resume" and "Uploading…" are not in the catalogue */}
        <Button
          variant="outline"
          aria-busy={isUploading}
          disabled={!isAvailable}
          onClick={() => inputRef.current?.click()}
        >
          {isUploading && <ButtonSpinner />}
          {isUploading ? "Uploading…" : isRetry ? careerProfileCopy.tryAgain : "Choose resume"}
        </Button>
        <label htmlFor={inputId} className="text-muted-foreground">
          {careerProfileCopy.wrongFile}
        </label>
      </div>
      {refusal && (
        <p id={errorId} role="alert" className="flex items-start gap-2 text-sm text-destructive-text">
          <CircleAlert aria-hidden="true" className="mt-0.5 size-4 shrink-0" />
          {refusal}
        </p>
      )}
    </div>
  )
}
