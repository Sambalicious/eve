/**
 * EPIC-0002 cross-Candidate 404 registry (architecture r4, "Endpoint 404
 * registry"; r5-addendum "Routes added to the 404 registry"). One entry per
 * authenticated route of the covered prefixes: the case that proves
 * Candidate B cannot read or change Candidate A's data through it.
 *
 * `cross-candidate.int-spec.ts` enumerates Nest's route table at boot and fails
 * when a route under COVERED_PREFIXES has no entry here, or an entry names a
 * route that does not exist. Slice A2 widens COVERED_PREFIXES to every
 * authenticated route.
 */
export const COVERED_PREFIXES: readonly string[] = ["/v1/candidate-settings/job-criteria", "/v1/stack-posts", "/v1/job-postings"]

export type RegistryCase = Readonly<{ method: "GET" | "PUT" | "POST" | "DELETE" | "PATCH"; path: string; kind: string; proof: string }>

export const CROSS_CANDIDATE_CASES: readonly RegistryCase[] = [
  { method: "GET", path: "/v1/candidate-settings/job-criteria", kind: "own record", proof: "B's body holds B's values, none of A's" },
  { method: "PUT", path: "/v1/candidate-settings/job-criteria", kind: "own record", proof: "B's save changes B's row only; A's row and version are byte-equal" },
  { method: "GET", path: "/v1/stack-posts", kind: "own list", proof: "B's page and totalCount count B's posts only" },
  { method: "GET", path: "/v1/stack-posts/hiring-search-inputs", kind: "own record (EPIC-0007 P1)", proof: "reflects only the caller's own preferences: A has hints, B has none, so B gets []" },
  { method: "GET", path: "/v1/stack-posts/alert-feeds", kind: "own list + own verification (EPIC-0008)", proof: "B sees B's feeds only; B's verification is null while A has a record" },
  { method: "PUT", path: "/v1/stack-posts/alert-feeds/verification", kind: "own record, no ID (EPIC-0008)", proof: "writes only the caller's row; another Candidate's row, their registration gate and their reads are unchanged" },
  { method: "POST", path: "/v1/stack-posts/alert-feeds", kind: "create for session Candidate", proof: "A's record never lifts B's 409; a URL A registered is accepted for B once B has their own record; B's limit counts B's feeds" },
  { method: "DELETE", path: "/v1/stack-posts/alert-feeds/:id", kind: "own record by ID", proof: "A's feed ID sent by B gets 204 and A's feed stays" },
  { method: "GET", path: "/v1/stack-posts/hiring-feeds", kind: "own list + own verification (EPIC-0007 P3)", proof: "lists only own feeds and own verification: B gets null and [] while A has both" },
  { method: "PUT", path: "/v1/stack-posts/hiring-feeds/verification", kind: "own record, no ID (EPIC-0007 P3)", proof: "writes only the caller's row; another Candidate's row, their registration gate and their reads are unchanged" },
  { method: "POST", path: "/v1/stack-posts/hiring-feeds", kind: "create for session Candidate (EPIC-0007 P3)", proof: "A's record never lifts B's 409; A's URLs in either list never refuse B" },
  { method: "DELETE", path: "/v1/stack-posts/hiring-feeds/:id", kind: "own record by ID (EPIC-0007 P3)", proof: "A's Hiring feed ID sent by B gets the same no-op as an unknown ID, and A's feed stays" },
  { method: "GET", path: "/v1/stack-posts/hiring-posts", kind: "own list (EPIC-0007 P3)", proof: "B's page and totalCount count B's Hiring posts only" },
  { method: "GET", path: "/v1/job-postings", kind: "own list + cursor", proof: "B's list holds B's postings only; A's nextCursor presented by B is 400" },
  { method: "GET", path: "/v1/job-postings/:id", kind: "own record by ID", proof: "A's posting ID that B does not hold is 404 for B" },
  { method: "POST", path: "/v1/job-postings/links", kind: "create for session Candidate", proof: "a link A holds, pasted by B, gives B their own row; A's row is unchanged" },
  { method: "POST", path: "/v1/job-postings/check-again", kind: "create for session Candidate", proof: "B's press claims B's rows only (to waiting, no job); A's rows and A's jobs are unchanged" },
  
]
