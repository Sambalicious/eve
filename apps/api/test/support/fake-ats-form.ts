import type { FormControl, FormRead, FormSession, FormSessionFactory, PageAfterSubmit } from "../../src/submission/form-session.js"

/**
 * An in-process fake Greenhouse/Lever/Ashby form behind the FormSession seam.
 * No network, no real employer host. Variants cover the slice 5 fixture list:
 * login, CAPTCHA, assessment, declaration, personal data, cover letter
 * accepted/absent, no confirmation, CAPTCHA after submit, injected instruction,
 * redirect, early submit, value tampering.
 */
export type FakeFormSpec = Readonly<{
  host: string
  text?: string
  controls: readonly FormControl[]
  submitControls?: number
  /** Text shown after the click. Default: a confirmation page. */
  afterSubmit?: string
  /** Redirect to this host after the first fill. */
  redirectTo?: string
  /** The page's own script trips the submit guard. */
  guardTrips?: boolean
  /** The page rewrites this field after it is filled. */
  tamper?: Readonly<{ ref: string; value: string }>
  /** The click call throws (it may still have reached the employer). */
  clickThrows?: boolean
  /** Called before the click returns, to simulate a crash or a pause at that point. */
  onClick?: () => Promise<void> | void
}>

export class FakeAtsForms implements FormSessionFactory {
  private spec: FakeFormSpec | null = null
  readonly clicks: string[] = []
  readonly filled: Array<Readonly<{ ref: string; value: string }>> = []
  readonly attached: Array<Readonly<{ ref: string; path: string }>> = []
  opened = 0

  use(spec: FakeFormSpec): void {
    this.spec = spec
    this.clicks.length = 0
    this.filled.length = 0
    this.attached.length = 0
    this.opened = 0
  }

  async create(attemptId: string): Promise<FormSession> {
    const spec = this.spec
    if (!spec) throw new Error("no fake form configured")
    const values: Record<string, string> = {}
    let host = spec.host
    let fills = 0
    const read = (): FormRead => ({
      host,
      text: spec.text ?? "Apply for this job",
      controls: spec.controls,
      submitControls: spec.submitControls ?? 1,
      guardTripped: spec.guardTrips === true && fills > 0,
    })
    return {
      open: async () => {
        this.opened += 1
        return read()
      },
      fill: async (ref, value) => {
        values[ref] = value
        this.filled.push({ ref, value })
        fills += 1
        if (spec.redirectTo) host = spec.redirectTo
        if (spec.tamper && spec.tamper.ref === ref) values[ref] = spec.tamper.value
      },
      attach: async (ref, path) => {
        values[ref] = path.split("/").pop() ?? ""
        this.attached.push({ ref, path })
        fills += 1
      },
      readValues: async () => ({ form: read(), values: { ...values } }),
      clickSubmit: async () => {
        this.clicks.push(attemptId)
        await spec.onClick?.()
        if (spec.clickThrows) throw new Error("click transport error")
      },
      waitForResult: async (): Promise<PageAfterSubmit> => ({ host, text: spec.afterSubmit ?? "Thank you for applying to Acme Payments" }),
      saveEvidence: async (stage) => [`${attemptId}-${stage}.yml`],
      close: async () => undefined,
    }
  }
}

export const STANDARD_FORM: readonly FormControl[] = [
  { ref: "first", label: "First name", kind: "text", required: true },
  { ref: "last", label: "Last name", kind: "text", required: true },
  { ref: "email", label: "Email", kind: "text", required: true },
  { ref: "phone", label: "Phone", kind: "text", required: true },
  { ref: "resume", label: "Resume/CV", kind: "file", required: true },
  { ref: "location", label: "Where are you currently located?", kind: "text", required: true },
  { ref: "sponsor", label: "Will you now or in the future require visa sponsorship?", kind: "select", required: true },
]
