import { useEffect, useRef, useState, type ChangeEvent, type KeyboardEvent } from "react"

/** Quiet time after the last keystroke before the keyword applies (8W.2). */
export const TITLE_SEARCH_DEBOUNCE_MS = 300

/**
 * The title search field. It shows what the Candidate typed; the committed
 * keyword is trimmed and null when blank. Typing commits after 300 ms of quiet,
 * Enter commits at once, Escape (when non-empty) and the clear button empty the
 * field and commit at once. A keyword changed from outside (back, a link,
 * Clear filters) rewrites the field.
 */
export function useTitleSearch({
  keyword,
  onCommit,
}: {
  keyword: string | null
  onCommit: (keyword: string | null) => void
}) {
  const [text, setText] = useState(keyword ?? "")
  const [shownKeyword, setShownKeyword] = useState(keyword)
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null)
  const commitRef = useRef(onCommit)
  const keywordRef = useRef(keyword)

  useEffect(() => {
    commitRef.current = onCommit
    keywordRef.current = keyword
  })
  useEffect(() => () => cancel(), [])

  // An outside change to the keyword rewrites the field (design F4-8b step 5).
  if (keyword !== shownKeyword) {
    setShownKeyword(keyword)
    if (normalise(text) !== keyword) setText(keyword ?? "")
  }

  function cancel() {
    if (timer.current !== null) clearTimeout(timer.current)
    timer.current = null
  }

  function commit(value: string) {
    cancel()
    const next = normalise(value)
    if (next !== keywordRef.current) commitRef.current(next)
  }

  function onChange(event: ChangeEvent<HTMLInputElement>) {
    const value = event.target.value
    setText(value)
    cancel()
    timer.current = setTimeout(() => commit(value), TITLE_SEARCH_DEBOUNCE_MS)
  }

  function onKeyDown(event: KeyboardEvent<HTMLInputElement>) {
    if (event.key === "Enter") {
      event.preventDefault()
      commit(text)
    } else if (event.key === "Escape" && text !== "") {
      event.preventDefault()
      clear()
    }
  }

  function clear() {
    setText("")
    commit("")
  }

  return { text, onChange, onKeyDown, clear }
}

function normalise(value: string): string | null {
  const trimmed = value.trim()
  return trimmed === "" ? null : trimmed
}
