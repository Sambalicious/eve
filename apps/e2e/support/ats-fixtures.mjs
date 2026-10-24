/**
 * EPIC-0007 Phase 2 fixtures: the ATS public API answers the stack server
 * returns instead of the live Greenhouse, Lever and Ashby APIs (AC 10.5). The
 * URLs are the ones the api builds in apps/api/src/discovery/sources/ats-lookup.ts
 * and ats-readers.ts on origin/main c01f56b.
 */

export const GREENHOUSE_JOB_URL = "https://boards.greenhouse.io/acme/jobs/4012345"
export const LEVER_JOB_URL = "https://jobs.lever.co/acme/7f3c2a10-1111-2222-3333-444455556666"
export const ASHBY_JOB_URL = "https://jobs.ashbyhq.com/beta/0a1b2c3d-0000-1111-2222-333344445555"

/** Exact API URLs per fixture, matched without the query string. */
export const ATS_API = {
  greenhouse: "https://boards-api.greenhouse.io/v1/boards/acme/jobs/4012345",
  lever: "https://api.lever.co/v0/postings/acme/7f3c2a10-1111-2222-3333-444455556666",
  ashby: "https://api.ashbyhq.com/posting-api/job-board/beta",
}

export const GREENHOUSE_JOB = {
  id: 4012345,
  title: "Senior Frontend Engineer",
  absolute_url: GREENHOUSE_JOB_URL,
  requisition_id: "4012345",
  company_name: "Acme",
  location: { name: "Remote" },
  content: "&lt;p&gt;Remote. Build React features. Salary USD 60,000 to 80,000 per year.&lt;/p&gt;",
}

export const LEVER_JOB = {
  id: "7f3c2a10-1111-2222-3333-444455556666",
  text: "Frontend Engineer",
  hostedUrl: LEVER_JOB_URL,
  descriptionPlain: "Remote. Build React features.",
}

export const ASHBY_BOARD = {
  jobs: [
    {
      id: "0a1b2c3d-0000-1111-2222-333344445555",
      title: "Tech Lead",
      jobUrl: ASHBY_JOB_URL,
      isListed: true,
      location: "Remote",
      descriptionPlain: "Remote. Lead the frontend team.",
    },
  ],
}
