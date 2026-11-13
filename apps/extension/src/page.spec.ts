import { beforeEach, describe, expect, it } from "vitest"

// The reader/filler installs itself on `globalThis`; importing it is the whole setup.
import "./page.js"

/** The extension's page API, as the background worker calls it. */
function page(): EvePageApi {
  const api = (globalThis as unknown as { __evePage?: EvePageApi }).__evePage
  if (api === undefined) throw new Error("page.js did not install __evePage")
  return api
}

const FORM = `
  <form>
    <label for="first">First name</label>
    <input id="first" name="first_name" required />

    <span id="email-label">Email address</span>
    <input type="email" aria-labelledby="email-label" name="email" />

    <input aria-label="Phone number" name="phone" />

    <label>Cover letter<textarea name="cover_letter"></textarea></label>

    <label for="office">Office</label>
    <select id="office" name="office">
      <option value="">Choose</option>
      <option>Lagos</option>
      <option>Abuja</option>
    </select>

    <fieldset>
      <legend>Veteran status</legend>
      <label><input type="radio" name="veteran" value="yes" required />Yes</label>
      <label><input type="radio" name="veteran" value="no" />No</label>
    </fieldset>

    <input type="checkbox" name="terms" aria-label="I agree to the terms" />
    <input type="file" name="resume" aria-label="Resume" />
    <input type="password" name="password" aria-label="Password" />
    <input type="hidden" name="token" value="hidden-value" />
    <input aria-label="Read only" readonly value="fixed" />
    <input aria-label="Not shown" style="display: none" />
    <label for="years">Years of experience</label>
    <input id="years" name="years" type="number" />
    <label for="city">City</label>
    <input id="city" name="city" required />
  </form>
`

beforeEach(() => {
  document.body.innerHTML = FORM
})

describe("the page reader (ADR 0016: the extension reads labels with its own copy of the rules)", () => {
  it("reads visible controls with the reader's label precedence and kinds", () => {
    expect(page().read()).toEqual([
      { ref: "f0", label: "First name", kind: "text", required: true },
      { ref: "f1", label: "Email address", kind: "text", required: false },
      { ref: "f2", label: "Phone number", kind: "text", required: false },
      { ref: "f3", label: "Cover letter", kind: "textarea", required: false },
      { ref: "f4", label: "Office", kind: "select", required: false, options: ["Choose", "Lagos", "Abuja"] },
      { ref: "r5", label: "Veteran status", kind: "radio", required: true, options: ["Yes", "No"] },
      { ref: "f6", label: "I agree to the terms", kind: "checkbox", required: false },
      { ref: "f7", label: "Resume", kind: "file", required: false },
      { ref: "f8", label: "Years of experience", kind: "text", required: false },
      { ref: "f9", label: "City", kind: "text", required: true },
    ])
  })

  it("skips password, hidden, read-only and invisible controls, and never sends a value", () => {
    const labels = page().read().map((field) => field.label)
    expect(labels).not.toContain("Password")
    expect(labels).not.toContain("Read only")
    expect(labels).not.toContain("Not shown")
    expect(JSON.stringify(page().read())).not.toContain("hidden-value")
  })

  it("caps the page at 200 fields", () => {
    document.body.innerHTML = Array.from({ length: 250 }, (_value, index) => `<input aria-label="Question ${index}" name="q${index}" />`).join("")
    expect(page().read()).toHaveLength(200)
  })
})

describe("the page filler", () => {
  it("fills text, a select by option text and a radio by label, with input and change events", () => {
    const events: string[] = []
    document.addEventListener("input", (event) => events.push(`${(event.target as HTMLInputElement).name}:input`))
    document.addEventListener("change", (event) => events.push(`${(event.target as HTMLInputElement).name}:change`))
    // The background reads the page first; its refs are what the fill call addresses.
    page().read()

    const result = page().fill({
      values: [
        { ref: "f0", value: "Ada", kind: "text" },
        { ref: "f4", value: "Abuja", kind: "select" },
        { ref: "r5", value: "No", kind: "radio" },
      ],
      unanswered: [],
    })

    expect(result).toEqual({ filled: 3, unanswered: 1, mismatched: [] })
    expect((document.getElementById("first") as HTMLInputElement).value).toBe("Ada")
    expect((document.getElementById("office") as HTMLSelectElement).value).toBe("Abuja")
    expect((document.querySelector('input[value="no"]') as HTMLInputElement).checked).toBe(true)
    expect((document.querySelector('input[value="yes"]') as HTMLInputElement).checked).toBe(false)
    // City is required and still empty: it is outlined for the Candidate.
    const city = document.getElementById("city") as HTMLInputElement
    expect(city.style.outline).toBe("2px solid #b42318")
    expect(events).toEqual(expect.arrayContaining(["first_name:input", "first_name:change", "office:change", "veteran:change"]))
  })

  it("clears its outline once the Candidate fills the field", () => {
    page().read()
    page().fill({
      values: [
        { ref: "f0", value: "Ada", kind: "text" },
        { ref: "r5", value: "No", kind: "radio" },
      ],
      unanswered: [],
    })
    const city = document.getElementById("city") as HTMLInputElement
    expect(city.style.outline).toBe("2px solid #b42318")
    city.value = "Lagos"
    expect(page().fill({ values: [], unanswered: [] })).toEqual({ filled: 0, unanswered: 0, mismatched: [] })
    expect(city.style.outline).toBe("")
  })

  it("reports a value the page refused as mismatched instead of claiming it was filled", () => {
    page().read()
    const result = page().fill({ values: [{ ref: "f8", value: "not a number", kind: "text" }], unanswered: [] })
    expect(result.filled).toBe(0)
    expect(result.mismatched).toEqual(["f8"])
  })

  it("outlines a required file input but never gives it a file", () => {
    document.body.innerHTML = '<label for="cv">Resume</label><input id="cv" name="resume" type="file" required />'
    expect(page().read()).toEqual([{ ref: "f0", label: "Resume", kind: "file", required: true }])
    expect(page().fill({ values: [], unanswered: [] }).unanswered).toBe(1)
    const input = document.getElementById("cv") as HTMLInputElement
    expect(input.style.outline).toBe("2px solid #b42318")
    expect(input.files?.length ?? 0).toBe(0)
  })
})
