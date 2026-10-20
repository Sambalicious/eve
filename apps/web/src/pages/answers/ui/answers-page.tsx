import { useState, type ReactNode } from "react"
import { useQuery } from "@tanstack/react-query"
import { MessageSquareText } from "lucide-react"

import { AppShell } from "@/components/app-shell"
import {
  approvedAnswerCopy,
  approvedAnswersQueryOptions,
  salaryQueryOptions,
  type ApprovedAnswer,
} from "@/entities/approved-answer"
import { SalaryCards } from "@/features/edit-salary-policy"
import { ApprovedAnswerSheet, DeleteAnswerDialog, type AnswerSheetMode } from "@/features/manage-approved-answer"
import { useDocumentTitle } from "@/shared/lib/use-document-title"
import { useScrollToHash } from "@/shared/lib/use-scroll-to-hash"
import { Button } from "@/shared/ui/button"
import { Empty, EmptyContent, EmptyDescription, EmptyHeader, EmptyMedia, EmptyTitle } from "@/shared/ui/empty"
import { LoadErrorAlert } from "@/shared/ui/load-error-alert"
import { Skeleton } from "@/shared/ui/skeleton"
import { answeredTopics, canAddTo, groupAnswers } from "../model/answer-groups"
import { AnswerSection } from "./answer-list"

/** Approved Answers (`/answers`): Standard, Salary, Sensitive and Custom questions. */
export function AnswersPage() {
  useDocumentTitle(approvedAnswerCopy.pageTitle)
  const answers = useQuery(approvedAnswersQueryOptions())
  const salary = useQuery(salaryQueryOptions())
  const [sheet, setSheet] = useState<AnswerSheetMode | null>(null)
  const [deleting, setDeleting] = useState<ApprovedAnswer | null>(null)
  useScrollToHash(answers.isSuccess && salary.isSuccess)

  return (
    <AppShell title={approvedAnswerCopy.pageTitle}>
      <div className="mx-auto flex w-full max-w-[960px] flex-col gap-8 px-4 lg:px-6">
        {answers.isError || salary.isError ? (
          <LoadErrorAlert
            onRetry={() => {
              if (answers.isError) void answers.refetch()
              if (salary.isError) void salary.refetch()
            }}
          />
        ) : answers.data && salary.data ? (
          <AnswerGroupsView
            answers={answers.data}
            onAdd={(group) => setSheet({ kind: "create", group })}
            onEdit={(answer) => setSheet({ kind: "edit", answer })}
            onDelete={setDeleting}
            salaryCards={<SalaryCards salary={salary.data} />}
          />
        ) : (
          <AnswersSkeleton />
        )}
      </div>
      <ApprovedAnswerSheet
        mode={sheet}
        onClose={() => setSheet(null)}
        answeredStandardTopics={answeredTopics(groupAnswers(answers.data ?? [])).standard}
        answeredSensitiveTopics={answeredTopics(groupAnswers(answers.data ?? [])).sensitive}
        answers={answers.data ?? []}
        onEditExisting={(answer) => setSheet({ kind: "edit", answer })}
      />
      <DeleteAnswerDialog answer={deleting} onClose={() => setDeleting(null)} />
    </AppShell>
  )
}

function AnswerGroupsView({
  answers,
  onAdd,
  onEdit,
  onDelete,
  salaryCards,
}: {
  answers: readonly ApprovedAnswer[]
  onAdd: (group: "standard" | "sensitive" | "custom") => void
  onEdit: (answer: ApprovedAnswer) => void
  onDelete: (answer: ApprovedAnswer) => void
  salaryCards: ReactNode
}) {
  const groups = groupAnswers(answers)
  return (
    <>
      {answers.length === 0 && (
        <Empty className="border">
          <EmptyHeader>
            <EmptyMedia variant="icon" className="size-10 rounded-full">
              <MessageSquareText aria-hidden="true" className="size-6" />
            </EmptyMedia>
            <EmptyTitle>
              <h2 className="text-base font-semibold">{approvedAnswerCopy.emptyTitle}</h2>
            </EmptyTitle>
            <EmptyDescription>{approvedAnswerCopy.emptyText}</EmptyDescription>
          </EmptyHeader>
          <EmptyContent>
            <Button onClick={() => onAdd("standard")}>{approvedAnswerCopy.addAnswer}</Button>
          </EmptyContent>
        </Empty>
      )}
      <AnswerSection
        title="Standard"
        answers={groups.standard}
        canAdd={canAddTo("standard", groups)}
        onAdd={() => onAdd("standard")}
        onEdit={onEdit}
        onDelete={onDelete}
      />
      <section id="salary" aria-labelledby="salary-heading" className="flex scroll-mt-4 flex-col gap-3">
        <h2 id="salary-heading" className="text-lg font-semibold">
          Salary
        </h2>
        {salaryCards}
      </section>
      <AnswerSection
        anchor="sensitive"
        title="Sensitive"
        help={approvedAnswerCopy.sensitiveHelp}
        answers={groups.sensitive}
        canAdd={canAddTo("sensitive", groups)}
        onAdd={() => onAdd("sensitive")}
        onEdit={onEdit}
        onDelete={onDelete}
      />
      <AnswerSection
        title="Custom questions"
        answers={groups.custom}
        canAdd
        onAdd={() => onAdd("custom")}
        onEdit={onEdit}
        onDelete={onDelete}
      />
    </>
  )
}

function AnswersSkeleton() {
  return (
    <div className="flex flex-col gap-3" aria-hidden="true">
      {Array.from({ length: 8 }, (_, i) => (
        <Skeleton key={i} className="h-12 w-full" />
      ))}
    </div>
  )
}
