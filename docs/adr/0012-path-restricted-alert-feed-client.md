# 0012. Path-restricted outbound client for Google Alerts feeds

Date: 2026-10-21
Status: Proposed (EPIC-0005 Architect). Complements 0004; leaves the board reader allowlist (`board-http.ts`) unchanged.

## Context

EPIC-0005 reads Google Alerts RSS feeds that the Candidate registers. The feeds live on `www.google.com`, which also serves search, results and `google.com/url` redirect pages. The scope forbids any request to those pages and to linkedin.com (PRD AC 6.1, 6.2, 6.4). Every feed entry links to a `google.com/url` redirect that wraps a LinkedIn URL. The existing board client allows whole hosts, follows no redirects (`redirect: "error"`), and is shared by every board reader.

## Decision

- A new client, `apps/api/src/stack-posts/alert-feed-http.ts`, is the only code in the Stack posts module that may call `fetch`. An ESLint rule enforces this.
- Before any I/O it accepts only a URL that matches `^https://www\.google\.com/alerts/feeds/[0-9]+/[0-9]+$` and whose `URL` parse has no port, credentials, query or fragment. It then requests `https://www.google.com` + the parsed path, never the raw input.
- `redirect: "manual"`: any 3xx is a failure (`redirected`) and `Location` is never read. 10 s timeout. 1 MiB cap read as a stream. Retries only on 429 and 5xx, with the board readers' delays, and only for scheduled reads.
- Failures are classified into six codes (`not_reachable`, `unexpected_response`, `redirected`, `not_a_feed`, `too_large`, `timed_out`). Registration and scheduled reads share them.
- Feed entry links are parsed, never requested. The LinkedIn target is read from the `url` query parameter.
- `www.google.com` is never added to `BOARD_API_HOSTS`.

## Alternatives rejected

- Add `www.google.com` to the board allowlist: any board reader bug could then reach search pages. AC 6.1 rejects this explicitly.
- Add per-host path prefixes to the shared board client: this widens a client six readers depend on, and a prefix check (`/alerts/feeds/`) is looser than the exact pattern.
- Route through the Squid egress proxy (ADR 0008): it filters by host only and was built for the browser. It adds a hop without adding path control.

## Consequences

- Two small HTTP clients exist instead of one. Their limits are compared by a test ("no looser than the board readers").
- Any future alert source (PRD backlog) needs its own exact pattern and permitted-use check rather than a host entry.
- If Google answers automated reads with a consent or "sorry" redirect, feeds show `redirected` and Eve does not work around it.
