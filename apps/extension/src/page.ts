/**
 * Injected into the employer's tab (ADR 0016): READ the form, FILL it, and
 * never submit, never click, never touch a file input.
 *
 * This is a classic script with no imports: Chrome injects `files` as classic
 * scripts, and the wrapped body keeps its names out of the page's global scope.
 * It installs `globalThis.__evePage`, which the background worker calls with
 * `chrome.scripting.executeScript({ func })` in the same isolated world. The
 * label precedence is the automatic reader's (aria-label, aria-labelledby,
 * label[for], the wrapping label, the fieldset legend, placeholder, name), so a
 * label Eve classifies means what it means there.
 */
void (() => {
  /** Controls whose value Eve never reads or sets. `password` is a sign-in form, not an application field. */
  const SKIP_TYPES: ReadonlySet<string> = new Set(["hidden", "submit", "button", "image", "reset", "password"])
  const MAX_FIELDS = 200
  const MAX_LABEL = 300
  const MAX_OPTIONS = 100
  const MAX_OPTION_TEXT = 200
  const REF_PATTERN = /^[fr]\d{1,4}$/
  const OUTLINE = "2px solid #b42318"
  const OUTLINE_MARK = "data-eve-outline"

  function textOf(element: Element | null): string {
    if (element === null) return ""
    const text = element instanceof HTMLElement ? element.innerText || element.textContent || "" : element.textContent || ""
    return text.replace(/\s+/g, " ").trim()
  }

  function labelOf(element: HTMLElement): string {
    const aria = element.getAttribute("aria-label")
    if (aria !== null && aria.trim() !== "") return aria.replace(/\s+/g, " ").trim()
    const labelledBy = element.getAttribute("aria-labelledby")
    if (labelledBy !== null && labelledBy.trim() !== "") {
      return labelledBy
        .split(/\s+/)
        .map((id) => textOf(document.getElementById(id)))
        .join(" ")
        .replace(/\s+/g, " ")
        .trim()
    }
    if (element.id !== "") {
      const label = document.querySelector(`label[for="${CSS.escape(element.id)}"]`)
      if (label !== null) return textOf(label)
    }
    const wrapping = element.closest("label")
    if (wrapping !== null) return textOf(wrapping)
    const set = element.closest("fieldset")
    if (set !== null) return textOf(set.querySelector("legend"))
    return (element.getAttribute("placeholder") ?? element.getAttribute("name") ?? "").replace(/\s+/g, " ").trim()
  }

  /** The label an option of a radio stands for: its own label, else its value. */
  function optionLabel(input: HTMLInputElement): string {
    if (input.id !== "") {
      const label = document.querySelector(`label[for="${CSS.escape(input.id)}"]`)
      if (label !== null && textOf(label) !== "") return textOf(label)
    }
    const wrapping = input.closest("label")
    if (wrapping !== null && textOf(wrapping) !== "") return textOf(wrapping)
    return input.value
  }

  /**
   * Visible to the Candidate. jsdom has no layout engine, so a document that
   * reports no layout at all is read by its styles: that keeps the unit test
   * honest without letting a hidden control through in a real browser.
   */
  function visible(element: HTMLElement): boolean {
    if (element.hidden || element.getAttribute("aria-hidden") === "true") return false
    const style = getComputedStyle(element)
    if (style.display === "none" || style.visibility === "hidden" || style.opacity === "0") return false
    const laidOut = document.body.getClientRects().length > 0
    if (laidOut && !(element.offsetWidth || element.offsetHeight || element.getClientRects().length)) return false
    return true
  }

  /** The control's kind, or "skip" for a control Eve never reads. */
  function kindOf(element: HTMLElement): EveFieldKind | "skip" {
    if (element instanceof HTMLSelectElement) return "select"
    if (element instanceof HTMLTextAreaElement) return "textarea"
    if (!(element instanceof HTMLInputElement)) return "skip"
    const type = (element.getAttribute("type") ?? "text").toLowerCase()
    if (SKIP_TYPES.has(type)) return "skip"
    if (type === "checkbox") return "checkbox"
    if (type === "file") return "file"
    if (type === "radio") return "radio"
    return "text"
  }

  function isRequired(element: HTMLElement): boolean {
    return (
      (element instanceof HTMLInputElement || element instanceof HTMLTextAreaElement || element instanceof HTMLSelectElement) &&
      (element.required || element.getAttribute("aria-required") === "true")
    )
  }

  function read(): EvePageField[] {
    const fields: EvePageField[] = []
    const radios = new Map<string, EvePageField>()
    let index = 0
    for (const element of document.querySelectorAll<HTMLElement>("input, textarea, select")) {
      if (fields.length >= MAX_FIELDS) break
      const kind = kindOf(element)
      if (kind === "skip" || !visible(element)) continue
      if ((element instanceof HTMLInputElement || element instanceof HTMLTextAreaElement) && element.readOnly) continue
      if (element instanceof HTMLInputElement && element.disabled) continue
      if ((element instanceof HTMLTextAreaElement || element instanceof HTMLSelectElement) && element.disabled) continue

      if (kind === "radio" && element instanceof HTMLInputElement) {
        const name = element.name !== "" ? element.name : `eve-radio-${index}`
        let group = radios.get(name)
        if (group === undefined) {
          const set = element.closest("fieldset")
          const legend = set === null ? "" : textOf(set.querySelector("legend"))
          const ref = `r${index++}`
          group = { ref, label: (legend !== "" ? legend : labelOf(element)).slice(0, MAX_LABEL), kind: "radio", required: isRequired(element), options: [] }
          radios.set(name, group)
          fields.push(group)
        }
        element.setAttribute("data-eve-ref", group.ref)
        group.required = group.required || isRequired(element)
        const option = optionLabel(element).slice(0, MAX_OPTION_TEXT)
        const options = group.options ?? []
        if (option !== "" && !options.includes(option) && options.length < MAX_OPTIONS) options.push(option)
        group.options = options
        continue
      }

      const ref = `f${index++}`
      element.setAttribute("data-eve-ref", ref)
      const field: EvePageField = { ref, label: labelOf(element).slice(0, MAX_LABEL), kind, required: isRequired(element) }
      if (kind === "select" && element instanceof HTMLSelectElement) {
        field.options = [...element.options]
          .map((option) => option.text.replace(/\s+/g, " ").trim().slice(0, MAX_OPTION_TEXT))
          .filter((text) => text !== "")
          .slice(0, MAX_OPTIONS)
      }
      fields.push(field)
    }
    return fields
  }

  /** Sets a property through its prototype setter, as a typing Candidate's own input would. */
  function setNative(element: HTMLElement, property: "value" | "checked", value: string | boolean): boolean {
    const prototype = element instanceof HTMLSelectElement ? HTMLSelectElement.prototype : element instanceof HTMLTextAreaElement ? HTMLTextAreaElement.prototype : HTMLInputElement.prototype
    const descriptor = Object.getOwnPropertyDescriptor(prototype, property)
    if (descriptor?.set === undefined) return false
    descriptor.set.call(element, value)
    return true
  }

  function dispatch(element: HTMLElement): void {
    element.dispatchEvent(new Event("input", { bubbles: true }))
    element.dispatchEvent(new Event("change", { bubbles: true }))
  }

  function checkedValue(value: string): boolean {
    return /^(true|yes|y|1|on|checked)$/i.test(value.trim())
  }

  /** One planned value: type it in, choose it, or check it; then verify by reading it back. */
  function setValue(nodes: readonly HTMLElement[], value: EvePageValue): boolean {
    const first = nodes[0]
    if (first === undefined) return false
    if (value.kind === "file") return false
    if (value.kind === "radio") {
      for (const node of nodes) {
        if (!(node instanceof HTMLInputElement)) continue
        if (optionLabel(node) !== value.value && node.value !== value.value) continue
        if (!setNative(node, "checked", true)) return false
        dispatch(node)
        return node.checked
      }
      return false
    }
    if (value.kind === "checkbox") {
      if (!(first instanceof HTMLInputElement)) return false
      const wanted = checkedValue(value.value)
      if (!setNative(first, "checked", wanted)) return false
      dispatch(first)
      return first.checked === wanted
    }
    if (value.kind === "select") {
      if (!(first instanceof HTMLSelectElement)) return false
      const options = [...first.options]
      const option = options.find((item) => item.text.replace(/\s+/g, " ").trim() === value.value) ?? options.find((item) => item.value === value.value)
      if (option === undefined) return false
      if (!setNative(first, "value", option.value)) return false
      dispatch(first)
      return first.value === option.value
    }
    if (first instanceof HTMLInputElement || first instanceof HTMLTextAreaElement) {
      if (!setNative(first, "value", value.value)) return false
      dispatch(first)
      return first.value === value.value
    }
    return false
  }

  function clearOutlines(): void {
    for (const element of document.querySelectorAll<HTMLElement>(`[${OUTLINE_MARK}]`)) {
      element.style.outline = ""
      element.style.outlineOffset = ""
      element.removeAttribute(OUTLINE_MARK)
    }
  }

  /**
   * Outlines every required control left without a value, and counts them once
   * per field. A file input is outlined like any other field (the Candidate sees
   * that the resume is still missing), but it is never given a value or clicked.
   */
  function outlineRequired(): number {
    const seen = new Set<string>()
    let unanswered = 0
    for (const element of document.querySelectorAll<HTMLElement>("input, textarea, select")) {
      if (!isRequired(element) || !visible(element)) continue
      if (element instanceof HTMLInputElement && SKIP_TYPES.has(element.type)) continue
      const ref = element.getAttribute("data-eve-ref") ?? ""
      if (ref !== "" && seen.has(ref)) continue
      const filled =
        element instanceof HTMLInputElement && element.type === "radio"
          ? (element.name === "" ? [element] : [...document.getElementsByName(element.name)]).some((node) => node instanceof HTMLInputElement && node.checked)
          : element instanceof HTMLInputElement && element.type === "checkbox"
            ? element.checked
            : (element as HTMLInputElement).value.trim() !== ""
      if (filled) continue
      if (ref !== "") seen.add(ref)
      unanswered++
      element.style.outline = OUTLINE
      element.style.outlineOffset = "1px"
      element.setAttribute(OUTLINE_MARK, "")
    }
    return unanswered
  }

  function fill(payload: EvePageFillPayload): EvePageFillResult {
    clearOutlines()
    const mismatched: string[] = []
    let filled = 0
    for (const value of payload.values) {
      if (!REF_PATTERN.test(value.ref)) {
        mismatched.push(value.ref)
        continue
      }
      const nodes = [...document.querySelectorAll<HTMLElement>(`[data-eve-ref="${value.ref}"]`)]
      if (setValue(nodes, value)) filled++
      else mismatched.push(value.ref)
    }
    return { filled, unanswered: outlineRequired(), mismatched }
  }

  const host = globalThis as unknown as { __evePage?: EvePageApi }
  host.__evePage = { read, fill }
})()
