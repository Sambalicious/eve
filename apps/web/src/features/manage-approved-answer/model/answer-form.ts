import {
  approvedAnswerCopy,
  type ApprovedAnswer,
  type NewApprovedAnswer,
  type SensitiveTopic,
  type StandardTopic,
} from "@/entities/approved-answer"

/** The group the sheet was opened from. Salary has its own cards. */
export type AnswerGroup = "standard" | "sensitive" | "custom"

/** What the sheet is doing: adding to a group, or editing one answer's value. */
export type AnswerSheetMode =
  | { kind: "create"; group: AnswerGroup }
  | { kind: "edit"; answer: ApprovedAnswer }

export interface AnswerFormValues {
  standardTopic: StandardTopic | ""
  sensitiveTopic: SensitiveTopic | ""
  skill: string
  question: string
  value: string
}

export type AnswerFormErrors = Partial<Record<"topic" | "skill" | "question" | "value", string>>

export const emptyAnswerForm: AnswerFormValues = {
  standardTopic: "",
  sensitiveTopic: "",
  skill: "",
  question: "",
  value: "",
}

export function initialAnswerForm(mode: AnswerSheetMode): AnswerFormValues {
  return mode.kind === "edit" ? { ...emptyAnswerForm, value: mode.answer.value } : emptyAnswerForm
}

/**
 * Client checks before sending, with the catalogue's copy (C-VAL-ANS-1,
 * C-VAL-ANS-2). The backend checks the same rules and answers with the same
 * strings. Topic and skill have no catalogue copy (OPEN[designer]); the topic
 * select starts on a topic, so only a skill name can be missing.
 */
export function validateAnswerForm(mode: AnswerSheetMode, values: AnswerFormValues): AnswerFormErrors {
  const errors: AnswerFormErrors = {}
  if (mode.kind === "create" && mode.group === "custom" && values.question.trim() === "") {
    errors.question = approvedAnswerCopy.emptyQuestion
  }
  if (mode.kind === "create" && mode.group === "standard" && values.standardTopic === "skill_years" && values.skill.trim() === "") {
    errors.skill = approvedAnswerCopy.emptyValue
  }
  if (values.value.trim() === "") errors.value = approvedAnswerCopy.emptyValue
  return errors
}

/** The create request for a valid form. */
export function toNewAnswer(group: AnswerGroup, values: AnswerFormValues): NewApprovedAnswer {
  switch (group) {
    case "standard": {
      const topic = values.standardTopic || "notice_period"
      return topic === "skill_years"
        ? { group, topic, skill: values.skill.trim(), value: values.value }
        : { group, topic, value: values.value }
    }
    case "sensitive":
      return { group, topic: values.sensitiveTopic || "demographic", value: values.value }
    case "custom":
      return { group, question: values.question, value: values.value }
    default: {
      const exhaustive: never = group
      return exhaustive
    }
  }
}
