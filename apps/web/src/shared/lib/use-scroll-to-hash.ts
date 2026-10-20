import { useEffect } from "react"
import { useLocation } from "react-router-dom"

/** With a hash such as `#ai-provider`, scroll to that section once it has rendered. */
export function useScrollToHash(isReady: boolean) {
  const { hash } = useLocation()
  useEffect(() => {
    if (!isReady || !hash) return
    document.getElementById(decodeURIComponent(hash.slice(1)))?.scrollIntoView?.({ block: "start" })
  }, [hash, isReady])
}
