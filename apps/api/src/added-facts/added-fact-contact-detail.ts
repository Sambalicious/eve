import type { ContactHeader } from "../documents/document-model.js"
import { containsContactDetail } from "../documents/contact-detail.js"

/**
 * FEAT-0017: the contact-detail rule for **added-fact text only**.
 *
 * The shared `containsContactDetail` is also read by the validator, generation's
 * profile filtering, the headline check and posting extraction; widening it would
 * change decisions for existing inputs with `ADDED_FACTS_ENABLED` off (PRD AC 10.1,
 * architecture "everything else is unchanged", FEAT-0009 non-goal). The contract's
 * `contact_detail` problem also names a URL, and copy `C-AF-59.contact` says
 * "links", so the extra rule lives here and is applied at the two added-fact
 * seams only: the write rules and generation's effective-fact resolver.
 */

/** An absolute URL or a `www.` link anywhere in the text. */
const LINK = /\b(?:https?:\/\/|www\.)\S+/i

export function containsAddedFactContactDetail(text: string, contact: ContactHeader | null): boolean {
  return containsContactDetail(text, contact) || LINK.test(text)
}
