import type { NotificationEmailType } from "./notification"

const EMAIL_TYPE: Record<NotificationEmailType, string> = {
  confirmed_submission: "Confirmed Submission",
  blocked_application: "Blocked Application",
  daily_summary: "daily summary",
  cost_pause: "cost pause",
}

/** Notification copy from design-spec.r4.md, copy catalogue C-NOTIFY-*. Exact strings. */
export const notificationCopy = {
  /** C-NOTIFY-1. */
  failure: {
    title: "An email didn't send",
    text: (emailType: NotificationEmailType, timeWat: string) =>
      `The ${EMAIL_TYPE[emailType]} email from ${timeWat} couldn't be sent from your Gmail account. Nothing was resubmitted or changed. If this keeps happening, check the Gmail app password in the server's environment.`,
    link: "See what wasn't sent",
  },
} as const
