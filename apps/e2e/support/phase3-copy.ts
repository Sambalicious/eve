/**
 * Phase 3 strings, byte for byte from
 * epics/active/EPIC-0007-hiring-posts/copy-deck.r2.md (C-HP-*) and the EPIC-0005
 * strings it reuses (C-SP-*, apps/web entities/stack-post copy on 412ee14).
 * Tests compare against these, never against the web app's copy objects.
 */
export const P3 = {
  // Hiring Alert feeds section
  feedsTitle: "Hiring Alert feeds", // C-HP-FEEDS-SEC-TITLE
  verifyMissingTitle: "You haven't recorded permitted use", // C-HP-VERIFY-MISSING-TITLE
  verifyMissingBody:
    "Eve reads your Hiring Alert feeds only after you record that reading them is permitted. Hiring search links and Check this job still work.", // C-HP-VERIFY-MISSING-BODY
  verifyMissingAction: "Record permitted use", // C-HP-VERIFY-MISSING-ACTION
  verifyDone: (date: string) => `Permitted use recorded ${date}`, // C-HP-VERIFY-DONE
  verifyUpdate: "Update", // C-HP-VERIFY-UPDATE
  verifyUpdateSr: "Update permitted use for Hiring Alert feeds", // C-HP-VERIFY-UPDATE-SR
  dialogTitle: "Permitted use for Hiring Alert feeds", // C-HP-VERIFY-DIALOG-TITLE
  dialogHelp:
    "This record is yours and covers only your Hiring Alert feeds. Eve reads them only after it's saved. Only you see the basis.", // C-HP-VERIFY-DIALOG-HELP
  verifySubmit: "Save permitted use", // C-HP-VERIFY-SUBMIT
  verifySaved: "Permitted use saved.", // C-HP-VERIFY-SAVED
  verifyErrNet: "Couldn't save permitted use. Nothing changed. Try again.", // C-HP-VERIFY-ERR-NET
  feedsListTitle: "Your feeds", // C-HP-FEEDS-TITLE
  feedsCount: (n: number) => `${n} of 10`, // C-HP-FEEDS-COUNT
  feedsNone: "None yet. Create an alert from a query in Hiring search links.", // C-HP-FEEDS-NONE
  feedAdd: "Add feed", // C-HP-FEED-ADD
  feedErrLimit: "The limit is 10 Hiring Alert feeds. Remove one to add another.", // C-HP-FEED-ERR-LIMIT
  feedErrOtherList: "This feed is already an Alert feed under Stack posts. Remove it there to add it here.", // C-HP-FEED-ERR-OTHER-LIST
  feedFallbackName: "Hiring Alert feed", // C-HP-FEED-FALLBACK-NAME
  feedAdded: "Hiring Alert feed added.", // C-HP-FEED-ADDED
  removeTitle: "Remove this Hiring Alert feed?", // C-HP-REMOVE-TITLE
  removeDone: "Hiring Alert feed removed.", // C-HP-REMOVE-DONE

  // Reused EPIC-0005 strings
  verifyDateLabel: "Verification date", // C-SP-VERIFY-DATE-LABEL
  verifyBasisLabel: "Basis for permitted use", // C-SP-VERIFY-BASIS-LABEL
  verifyDateErr: "Enter the verification date.", // C-SP-VERIFY-DATE-ERR
  verifyDateFuture: "Enter today or an earlier date.", // C-SP-VERIFY-DATE-FUTURE
  verifyBasisErr: "Enter the basis for permitted use.", // C-SP-VERIFY-BASIS-ERR
  verifyBasisLong: "Use 500 characters or fewer.", // C-SP-VERIFY-BASIS-LONG
  cancel: "Cancel", // C-SP-CANCEL
  feedUrlLabel: "Feed URL", // C-SP-FEED-URL-LABEL
  feedLabelLabel: "Label (optional)", // C-SP-FEED-LABEL-LABEL + C-SP-OPTIONAL
  feedUrlErrDup: "This feed is already registered.", // C-SP-FEED-URL-ERR-DUP
  feedUrlErrFormat: "This isn't a Google Alerts feed URL. Those start with https://www.google.com/alerts/feeds/", // C-SP-FEED-URL-ERR-FORMAT
  feedRemove: "Remove", // C-SP-FEED-REMOVE
  removeConfirm: "Remove feed", // C-SP-REMOVE-CONFIRM
  feedRemoveSr: (name: string, digits: string) => `Remove ${name}, feed ending ${digits.split("").join(" ")}`, // C-SP-FEED-REMOVE-SR
  feedRowName: (name: string, digits: string) => `${name}, feed ending ${digits.split("").join(" ")}`, // FeedRow aria-label
  stackFeedErrOtherList: "This feed is already a Hiring Alert feed. Remove it from the Hiring view to add it here.", // C-SP-FEED-ERR-OTHER-LIST
  stackFeedAdd: "Add feed", // C-SP-FEED-ADD
  stackFeedsTitle: "Alert feeds", // C-SP-FEEDS-SEC-TITLE

  // Hiring posts section
  postsTitle: "Hiring posts", // C-HP-POSTS-TITLE
  notVetted: "Not vetted", // C-HP-NOTCHECKED
  rowCheck: "Check this job", // C-HP-ROW-CHECK
  rowCheckSr: (title: string) => `Check this job from ${title}`, // C-HP-ROW-CHECK-SR
  rowHelp: "Paste the employer's application link from this post, or add the job description. Eve doesn't open the post.", // C-HP-ROW-HELP
  rowUrlLabel: (title: string) => `Application link for ${title}`, // C-HP-ROW-URL-LABEL
  rowClose: "Close", // C-HP-ROW-CLOSE
  checkLink: "Check link", // reused C-HP-CHECK-SUBMIT
  pageNav: "Hiring posts pages", // C-HP-PAGE-NAV-SR
  pageStatus: (page: number, pages: number) => `Page ${page} of ${pages}`, // C-SP-PAGE-STATUS
  pageNext: "Next", // C-SP-PAGE-NEXT
  pagePrev: "Previous", // C-SP-PAGE-PREV
  sourceRemoved: "Removed feed", // C-SP-SOURCE-REMOVED
  source: (name: string) => `from ${name}`, // C-SP-SOURCE
  postsEmptyUnverifiedTitle: "Hiring posts start after you record permitted use", // C-HP-POSTS-EMPTY-UNVERIFIED-TITLE
  postsEmptyUnverifiedBody: "Until then, you can't add Hiring Alert feeds. Hiring search links still work.", // C-HP-POSTS-EMPTY-UNVERIFIED-BODY
  postsEmptyUnverifiedAction: "Go to Hiring Alert feeds", // C-HP-POSTS-EMPTY-UNVERIFIED-ACTION
  postsEmptyNoFeedsTitle: "No Hiring Alert feeds yet", // C-HP-POSTS-EMPTY-NOFEEDS-TITLE
  postsEmptyNoFeedsBody: "Create an alert from a hiring query, then add its feed URL under Hiring Alert feeds.", // C-HP-POSTS-EMPTY-NOFEEDS-BODY
  postsEmptyNoFeedsAction: "Go to hiring queries", // C-HP-POSTS-EMPTY-NOFEEDS-ACTION
  postsEmptyWaitingTitle: "No Hiring posts yet", // C-HP-POSTS-EMPTY-WAITING-TITLE
  postsEmptyWaitingBody:
    "Eve reads your Hiring Alert feeds at 02:00, 08:00, 14:00 and 20:00 WAT and keeps only LinkedIn posts and articles.", // C-HP-POSTS-EMPTY-WAITING-BODY

  // API
  notVerifiedMessage: "Record the permitted-use verification for Google Alerts feeds before registering a feed.", // 409 alert_feeds_not_verified
} as const

/** Text no Phase 3 surface may show (HAF:333, D12). */
export const FORBIDDEN_ROLE_TEXT = ["the person who runs your Eve", "Operator", "shared with Stack posts", "Record it under Stack posts"] as const

/** EPIC-0006 posting status wording the Hiring post label must not reuse (HP:245). */
export const FORBIDDEN_LABELS = ["Not checked yet", "Not checked", "Unchecked"] as const
