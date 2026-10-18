/**
 * Parses an amount the way the contract accepts it: positive, at most two
 * decimal places, at most 100,000,000. Thousands separators are allowed.
 * Returns null for anything else.
 */
export function parseAmount(input: string): number | null {
  const normalized = input.replace(/[,\s]/g, "")
  if (!/^\d+(\.\d{1,2})?$/.test(normalized)) return null
  const amount = Number(normalized)
  return amount > 0 && amount <= 100_000_000 ? amount : null
}
