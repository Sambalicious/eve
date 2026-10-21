# PRD r2 AC 1.2 item 6, AC 1.4, AC 6.9, AC 7.6, AC 11.1 to 11.30, OQ6, OQ7. Design spec r2 F2 to F8, S2, feedback matrix, accessibility.
# r2 of this file follows design-spec.r3.md (approved 2026-10-21): F4, F5, F5b, F5c, F9, S2, feedback matrix, Interaction patterns > Toasts.
#   Network, rate-limit, rejected and load errors are toasts in the dialog's own toaster. Field errors stay inline. Success stays in place.
# Copy: strings come from copy-deck.r2.md and are referenced by key. Strings the PRD fixes are quoted with their AC.
#   New r3 keys (landing.request.toast_region_label, app.toast.close_label) are written in copy-deck.r3.md; QA reads their text there.
# "The dialog toast" means a toast shown by the toaster inside the dialog, named by landing.request.toast_region_label.
# Shared fixtures used below:
#   public origin          https://eve.example
#   Operator address       operator@eve.example (server setting NOTIFY_TO)
#   visitor email          ada@example.com
#   visitor IP             203.0.113.7, as set by the trusted reverse proxy
#   "the mail capture"     a local SMTP sink that records every message the sender hands over
#   "a valid request"      email ada@example.com, empty note, empty honeypot, sent at least 3 seconds after the dialog opened,
#                          with Origin https://eve.example and a JSON body
Feature: Request access dialog and endpoint
  As a visitor without an invite
  I want to send the person who runs Eve a short request from the page
  So that I can ask for access without seeing or needing their email address

  Background:
    Given the public origin is "https://eve.example"
    And the server's Operator address is "operator@eve.example"
    And the access-request store, the outbox and the mail capture are empty

  # ── Section 6 entry point ───────────────────────────────────

  @happy
  Scenario: Section 6 shows the request row between the no-sign-up and signed-invite paragraphs
    Given the visitor has no session
    When the visitor opens "/"
    Then the section 6 items appear in this order:
      | key                           |
      | landing.access.invite         |
      | landing.access.no_signup      |
      | landing.access.request_note   |
      | landing.access.request_button |
      | landing.access.signed_invite  |
      | landing.access.data_line      |
      | landing.access.cta            |

  @happy
  Scenario: The Request access button is an outline button that announces a dialog
    Given the visitor has no session
    When the visitor opens "/"
    Then "Request access" (landing.access.request_button, PRD AC 1.2) is an outline button
    And it reports that it opens a dialog
    And the section 6 "Sign in" is the only filled button in view

  @happy
  Scenario Outline: The Request access button shows whatever the mailer state
    Given the visitor has no session
    And the server mailer is <mailer state>
    When the visitor opens "/"
    Then section 6 shows "Request access" (landing.access.request_button)
    And section 6 shows landing.access.request_note with the same text in both cases

    Examples:
      | mailer state  |
      | configured    |
      | unconfigured  |

  @validation
  Scenario: The page holds no mailto link and no form outside the dialog
    Given the visitor has no session
    When the visitor opens "/"
    Then the page holds no "mailto:" link
    And the page holds no text input, form or submit control while the dialog is closed

  # ── Dialog open and close ───────────────────────────────────

  @happy
  Scenario: Pressing Request access opens the dialog with focus on the email field
    Given the visitor has no session
    And the visitor has opened "/"
    When the visitor presses "Request access"
    Then a modal dialog named landing.request.title ("Request access", PRD AC 11.1) is open
    And the dialog is described by landing.request.intro
    And focus is on the email field labelled landing.request.email_label

  @happy
  Scenario: The dialog holds the fields, notice and actions in reading order
    Given the visitor has no session
    When the visitor opens the Request access dialog
    Then the dialog shows, in this order:
      | item                                                         |
      | landing.request.title and the close control                  |
      | landing.request.intro                                        |
      | landing.request.email_label and the email field              |
      | landing.request.note_label, the note field, landing.request.note_hint |
      | landing.request.privacy_notice with landing.request.privacy_link |
      | landing.request.submit and landing.request.cancel            |
    And landing.request.submit is the only filled button in view

  @happy
  Scenario Outline: Each close action closes the dialog and returns focus to Request access
    Given the visitor has no session
    And the visitor has the Request access dialog open
    When the visitor <close action>
    Then the dialog is closed
    And focus is on the "Request access" button

    Examples:
      | close action                                     |
      | presses Escape while focus is in the email field |
      | presses Escape while focus is in the note field  |
      | presses landing.request.cancel                   |
      | presses the close control (landing.request.close_label) |
      | clicks the backdrop outside the dialog panel     |

  @happy
  Scenario: Closing discards typed values without asking
    Given the visitor has no session
    And the visitor has the Request access dialog open
    And the visitor has typed "ada@example.com" in the email field and "Met you at DevFest" in the note field
    When the visitor presses Escape
    Then no confirmation is shown
    When the visitor presses "Request access" again
    Then the email field and the note field are empty

  @happy
  Scenario: Tab order inside the dialog
    Given the visitor has no session
    And the visitor has the Request access dialog open
    When the visitor presses Tab repeatedly from the email field
    Then focus visits these controls in order:
      | order | control                                  |
      | 1     | email field                              |
      | 2     | note field                               |
      | 3     | landing.request.privacy_link             |
      | 4     | landing.request.submit                   |
      | 5     | landing.request.cancel                   |
      | 6     | close control                            |
    And the honeypot field never receives focus

  @happy
  Scenario: Tab from the last control wraps to the email field
    Given the visitor has no session
    And the visitor has the Request access dialog open
    And focus is on the close control
    When the visitor presses Tab
    Then focus is on the email field

  @happy
  Scenario: Shift+Tab from the email field wraps to the close control
    Given the visitor has no session
    And the visitor has the Request access dialog open
    And focus is on the email field
    When the visitor presses Shift+Tab
    Then focus is on the close control

  @permission
  Scenario: The page behind the open dialog is inert
    Given the visitor has no session
    And the visitor has the Request access dialog open
    When the visitor clicks the header "Sign in" button behind the backdrop
    Then the browser still shows "/"
    And the dialog is closed
    And every element outside the dialog is unavailable to keyboard and assistive tech while the dialog is open

  @happy
  Scenario: The privacy link opens a new tab and keeps typed values
    Given the visitor has no session
    And the visitor has the Request access dialog open
    And the visitor has typed "ada@example.com" in the email field
    When the visitor activates landing.request.privacy_link
    Then "/privacy" opens in a new tab
    And the original tab still shows the dialog with "ada@example.com" in the email field
    And the link's accessible name ends with landing.request.privacy_link_new_tab

  @boundary
  Scenario Outline: The dialog fits small screens and high zoom by scrolling inside itself
    Given the visitor has no session
    And the viewport is <viewport>
    When the visitor opens the Request access dialog
    Then every dialog control can be reached by scrolling inside the dialog
    And the page has no horizontal scroll

    Examples:
      | viewport                 |
      | 320 by 640               |
      | 1280 by 800 at 400% zoom |
      | 740 by 360 (landscape)   |

  @happy
  Scenario Outline: The dialog panel is centred and fully inside the viewport
    Given the visitor has no session
    And the viewport is <viewport>
    When the visitor opens the Request access dialog and its entrance has finished
    Then the dialog panel is <placement>
    And every edge of the panel, including landing.request.submit and landing.request.cancel, is inside the viewport

    Examples:
      | viewport    | placement                                                     |
      | 1280 by 800 | centred horizontally and vertically within 1 px               |
      | 1024 by 768 | centred horizontally and vertically within 1 px               |
      | 640 by 800  | centred horizontally and vertically within 1 px               |
      | 375 by 812  | centred horizontally and anchored near the top of the viewport |
      | 360 by 640  | centred horizontally and anchored near the top of the viewport |

  @boundary
  Scenario: The dialog panel stays where it is when a toast appears
    Given the visitor has no session
    And the viewport is 1280 by 800
    And the visitor has had the Request access dialog open for 5 seconds
    And the next request gets no response
    When the visitor sends "ada@example.com"
    Then the dialog panel is still centred within 1 px
    And landing.request.submit has not moved

  # ── Lazy chunk loading ──────────────────────────────────────

  @happy
  Scenario: The dialog code is not requested on page load
    Given the visitor has no session
    When the visitor opens "/" and waits for the network to be idle without touching "Request access"
    Then the request-access dialog chunk has not been requested

  @happy
  Scenario Outline: Hover or focus on Request access starts loading the dialog chunk
    Given the visitor has no session
    And the visitor has opened "/" and LCP has occurred
    When the visitor <action> "Request access"
    Then the request-access dialog chunk is requested
    And the dialog stays closed

    Examples:
      | action       |
      | hovers over  |
      | tabs to      |

  @happy
  Scenario: The dialog frame opens within 300 ms while a slow chunk loads
    Given the visitor has no session
    And the AC 7.1 throttled mobile profile is active
    And the dialog chunk takes 1200 ms to load
    When the visitor presses "Request access"
    Then within 300 ms the dialog shows landing.request.title, the close control and a text-free skeleton body
    And the skeleton body reports itself busy
    And no spinner is shown

  @happy
  Scenario: The skeleton is replaced in place and focus moves to the email field
    Given the visitor has no session
    And the dialog chunk takes 1200 ms to load
    And the visitor has pressed "Request access"
    When the chunk finishes loading
    Then the skeleton is replaced by the form with no fade
    And focus is on the email field

  @sad
  Scenario: Focus stays where the visitor moved it if they acted before the chunk loaded
    Given the visitor has no session
    And the dialog chunk takes 1200 ms to load
    And the visitor has pressed "Request access"
    And the visitor has pressed Tab to move focus to the close control
    When the chunk finishes loading
    Then focus is still on the close control

  @sad
  Scenario: Escape closes the dialog while the chunk is still loading
    Given the visitor has no session
    And the dialog chunk takes 1200 ms to load
    And the visitor has pressed "Request access"
    When the visitor presses Escape before the chunk finishes
    Then the dialog is closed
    And focus is on the "Request access" button

  @sad
  Scenario: A chunk load failure shows a load-error toast with Try again
    Given the visitor has no session
    And every request for the dialog chunk fails
    When the visitor presses "Request access"
    Then the dialog keeps landing.request.title, the close control and a still skeleton body that no longer reports itself busy
    And the dialog toast shows landing.request.error_load with the action landing.request.retry ("Try again")
    And the dialog shows no email or note field
    And the dialog body holds no error panel

  @happy
  Scenario: Try again in the load-error toast loads the form
    Given the visitor has no session
    And the first request for the dialog chunk fails and later requests succeed
    And the visitor has pressed "Request access" and the dialog toast shows landing.request.error_load
    When the visitor presses landing.request.retry in the toast
    Then the toast is gone
    And the form replaces the skeleton in place with focus on the email field

  @sad
  Scenario: Closing the dialog after a chunk load failure removes the load-error toast
    Given the visitor has no session
    And every request for the dialog chunk fails
    And the visitor has pressed "Request access" and the dialog toast shows landing.request.error_load
    When the visitor presses Escape
    Then the dialog is closed
    And no toast is visible
    And focus is on the "Request access" button

  @sad
  Scenario: A chunk failure during the dialog entrance shows its toast once the dialog has settled
    Given the visitor has no session
    And reduced motion is not requested
    And every request for the dialog chunk fails within 50 ms
    When the visitor presses "Request access"
    Then the dialog toast with landing.request.error_load appears after the 200 ms dialog entrance ends
    And the toast sits at the bottom centre of the viewport

  @boundary
  Scenario: The dialog chunk stays within 15 KB gzipped
    When the production bundle report is generated
    Then the request-access dialog chunk is at most 15 KB gzipped, excluding the shared runtime and the existing dialog primitive
    And it counts toward neither the 50 KB landing route budget nor the 400 KB first-load transfer

  # ── Email validation ────────────────────────────────────────

  @validation
  Scenario: Submitting with no email shows the required error and sends nothing
    Given the visitor has no session
    And the visitor has the Request access dialog open
    When the visitor presses landing.request.submit with the email field empty
    Then the email field shows landing.request.email_error_required
    And the email field is marked invalid
    And focus is on the email field
    And no request reaches the server
    And no toast is visible

  @validation
  Scenario: Leaving an untouched empty email field shows no error
    Given the visitor has no session
    And the visitor has the Request access dialog open
    When the visitor tabs from the empty email field to the note field
    Then the email field shows no error

  @validation
  Scenario Outline: A malformed email shows the format error on blur and sends nothing on submit
    Given the visitor has no session
    And the visitor has the Request access dialog open
    When the visitor types <email> in the email field and tabs away
    Then the email field shows landing.request.email_error_format ("Enter an email like name@example.com", PRD AC 11.7)
    And the email field is marked invalid
    When the visitor presses landing.request.submit
    Then no request reaches the server
    And focus is on the email field

    Examples:
      | email                                   |
      | "name@gmail"                            |
      | "namegmail.com"                         |
      | "name@"                                 |
      | "@example.com"                          |
      | "name@@example.com"                     |
      | "ada lovelace@example.com"              |
      | "ada@example.com, bob@example.com"      |
      | "ada@example.com; bob@example.com"      |
      | "<ada@example.com>"                     |
      | "\"Ada\" <ada@example.com>"             |
      | "\"ada\"@example.com"                   |

  @validation
  Scenario: The format error clears on the next valid input
    Given the visitor has no session
    And the visitor has the Request access dialog open
    And the email field shows landing.request.email_error_format for "ada@example"
    When the visitor types ".com" at the end of the email field
    Then the email field shows no error
    And the email field is no longer marked invalid

  @boundary
  Scenario: An email of exactly 254 characters is accepted
    Given the visitor has no session
    And the visitor has had the Request access dialog open for 5 seconds
    When the visitor sends an email of 254 characters: 64 "a" characters, "@", then a 189-character domain ending in ".example.com"
    Then the dialog shows the success state
    And the store holds 1 request with that 254-character email

  @validation
  Scenario: An email of 255 characters shows the too-long error
    Given the visitor has no session
    And the visitor has the Request access dialog open
    When the visitor types an email of 255 characters ending in "@example.com" and tabs away
    Then the email field shows landing.request.email_error_too_long
    And pressing landing.request.submit sends no request

  @boundary
  Scenario Outline: Leading and trailing whitespace around the email is trimmed on both sides
    Given the visitor has no session
    And the visitor has had the Request access dialog open for 5 seconds
    When the visitor enters <raw email> in the email field and presses landing.request.submit
    Then the dialog shows the success state
    And the store holds 1 request with email "ada@example.com"

    Examples:
      | raw email                                     |
      | "  ada@example.com  "                         |
      | "\tada@example.com\t"                         |
      | "ada@example.com\u00A0" (trailing NBSP)       |
      | "\u200Bada@example.com\u200B" (zero-width space) |
      | "\uFEFFada@example.com" (leading BOM)         |

  @boundary
  Scenario: A 254-character email padded with spaces to 260 characters is accepted after trimming
    Given the visitor has no session
    And the visitor has had the Request access dialog open for 5 seconds
    When the visitor sends a 254-character email with 3 spaces before and 3 after
    Then the dialog shows the success state

  @validation
  Scenario Outline: The server repeats every email check when the client is bypassed
    Given a script sends a request directly with Origin "https://eve.example" and email <email>
    Then the endpoint rejects it with field code "<code>"
    And the response body does not contain the submitted email
    And the store and the outbox stay empty

    Examples:
      | email                          | code           |
      | (field missing)                | email.required |
      | ""                             | email.required |
      | "   "                          | email.required |
      | "name@gmail"                   | email.format   |
      | "\"Ada\" <ada@example.com>"    | email.format   |
      | 255 characters ending "@example.com" | email.too_long |

  @validation
  Scenario: A 400 with field codes maps to inline errors and focuses the first invalid field
    Given the visitor has no session
    And the visitor has had the Request access dialog open for 5 seconds
    And the server will reject the next request with field codes "email.format" and "note.too_long"
    When the visitor sends "ada@example.com" with a 10-character note
    Then the email field shows landing.request.email_error_format
    And the note field shows landing.request.note_error_too_long
    And focus is on the email field
    And no toast is visible

  @validation
  Scenario Outline: The server rejects a malformed body
    Given a script sends a request directly with Origin "https://eve.example" and <body>
    Then the endpoint rejects it as invalid with a field-level error code
    And the response body does not echo any submitted value
    And the store and the outbox stay empty

    Examples:
      | body                                                         |
      | a valid request plus an unknown field "phone": "08031234567" |
      | the email as the number 12345                                |
      | the note as the list ["hi"]                                  |
      | a total size of 4097 bytes                                   |
      | a body that is not valid JSON                                |

  @boundary
  Scenario: A body of exactly 4096 bytes is accepted
    Given a script sends a valid request directly whose note of 500 characters is written with JSON escape sequences so the body is exactly 4096 bytes
    Then the endpoint accepts it
    And the store holds 1 request

  # ── Note length ─────────────────────────────────────────────

  @boundary
  Scenario: An empty note is accepted
    Given the visitor has no session
    And the visitor has had the Request access dialog open for 5 seconds
    When the visitor sends "ada@example.com" with the note field empty
    Then the dialog shows the success state
    And the store holds 1 request with an empty note

  @boundary
  Scenario: A whitespace-only note is stored as empty
    Given the visitor has no session
    And the visitor has had the Request access dialog open for 5 seconds
    When the visitor sends "ada@example.com" with the note "   \n\n  "
    Then the store holds 1 request with an empty note

  @boundary
  Scenario Outline: The remaining count appears from 400 characters
    Given the visitor has no session
    And the visitor has the Request access dialog open
    When the visitor types <length> characters in the note field
    Then the note field shows <helper>

    Examples:
      | length | helper                                                |
      | 399    | landing.request.note_hint and no count                |
      | 400    | landing.request.note_counter with count 100           |
      | 499    | landing.request.note_counter with count 1 (one form)  |
      | 500    | landing.request.note_counter with count 0             |
      | 501    | landing.request.note_counter_over with count 1, in the destructive colour |

  @boundary
  Scenario: A 500-character note is accepted
    Given the visitor has no session
    And the visitor has had the Request access dialog open for 5 seconds
    When the visitor sends "ada@example.com" with a note of 500 "x" characters
    Then the dialog shows the success state
    And the store holds 1 request with a 500-character note

  @validation
  Scenario: A 501-character note blocks the submit
    Given the visitor has no session
    And the visitor has the Request access dialog open
    And the visitor has typed "ada@example.com" and a note of 501 "x" characters
    When the visitor presses landing.request.submit
    Then the note field shows landing.request.note_error_too_long ("Keep the note under 500 characters", PRD AC 11.7)
    And the note field is marked invalid
    And focus is on the note field
    And no request reaches the server
    And landing.request.submit stays enabled

  @boundary
  Scenario: 500 characters plus surrounding whitespace is accepted after trimming
    Given the visitor has no session
    And the visitor has had the Request access dialog open for 5 seconds
    When the visitor sends a note of 2 spaces, 500 "x" characters and 2 line breaks
    Then the dialog shows the success state
    And the store holds a 500-character note

  @boundary
  Scenario Outline: Multibyte notes are counted in code points on both sides
    Given the visitor has no session
    And the visitor has had the Request access dialog open for 5 seconds
    When the visitor types a note of <count> "<char>" characters
    Then the client counter shows <counter>
    And sending gives <outcome>

    Examples:
      | char              | count | counter                               | outcome                                  |
      | é (U+00E9)        | 500   | landing.request.note_counter count 0  | the success state                        |
      | é (U+00E9)        | 501   | landing.request.note_counter_over count 1 | landing.request.note_error_too_long, nothing sent |
      | 中                | 500   | landing.request.note_counter count 0  | the success state                        |
      | 😀 (U+1F600)      | 500   | landing.request.note_counter count 0  | the success state                        |
      | 😀 (U+1F600)      | 501   | landing.request.note_counter_over count 1 | landing.request.note_error_too_long, nothing sent |

  @validation
  Scenario: The server rejects a 501-code-point emoji note sent directly
    Given a script sends a valid request directly with a note of 501 "😀" characters
    Then the endpoint rejects it with field code "note.too_long"
    And the response body does not contain the note
    And the store stays empty

  @boundary
  Scenario: Line breaks count as one character each
    Given the visitor has no session
    And the visitor has had the Request access dialog open for 5 seconds
    When the visitor sends a note of 250 "x", 1 line break and 249 "y"
    Then the client counter showed landing.request.note_counter with count 0
    And the store holds a 500-character note with its line break kept

  @validation
  Scenario: The server strips control characters except line breaks
    Given a script sends a valid request directly with the note "Hi\u0007 there\u001B[31m\nThanks\u0000"
    Then the endpoint accepts it
    And the stored note is "Hi there[31m\nThanks"

  @validation
  Scenario: Markup in the note is shown as plain text in the Operator email
    Given the visitor has no session
    And the visitor has had the Request access dialog open for 5 seconds
    When the visitor sends "ada@example.com" with the note "<b>hi</b><script>alert(1)</script>"
    And the sender delivers the outbox
    Then the Operator email is plain text
    And its body contains the literal text "<b>hi</b><script>alert(1)</script>"

  # ── Honeypot ────────────────────────────────────────────────

  @abuse
  Scenario: A filled honeypot gets a fake success and nothing is stored or sent
    Given the visitor has no session
    And the visitor has had the Request access dialog open for 5 seconds
    When a bot fills the honeypot with "x" and sends "bot@example.com"
    Then the dialog shows the success state
    And the store and the outbox stay empty
    And the mail capture receives no message

  @abuse
  Scenario: The honeypot is hidden from people, keyboards and assistive tech
    Given the visitor has no session
    When the visitor opens the Request access dialog
    Then the honeypot field is positioned off screen, not hidden with display none
    And its wrapper is hidden from assistive tech
    And it is removed from the tab order
    And it has autocomplete turned off

  @abuse
  Scenario: The honeypot name and label avoid autofill words
    When the dialog markup is inspected
    Then the honeypot field's name and landing.request.honeypot_label contain none of "email", "name", "company", "url", "website" or "phone"

  @manual
  Scenario: Browser autofill leaves the honeypot empty
    Given Chrome has a saved address profile with name, email, company, phone and website
    When the tester opens the Request access dialog and accepts autofill on the email field
    Then the honeypot field is still empty
    And sending gives a real request in the store

  @abuse
  Scenario: Honeypot submissions count toward the per-IP limit
    Given 3 honeypot submissions came from 203.0.113.7 in the last 20 minutes
    When a valid request arrives from 203.0.113.7
    Then the endpoint rejects it as rate limited for this network
    And the store stays empty

  # ── Minimum fill time ───────────────────────────────────────

  @abuse
  Scenario: A submission under 3 seconds after opening gets a fake success
    Given the visitor has no session
    And the visitor opened the Request access dialog 2.9 seconds ago
    When the visitor sends "ada@example.com"
    Then the dialog shows the success state
    And the store and the outbox stay empty
    And the mail capture receives no message

  @boundary
  Scenario: A submission exactly 3 seconds after opening is accepted
    Given the visitor has no session
    And the visitor opened the Request access dialog 3.0 seconds ago
    When the visitor sends "ada@example.com"
    Then the store holds 1 request

  @abuse
  Scenario: A client-reported elapsed time alone does not pass the fill-time check
    Given a script sends a valid-looking request directly that claims 30 seconds elapsed but carries no server-issued fill-time proof
    Then the response is identical to a real success
    And the store stays empty

  @abuse
  Scenario: A fill-time proof issued less than 3 seconds before the submit gets a fake success
    Given a script fetches a fresh fill-time proof and sends a request with it 1 second later, claiming 30 seconds elapsed
    Then the response is identical to a real success
    And the store stays empty

  @abuse
  Scenario: Too-fast submissions count toward the per-IP limit
    Given 3 submissions under 3 seconds came from 203.0.113.7 in the last 20 minutes
    When a valid request arrives from 203.0.113.7
    Then the endpoint rejects it as rate limited for this network

  # ── Rate limits ─────────────────────────────────────────────

  @boundary
  Scenario: The 3rd request in an hour from one IP is accepted
    Given 2 requests from 203.0.113.7 were accepted at 10:00 and 10:20 UTC
    When a valid request with email "cy@example.com" arrives from 203.0.113.7 at 10:40 UTC
    Then the endpoint accepts it
    And the store holds 3 requests

  @abuse
  Scenario: The 4th request in an hour from one IP is refused with the network message
    Given the visitor has no session
    And 3 requests from 203.0.113.7 were accepted at 10:00, 10:20 and 10:40 UTC
    And the visitor at 203.0.113.7 has had the Request access dialog open for 5 seconds
    When the visitor sends "dee@example.com" with the note "Hello" at 10:50 UTC
    Then the dialog toast shows landing.request.error_rate_ip ("Too many requests from this network. Try again later.", PRD AC 11.8) in the warning tone
    And the toast has no landing.request.retry action
    And the email field still holds "dee@example.com" and the note field still holds "Hello"
    And the store still holds 3 requests

  @abuse
  Scenario: A per-IP refusal tells the client when to retry
    Given 3 requests from 203.0.113.7 were accepted at 10:00, 10:20 and 10:40 UTC
    When a valid request arrives from 203.0.113.7 at 10:50 UTC
    Then the endpoint rejects it as rate limited for this network with machine code "rate_limited_ip"
    And the response says to retry after 600 seconds

  @boundary
  Scenario: The hourly window is rolling
    Given 3 requests from 203.0.113.7 were accepted at 10:00, 10:20 and 10:40 UTC
    When a valid request arrives from 203.0.113.7 at 11:00:01 UTC
    Then the endpoint accepts it

  @boundary
  Scenario: The 10th request in a day from one IP is accepted
    Given 9 requests from 203.0.113.7 were accepted over the last 23 hours, never more than 2 in any hour
    When a valid request arrives from 203.0.113.7
    Then the endpoint accepts it

  @abuse
  Scenario: The 11th request in a day from one IP is refused with the network message
    Given the visitor has no session
    And 10 requests from 203.0.113.7 were accepted over the last 23 hours, never more than 2 in any hour
    And the visitor at 203.0.113.7 has had the Request access dialog open for 5 seconds
    When the visitor sends "eve.fan@example.com"
    Then the dialog toast shows landing.request.error_rate_ip in the warning tone
    And the toast has no landing.request.retry action
    And the store still holds 10 requests

  @boundary
  Scenario: The daily per-IP window is rolling
    Given 10 requests from 203.0.113.7 were accepted, the first at 09:00 UTC yesterday
    When a valid request arrives from 203.0.113.7 at 09:00:01 UTC today
    Then the endpoint accepts it

  @abuse
  Scenario: A forged client-IP header does not reset the per-IP limit
    Given 3 requests from 203.0.113.7 were accepted in the last 30 minutes
    When a valid request arrives from 203.0.113.7 carrying a visitor-added client-IP header of "198.51.100.9"
    Then the endpoint rejects it as rate limited for this network

  @boundary
  Scenario: The 50th request of the UTC day is accepted
    Given 49 requests from 49 different IPs were accepted today
    When a valid request arrives from 198.51.100.50
    Then the endpoint accepts it

  @abuse
  Scenario: The 51st request of the UTC day is refused with the daily message
    Given the visitor has no session
    And 50 requests from 50 different IPs were accepted today
    And the visitor at 198.51.100.51, who has sent nothing today, has had the Request access dialog open for 5 seconds
    When the visitor sends "late@example.com"
    Then the dialog toast shows landing.request.error_rate_global ("Eve can't take more requests today. Try again tomorrow.", PRD AC 11.9) in the warning tone
    And the toast has no landing.request.retry action
    And the email field still holds "late@example.com"
    And the store still holds 50 requests

  @abuse
  Scenario: The global refusal carries its own machine code
    Given 50 requests were accepted today
    When a valid request arrives from an IP that has sent nothing today
    Then the endpoint rejects it as rate limited with machine code "rate_limited_global"
    And the response says to retry at 00:00 UTC

  @validation
  Scenario: The per-IP and daily messages are different strings
    Then the copy for landing.request.error_rate_ip differs from landing.request.error_rate_global

  @boundary
  Scenario: The global cap resets at 00:00 UTC
    Given 50 requests were accepted on 2026-10-21 UTC
    When a valid request arrives at 2026-10-22 00:00:01 UTC
    Then the endpoint accepts it

  @abuse
  Scenario: Reaching the global cap sends the Operator one alert email that day
    Given 50 requests were accepted today
    When 40 more valid requests arrive from different IPs today
    And the sender delivers the outbox
    Then the mail capture holds exactly 1 global-cap alert email to "operator@eve.example" for today

  @concurrent
  Scenario: Two requests racing for the 50th global slot accept only one
    Given 49 requests were accepted today
    When 2 valid requests from different IPs arrive at the same instant
    Then exactly 1 is accepted
    And the other is rejected with machine code "rate_limited_global"
    And the store holds 50 requests for today

  # ── Origin, content type and session ────────────────────────

  @abuse
  Scenario Outline: A request with a missing or wrong Origin is refused
    Given a script sends a valid request directly with Origin <origin>
    Then the endpoint rejects it as forbidden
    And the store and the outbox stay empty

    Examples:
      | origin                                |
      | (header missing)                      |
      | "null"                                |
      | "https://evil.example"                |
      | "https://eve.example.evil.example"    |
      | "http://eve.example"                  |
      | "https://eve.example:8443"            |

  @abuse
  Scenario Outline: A request that is not JSON is refused
    Given a script sends ada@example.com directly with Origin "https://eve.example" and content type "<content type>"
    Then the endpoint rejects it
    And the store and the outbox stay empty

    Examples:
      | content type                      |
      | application/x-www-form-urlencoded |
      | multipart/form-data               |
      | text/plain                        |
      | (header missing)                  |

  @abuse
  Scenario: A cross-site page cannot send a request from a browser
    Given a page at "https://evil.example" runs a script that sends a JSON request to the endpoint
    When the browser checks the request
    Then the browser blocks it because the endpoint grants no cross-origin access
    And the store stays empty

  @sad
  Scenario: A server refusal other than validation or rate limit shows the rejected toast
    Given the visitor has no session
    And the visitor has had the Request access dialog open for 5 seconds
    And the server will refuse the next request as forbidden
    When the visitor sends "ada@example.com"
    Then the dialog toast shows landing.request.error_rejected in the destructive tone
    And the toast has no landing.request.retry action
    And the email field still holds "ada@example.com"

  @permission
  Scenario: A visitor with no cookies can send a request
    Given the visitor's browser holds no cookies
    And the visitor has had the Request access dialog open for 5 seconds
    When the visitor sends "ada@example.com"
    Then the dialog shows the success state
    And the response sets no cookie

  @permission
  Scenario: A signed-in Candidate on /about can send a request the same way
    Given the visitor has a valid session
    And the visitor has opened "/about"
    And the visitor has had the Request access dialog open for 5 seconds
    When the visitor sends "friend@example.com"
    Then the dialog shows the success state
    And the stored request is not linked to the Candidate's account

  @permission
  Scenario: The endpoint needs no CSRF token
    Given a script sends a valid request directly with Origin "https://eve.example" and no CSRF token and no cookie
    Then the endpoint accepts it

  @permission
  Scenario: Other state-changing routes still require the CSRF token
    Given the visitor has a valid session
    When the visitor's browser sends a dashboard settings change with Origin "https://eve.example" and no CSRF token
    Then the change is refused

  # ── Submit, success and network failure ─────────────────────

  @happy
  Scenario: A valid request shows the success state and moves focus to Close
    Given the visitor has no session
    And the visitor has had the Request access dialog open for 5 seconds
    When the visitor sends "ada@example.com" with the note "Met you at DevFest Lagos"
    Then the form is replaced in place by landing.request.success_heading and landing.request.success_body
    And focus is on landing.request.success_close
    And the dialog is now described by landing.request.success_body

  @happy
  Scenario: Closing the success state returns focus to Request access
    Given the visitor has no session
    And the dialog shows the success state
    When the visitor presses landing.request.success_close
    Then the dialog is closed
    And focus is on the "Request access" button

  @happy
  Scenario: Reopening after success shows a fresh empty form
    Given the visitor has no session
    And the visitor sent a request and closed the success state
    When the visitor presses "Request access"
    Then the dialog shows the empty form with focus on the email field

  @happy
  Scenario: The submit button shows progress and ignores a second press
    Given the visitor has no session
    And the visitor has had the Request access dialog open for 5 seconds
    And the server takes 2 seconds to answer
    When the visitor presses landing.request.submit twice within 500 ms with "ada@example.com"
    Then landing.request.submit shows the spinner and landing.request.submit_pending and is disabled until the answer
    And the email and note fields are read-only but keep their values readable
    And exactly 1 request reaches the server

  @happy
  Scenario: An accepted request is stored with an outbox row in one step
    Given the visitor has no session
    And the visitor has had the Request access dialog open for 5 seconds
    When the visitor sends "ada@example.com" with the note "Hi"
    Then the store holds 1 request with email "ada@example.com", note "Hi", its received time and delivery status "waiting"
    And the outbox holds 1 row of kind "access_request" for that request

  @sad
  Scenario: A failure while writing the outbox row stores nothing
    Given writing the outbox row will fail
    When a valid request arrives
    Then the store and the outbox stay empty
    And the endpoint answers with a server error

  @happy
  Scenario: The response does not wait for the mail server
    Given the mail server takes 30 seconds to accept a message
    When a valid request arrives
    Then the endpoint answers within 2 seconds

  @happy
  Scenario: The Operator email goes to the Operator with Reply-To set to the visitor
    Given the visitor has no session
    And the clock reads 2026-10-21 09:15 UTC
    And the visitor has had the Request access dialog open for 5 seconds
    When the visitor sends "ada@example.com" with the note "Met you at DevFest Lagos"
    And the sender delivers the outbox
    Then the mail capture holds 1 message
    And it is addressed only to "operator@eve.example"
    And its subject is "Eve access request from ada@example.com"
    And its Reply-To is "ada@example.com"

  @happy
  Scenario: The Operator email body holds the email, note and WAT time only
    Given the clock reads 2026-10-21 09:15 UTC
    And a valid request from "ada@example.com" with the note "Met you at DevFest Lagos" was accepted from 203.0.113.7
    When the sender delivers the outbox
    Then the Operator email body contains "ada@example.com", "Met you at DevFest Lagos" and "10:15 WAT"
    And it contains no IP address
    And it contains no link that signs anyone in

  @happy
  Scenario: The sender retries a failed delivery on the slice 6 schedule and stops after 5 attempts
    Given a valid request was accepted at 10:00 UTC
    And every delivery attempt to the mail server fails
    When the sender runs until 12:00 UTC
    Then it attempted delivery at 10:00, 10:01, 10:06, 10:21 and 11:21 UTC
    And the outbox row is marked failed
    And it is never attempted again

  @sad
  Scenario Outline: A network failure, timeout or server error keeps the values and offers Try again in a toast
    Given the visitor has no session
    And the visitor has had the Request access dialog open for 5 seconds
    And the next request <failure>
    When the visitor sends "ada@example.com" with the note "Hello"
    Then the dialog toast shows landing.request.error_network with the action landing.request.retry ("Try again")
    And the email field still holds "ada@example.com" and the note field still holds "Hello"
    And focus is on landing.request.submit
    And the dialog body holds no error panel

    Examples:
      | failure                         |
      | gets no response                |
      | gets no answer within 15 seconds |
      | gets a server error             |

  @happy
  Scenario: Try again in the network toast resends the same values
    Given the visitor has no session
    And the dialog toast shows landing.request.error_network after sending "ada@example.com" with the note "Hello"
    And the server now answers normally
    When the visitor presses landing.request.retry in the toast
    Then the toast is gone
    And the server receives email "ada@example.com" and note "Hello"
    And the dialog shows the success state with focus on landing.request.success_close

  @sad
  Scenario: Closing while a request is in flight lets it finish without showing the outcome
    Given the visitor has no session
    And the server takes 3 seconds to answer
    And the visitor has pressed landing.request.submit with "ada@example.com"
    When the visitor presses Escape before the answer arrives
    Then the dialog is closed and stays closed
    And the store holds 1 request once the answer arrives
    And reopening the dialog shows a fresh empty form

  @sad
  Scenario: A failure that arrives after the dialog closed shows no toast
    Given the visitor has no session
    And the next request gets a server error after 3 seconds
    And the visitor has pressed landing.request.submit with "ada@example.com"
    When the visitor presses Escape before the answer arrives
    And the server error arrives
    Then no toast is visible on the page
    And no live region announces landing.request.error_network

  # ── Dialog toasts (design-spec r3 Toasts) ───────────────────

  @happy
  Scenario Outline: A send-failure toast stays until the visitor closes it
    Given the visitor has no session
    And the visitor has had the Request access dialog open for 5 seconds
    And the next request <failure>
    And the visitor has sent "ada@example.com" and the dialog toast shows <text>
    When 60 seconds pass with the pointer away from the toast and the page hidden for 10 of them
    Then the dialog toast still shows <text>
    When the visitor presses the toast's close control, named app.toast.close_label
    Then no toast is visible
    And the dialog still shows the form with "ada@example.com" in the email field

    Examples:
      | failure                                 | text                              |
      | gets no response                        | landing.request.error_network     |
      | is refused by the per-IP limit          | landing.request.error_rate_ip     |
      | is refused by the global daily cap      | landing.request.error_rate_global |
      | is refused as forbidden                 | landing.request.error_rejected    |

  @happy
  Scenario: The load-error toast stays until the visitor acts on it
    Given the visitor has no session
    And every request for the dialog chunk fails
    And the visitor has pressed "Request access" and the dialog toast shows landing.request.error_load
    When 60 seconds pass
    Then the dialog toast still shows landing.request.error_load

  @happy
  Scenario Outline: The dialog toast sits at the bottom centre of the viewport, outside the dialog panel
    Given the visitor has no session
    And the viewport is <viewport>
    And the visitor has had the Request access dialog open for 5 seconds
    And the next request gets no response
    When the visitor sends "ada@example.com"
    Then the dialog toast is horizontally centred in the viewport and <width>
    And its bottom edge is <offset> above the bottom of the viewport
    And the toast does not overlap the dialog panel or landing.request.submit

    Examples:
      | viewport    | width                                  | offset                       |
      | 375 by 812  | is the viewport width less 32 px       | 16 px plus the safe area     |
      | 1280 by 800 | is 356 px wide                         | 24 px                        |

  @boundary
  Scenario: The longest error toast wraps without truncation and leaves Send request visible on a small screen
    Given the visitor has no session
    And the viewport is 320 by 640
    And the visitor has had the Request access dialog open for 5 seconds
    And the server will refuse the next request as forbidden
    When the visitor sends "ada@example.com"
    Then the dialog toast shows the full text of landing.request.error_rejected with no ellipsis
    And landing.request.submit is fully visible above the toast, reachable by scrolling inside the dialog if needed

  @happy
  Scenario Outline: Try again appears only for network and load errors
    Given the visitor has no session
    And <setup>
    When the dialog toast shows <text>
    Then the toast <action presence> the action landing.request.retry
    And the toast has its close control

    Examples:
      | setup                                                           | text                              | action presence |
      | the visitor has sent a request that got no response             | landing.request.error_network     | has             |
      | the visitor has sent a request that got a server error          | landing.request.error_network     | has             |
      | the dialog chunk failed to load                                 | landing.request.error_load        | has             |
      | the visitor has sent a request refused by the per-IP limit      | landing.request.error_rate_ip     | lacks           |
      | the visitor has sent a request refused by the global daily cap  | landing.request.error_rate_global | lacks           |
      | the visitor has sent a request refused as forbidden             | landing.request.error_rejected    | lacks           |

  @duplicate
  Scenario Outline: A second failure replaces the first toast instead of stacking
    Given the visitor has no session
    And the visitor has had the Request access dialog open for 5 seconds
    And the dialog toast shows <first> after sending "ada@example.com"
    And the next request <second failure>
    When the visitor presses landing.request.submit again
    Then exactly 1 toast is visible
    And it shows <second>

    Examples:
      | first                         | second failure                     | second                            |
      | landing.request.error_network | gets no response                   | landing.request.error_network     |
      | landing.request.error_network | is refused by the per-IP limit     | landing.request.error_rate_ip     |
      | landing.request.error_rate_ip | is refused by the global daily cap | landing.request.error_rate_global |

  @happy
  Scenario: Pressing Send request again removes the open toast while the request is pending
    Given the visitor has no session
    And the server takes 2 seconds to answer
    And the dialog toast shows landing.request.error_network after sending "ada@example.com"
    When the visitor presses landing.request.submit
    Then no toast is visible while landing.request.submit shows landing.request.submit_pending

  @duplicate
  Scenario: Three network failures in a row never show more than one toast
    Given the visitor has no session
    And the visitor has had the Request access dialog open for 5 seconds
    And every request gets no response
    When the visitor sends "ada@example.com" and then presses landing.request.retry in the toast twice
    Then exactly 3 requests reach the network
    And at no point is more than 1 toast visible

  @happy
  Scenario Outline: Closing the dialog removes its toast in the same frame
    Given the visitor has no session
    And the visitor has had the Request access dialog open for 5 seconds
    And the dialog toast shows landing.request.error_network after sending "ada@example.com"
    When the visitor <close action>
    Then the dialog and the toast are gone together
    And focus is on the "Request access" button
    When the visitor presses "Request access" again
    Then no toast is visible

    Examples:
      | close action                                            |
      | presses Escape while focus is in the email field        |
      | presses Escape while focus is on the toast's Try again  |
      | presses landing.request.cancel                          |
      | presses the close control (landing.request.close_label) |
      | clicks the backdrop outside the dialog panel            |

  @happy
  Scenario: A send failure leaves focus on Send request, not on the toast
    Given the visitor has no session
    And the visitor has had the Request access dialog open for 5 seconds
    And the next request gets no response
    When the visitor sends "ada@example.com" with the keyboard
    Then focus is on landing.request.submit
    And the dialog toast shows landing.request.error_network

  @happy
  Scenario: Keyboard users reach the toast's action and close control inside the dialog
    Given the visitor has no session
    And the dialog toast shows landing.request.error_network after sending "ada@example.com"
    And focus is on landing.request.submit
    When the visitor presses Tab repeatedly
    Then focus visits these controls in order:
      | order | control                                      |
      | 1     | landing.request.cancel                       |
      | 2     | close control                                |
      | 3     | the toast's landing.request.retry action     |
      | 4     | the toast's close control (app.toast.close_label) |
      | 5     | email field                                  |
    And every focused toast control shows the focus ring

  @happy
  Scenario: Shift+Tab from the email field reaches the toast's close control
    Given the visitor has no session
    And the dialog toast shows landing.request.error_rate_ip after sending "ada@example.com"
    And focus is on the email field
    When the visitor presses Shift+Tab
    Then focus is on the toast's close control

  @happy
  Scenario: Closing the toast with the keyboard returns focus to Send request
    Given the visitor has no session
    And the dialog toast shows landing.request.error_network after sending "ada@example.com"
    And focus is on the toast's close control
    When the visitor presses Enter
    Then no toast is visible
    And focus is on landing.request.submit
    And the dialog is still open

  @happy
  Scenario: Try again from the keyboard moves focus to Send request while it resends
    Given the visitor has no session
    And the server takes 2 seconds to answer
    And the dialog toast shows landing.request.error_network after sending "ada@example.com"
    And focus is on the toast's landing.request.retry action
    When the visitor presses Enter
    Then no toast is visible
    And focus is on landing.request.submit, which shows landing.request.submit_pending

  @permission
  Scenario: The toast hotkey does not take focus out of the dialog
    Given the visitor has no session
    And the dialog toast shows landing.request.error_network after sending "ada@example.com"
    And focus is on the email field
    When the visitor presses Alt+T
    Then focus is still inside the dialog
    And every element outside the dialog stays unavailable to keyboard and assistive tech

  @happy
  Scenario: The dialog toast region is polite and named
    Given the visitor has no session
    When the visitor opens the Request access dialog
    Then the dialog holds one toast region named by landing.request.toast_region_label
    And that region announces politely, never assertively
    And it is the last item in the dialog's reading order

  @boundary
  Scenario Outline: Error toasts use the tone edge and tone icon on a neutral surface
    Given the visitor has no session
    And the visitor's system theme is "<theme>"
    When the dialog toast shows <text>
    Then the toast surface is the popover surface with foreground text, not filled with a status colour
    And its leading edge and icon use the <tone> tone

    Examples:
      | theme | text                              | tone        |
      | light | landing.request.error_network     | destructive |
      | dark  | landing.request.error_network     | destructive |
      | light | landing.request.error_rate_global | warning     |
      | dark  | landing.request.error_rate_global | warning     |

  @happy
  Scenario: Reduced motion shows and hides the dialog toast without movement
    Given the visitor has no session
    And reduced motion is requested
    And the next request gets no response
    When the visitor sends "ada@example.com" and then closes the toast
    Then the toast appears and disappears with no transform change, by opacity alone within 100 ms

  @happy
  Scenario: The dialog toast enters in 200 ms and exits in 150 ms using transform and opacity only
    Given the visitor has no session
    And reduced motion is not requested
    And the next request gets no response
    When the visitor sends "ada@example.com" and then closes the toast
    Then the toast enters in 200 ms and exits in 150 ms
    And the toast animations change only the transform and opacity properties

  # ── Fake success is indistinguishable ───────────────────────

  @abuse
  Scenario Outline: Every silent outcome returns the same answer as a real success
    Given a reference real success response has been recorded
    When a request arrives that is <silent case>
    Then the response status, headers that vary by outcome, and body are identical to the reference
    And the dialog shows the same success state

    Examples:
      | silent case                                         |
      | a honeypot submission                               |
      | sent 1 second after the dialog opened               |
      | a second request from the same email within 24 hours |
      | accepted while the mailer is unconfigured           |

  # ── Coalescing ──────────────────────────────────────────────

  @happy
  Scenario: A second request from the same email before the first email is sent joins it
    Given the sender is paused
    And a request from "ada@example.com" with the note "First note" was accepted at 10:00 UTC
    When a request from " ADA@Example.com " with the note "Second note" is accepted at 10:30 UTC from 198.51.100.9
    And the sender resumes and delivers the outbox
    Then the mail capture holds exactly 1 Operator email for "ada@example.com"
    And its body lists "First note" then "Second note"
    And its body shows the request count 2
    And the store holds 2 requests

  @happy
  Scenario: A repeat after the email was sent is stored and sends nothing new
    Given a request from "ada@example.com" was accepted at 10:00 UTC and its Operator email was sent at 10:01 UTC
    When a request from "ada@example.com" is accepted at 18:00 UTC
    And the sender delivers the outbox
    Then the mail capture still holds exactly 1 Operator email for "ada@example.com"
    And the store holds 2 requests

  @boundary
  Scenario: A request 24 hours after the first sends a new email
    Given a request from "ada@example.com" was accepted at 10:00 UTC yesterday and its Operator email was sent
    When a request from "ada@example.com" is accepted at 10:00:01 UTC today
    And the sender delivers the outbox
    Then the mail capture holds 2 Operator emails for "ada@example.com"

  @boundary
  Scenario: A coalesced email holds at most 5 notes
    Given the sender is paused
    And 6 requests from "ada@example.com" with notes "n1" to "n6" were accepted within 2 hours from 6 different IPs
    When the sender resumes and delivers the outbox
    Then the mail capture holds exactly 1 Operator email for "ada@example.com"
    And its body lists "n1", "n2", "n3", "n4" and "n5" in order
    And its body shows the request count 6
    And the store holds 6 requests

  @happy
  Scenario: Requests from different emails are not coalesced
    Given the sender is paused
    And requests from "ada@example.com" and "bola@example.com" were accepted 5 minutes apart
    When the sender resumes and delivers the outbox
    Then the mail capture holds 2 Operator emails

  @concurrent
  Scenario: Two simultaneous requests from the same email produce one Operator email
    Given the sender is paused
    When 2 valid requests from "ada@example.com" arrive at the same instant from different IPs
    And the sender resumes and delivers the outbox
    Then the mail capture holds exactly 1 Operator email for "ada@example.com"
    And the store holds 2 requests

  # ── Mailer unconfigured ─────────────────────────────────────

  @sad
  Scenario: With the mailer unconfigured the request is stored and the visitor sees success
    Given the visitor has no session
    And the server mailer is unconfigured
    And the visitor has had the Request access dialog open for 5 seconds
    When the visitor sends "ada@example.com"
    Then the dialog shows the success state
    And the store holds 1 request
    And its outbox row is waiting
    And the mail capture receives no message

  @sad
  Scenario: Signed-in sessions see the waiting-requests alert with the count
    Given the server mailer is unconfigured
    And 2 access requests are waiting in the outbox
    And the visitor has a valid session
    When the visitor opens "/dashboard"
    Then the dashboard shows the alert "Access requests are waiting because email isn't set up." (PRD AC 11.16) with the waiting count 2

  @permission
  Scenario: The waiting-requests alert never shows on public pages
    Given the server mailer is unconfigured
    And 2 access requests are waiting in the outbox
    When a visitor with no session opens "/", "/about" and "/privacy"
    Then none of those pages shows the waiting-requests alert or the count

  @happy
  Scenario: Configuring the mailer sends each waiting request exactly once
    Given the server mailer is unconfigured
    And requests from "ada@example.com" and "bola@example.com" are waiting in the outbox
    When the Operator configures the mailer and the sender runs twice
    Then the mail capture holds exactly 2 Operator emails, one per visitor email
    And both outbox rows are marked sent

  @happy
  Scenario: The alert clears once nothing is waiting
    Given the server mailer was unconfigured with 1 access request waiting
    And the Operator has configured the mailer and the sender has delivered it
    When a signed-in user opens "/dashboard"
    Then the dashboard shows no waiting-requests alert

  @sad
  Scenario: An access-request email that fails every attempt raises the same alert
    Given the mailer is configured
    And the outbox row for "ada@example.com" has failed all 5 attempts
    When a signed-in user opens "/dashboard"
    Then the dashboard shows the waiting-requests alert with the count 1

  @sad
  Scenario: During a global cost pause requests are stored and their emails wait
    Given the installation is in a global cost pause
    When a valid request arrives
    Then the endpoint accepts it
    And its outbox row waits until the pause ends

  # ── Retention ───────────────────────────────────────────────

  @boundary
  Scenario Outline: The daily job deletes requests 90 days after receipt
    Given a request from "ada@example.com" was received <age> ago, with its outbox row
    When the daily retention job runs
    Then the request and its outbox row are <outcome>

    Examples:
      | age                 | outcome |
      | 89 days 23 hours    | kept    |
      | 90 days             | deleted |
      | 120 days            | deleted |

  @boundary
  Scenario: A request still waiting at 90 days is deleted unsent
    Given the server mailer has been unconfigured for 91 days
    And a request was received 90 days ago and its outbox row is still waiting
    When the daily retention job runs
    And the Operator then configures the mailer and the sender runs
    Then the request and its outbox row are deleted
    And the mail capture receives no message for it

  @boundary
  Scenario Outline: IP hashes are cleared 24 hours after receipt
    Given a request was accepted from 203.0.113.7 <age> ago
    When the IP-hash cleanup runs
    Then the request's IP hash is <outcome>

    Examples:
      | age               | outcome |
      | 23 hours 59 min   | kept    |
      | 24 hours          | cleared |

  @validation
  Scenario: Raw IP addresses are never stored
    Given a valid request was accepted from 203.0.113.7
    When the database is searched for "203.0.113.7"
    Then no table, column or log row contains it
    And the request's IP is held only as a keyed hash

  @validation
  Scenario: A stored request holds only the email, note, received time and delivery status
    Given a valid request was accepted from "ada@example.com" with the note "Hi"
    When the stored row is inspected
    Then it holds the email, the note, the received time, the delivery status and the short-lived IP hash
    And it holds no user agent, no session reference and no raw IP

  @permission
  Scenario: Access requests appear on no Candidate screen or export
    Given 3 access requests are stored
    And the visitor has a valid session
    When the Candidate opens every dashboard screen and downloads their data export
    Then no screen and no export contains any stored request email or note

  # ── Operator address secrecy ────────────────────────────────

  @validation
  Scenario: The built web output never contains the Operator address or a mailto link
    Given the server's Operator address is "operator@eve.example"
    When the production web build and its prerendered pages are searched
    Then no HTML, JavaScript, CSS, source map or prerendered file contains "operator@eve.example"
    And none contains "mailto:"

  @validation
  Scenario Outline: No endpoint answer reveals the Operator address
    Given a request arrives that is <case>
    Then the response body contains no "operator@eve.example"
    And no response header contains "operator@eve.example"

    Examples:
      | case                                  |
      | a valid request                       |
      | a honeypot submission                 |
      | sent 1 second after the dialog opened |
      | invalid with field code email.format  |
      | over the per-IP limit                 |
      | over the global daily cap             |
      | sent with a wrong Origin              |
      | sent as form data                     |
      | met by a server error while the mailer reports "550 mailbox operator@eve.example unavailable" |

  @validation
  Scenario: The dialog and success state never show the Operator address
    Given the visitor has no session
    When the visitor opens the dialog, sends a valid request and reads the success state
    Then no visible or accessible text contains "operator@eve.example"

  # ── Header injection ────────────────────────────────────────

  @abuse
  Scenario Outline: An email carrying header-injection text is refused
    Given a script sends a request directly with Origin "https://eve.example" and email <email>
    Then the endpoint rejects it with field code "email.format"
    And the store and the outbox stay empty
    And the mail capture receives no message

    Examples:
      | email                                              |
      | "ada@example.com\r\nBcc: victim@example.net"       |
      | "ada@example.com\nCc: victim@example.net"          |
      | "ada@example.com\rSubject: Free money"             |
      | "ada@example.com\u2028Bcc: victim@example.net"     |
      | "ada@example.com>\r\nBcc: <victim@example.net"     |

  @abuse
  Scenario: Header-injection text in the note stays in the body
    Given a script sends a valid request directly with the note "Hi\r\nBcc: victim@example.net\r\nSubject: Win"
    When the sender delivers the outbox
    Then the Operator email has exactly one recipient, "operator@eve.example"
    And it has no Bcc or Cc header
    And its subject is "Eve access request from ada@example.com"
    And the note text appears only in the body

  # ── No email to the visitor ─────────────────────────────────

  @permission
  Scenario: Eve never sends mail to the visitor
    Given the sender is running with the mailer configured
    When valid requests arrive from "ada@example.com" and "bola@example.com", "ada@example.com" repeats, and the global cap is reached by 50 requests
    And the sender delivers the outbox
    Then every message in the mail capture is addressed only to "operator@eve.example"
    And no message has "ada@example.com" or "bola@example.com" as a To, Cc or Bcc recipient

  # ── Motion and reduced motion ───────────────────────────────

  @happy
  Scenario: The dialog animates only transform and opacity
    Given the visitor has no session
    And reduced motion is not requested
    When the visitor opens and then closes the Request access dialog
    Then the dialog enters in 200 ms and exits in 150 ms
    And every dialog animation changes only the transform and opacity properties
    And no scale starts below 0.9

  @happy
  Scenario: Reduced motion shows the dialog at once
    Given the visitor has no session
    And reduced motion is requested
    When the visitor presses "Request access"
    Then the dialog and backdrop are fully visible in the first frame after the press
    And no scale animation runs

  @happy
  Scenario: Reduced motion closes the dialog at once
    Given the visitor has no session
    And reduced motion is requested
    And the visitor has the Request access dialog open
    When the visitor presses Escape
    Then the dialog and backdrop are gone in the first frame after the press

  @happy
  Scenario: Reduced motion swaps to the success state instantly with a still spinner
    Given the visitor has no session
    And reduced motion is requested
    And the server takes 1 second to answer
    And the visitor has had the Request access dialog open for 5 seconds
    When the visitor sends "ada@example.com"
    Then the submit spinner does not rotate
    And the success state replaces the form in a single frame

  @happy
  Scenario: Opening the dialog does not replay the hero frame
    Given the visitor has no session
    And the hero sequence has finished
    When the visitor opens and closes the Request access dialog
    Then the hero frame still shows its end state
    And no frame animation has run

  # ── Screen reader announcements ─────────────────────────────

  @happy
  Scenario: The dialog is announced as a named, described modal
    Given the visitor has no session
    When the visitor opens the Request access dialog
    Then assistive tech reports a modal dialog named by landing.request.title
    And its description is landing.request.intro

  @happy
  Scenario Outline: Each outcome is announced once, politely
    Given the visitor has no session
    And the visitor has the Request access dialog open
    When <outcome> happens
    Then <region> announces <text> politely
    And no other live region announces it

    Examples:
      | outcome                     | region                                                    | text                                                             |
      | a real or silent success    | the dialog's status region                                | landing.request.success_heading and landing.request.success_body |
      | a network failure           | the toast region named landing.request.toast_region_label | landing.request.error_network                                    |
      | a per-IP rate limit         | the toast region named landing.request.toast_region_label | landing.request.error_rate_ip                                    |
      | the global daily cap        | the toast region named landing.request.toast_region_label | landing.request.error_rate_global                                |
      | a forbidden refusal         | the toast region named landing.request.toast_region_label | landing.request.error_rejected                                   |
      | a dialog chunk load failure | the toast region named landing.request.toast_region_label | landing.request.error_load                                       |

  @happy
  Scenario: Success shows no toast
    Given the visitor has no session
    And the visitor has had the Request access dialog open for 5 seconds
    When the visitor sends "ada@example.com"
    Then the dialog shows the success state
    And no toast is visible

  @happy
  Scenario: Field errors are reached by focus and description, not the live region
    Given the visitor has no session
    And the visitor has the Request access dialog open
    When the visitor presses landing.request.submit with the email field empty
    Then focus is on the email field and it is marked invalid
    And the email field's description includes landing.request.email_error_required
    And the live region announces nothing

  @happy
  Scenario: The note counter is read on focus, never live while typing
    Given the visitor has no session
    And the visitor has the Request access dialog open
    When the visitor types from 395 to 420 characters in the note field
    Then the live region announces nothing
    And the note field's description includes landing.request.note_counter

  @manual
  Scenario Outline: VoiceOver walks the request flow
    Given VoiceOver is running on <platform>
    When the tester opens the dialog, triggers an empty-email error, fixes it, sends and closes the success state
    Then VoiceOver reads the dialog name and intro on open, the email error on return to the field, the success message once, and lands on "Request access" after close

    Examples:
      | platform |
      | macOS    |
      | iOS      |

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   153 (126 scenarios, 27 outlines) expanding to 248 cases (245 automated, 3 @manual)
# Path coverage:     happy, sad, validation, boundary, permission, abuse,
#                    duplicate (coalescing, double press), empty-state (empty note),
#                    concurrent (global slot race, same-email race)
# Tags:              @abuse, @concurrent and @duplicate are added to the standard set for spam, limit, race and repeat cases.
# r2 changes:        alert panels replaced by dialog toasts (persistent, bottom centre, one at a time, Try again on network and load only,
#                    removed when the dialog closes, polite region, keyboard path to the action); dialog centring outline under grid centring.
# Gaps:              landing.request.toast_region_label and app.toast.close_label text is pending in copy-deck.r3.md; steps cite keys.
#                    The waiting-requests alert has no copy key; the PRD AC 11.16 string is quoted.
#                    "Request count" in the coalesced email is from the brief, not the PRD; the Architect fixes its wording.
#                    Fill-time proof mechanism (AC 11.11) is open in architecture.r1; scenarios assume a server-issued proof.
#                    Whether forbidden-Origin and non-JSON refusals count toward the per-IP limit is unspecified; not asserted.
#                    Dialog entry scale: PRD AC 11.29 says 0.96, design spec r2 says 0.97; scenario asserts only "not below 0.9".
# ─────────────────────────────────────────────────────────────────────
