import type { NotificationEmailType } from "./notification"

const EMAIL_TYPE: Record<NotificationEmailType, string> = {
  confirmed_submission: "Confirmed Submission",
  blocked_application: "Blocked Application",
  daily_summary: "daily summary",
  cost_pause: "cost pause",
}

/** Advanced off: no automation words (owner decision 2; COPY PROPOSALS). */
const EMAIL_TYPE_PLAIN: Record<NotificationEmailType, string> = {
  confirmed_submission: "application confirmation",
  blocked_application: "needs-you",
  daily_summary: "daily summary",
  cost_pause: "cost pause",
}

/** Notification copy from design-spec.r4.md, copy catalogue C-NOTIFY-*. Exact strings. */
export const notificationCopy = {
  /** C-NOTIFY-1. */
  failure: {
    title: "An email didn't send",
    text: (emailType: NotificationEmailType, timeWat: string, plain = false) =>
      `The ${(plain ? EMAIL_TYPE_PLAIN : EMAIL_TYPE)[emailType]} email from ${timeWat} couldn't be sent from your Gmail account. Nothing was resubmitted or changed. If this keeps happening, check the Gmail app password in the server's environment.`,
    link: "See what wasn't sent",
  },
  /** `dashboard.access_requests.*` from EPIC-0003 copy-deck.r2.md. Exact strings; ICU plurals on `count`. */
  accessRequests: {
    titleWaiting: "Access requests are waiting",
    textWaiting: (count: number) =>
      `${count === 1 ? "1 access request is waiting" : `${count} access requests are waiting`} because email isn't set up. Eve stored them and sends them once Gmail is set up in the server's environment. Eve deletes unsent requests after 90 days.`,
    titleFailed: "An access request email didn't send",
    textFailed: (count: number) =>
      `${count === 1 ? "1 access request couldn't" : `${count} access requests couldn't`} be emailed to you from your Gmail account. The requests are stored, but Eve won't try those emails again. Check the Gmail app password in the server's environment.`,
  },
} as const
