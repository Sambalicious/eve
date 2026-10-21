# PRD AC 3.1 to 3.12, AC 6.3, AC 6.8. Timeline values from design-spec 4.4 to 4.7.
Feature: Hero product frame animation
  As the Candidate showing Eve to a friend
  I want a short animation of Eve's day that I can replay
  So that I can talk through each step without exposing my own data

  Background:
    Given the visitor has no session
    And reduced motion is not requested

  # ── Happy path ──────────────────────────────────────────────

  @happy
  Scenario: The frame is built from page markup, not media
    When the visitor opens "/" at 1280 by 800
    Then the hero frame is made of HTML elements and inline SVG
    And the hero frame contains no image, video, canvas or animation file

  @happy
  Scenario: The sequence starts after first paint once the frame is half visible
    When the visitor opens "/" at 1280 by 800
    Then the headline is painted before the first frame animation starts
    And the sequence starts once at least half of the frame is inside the viewport

  @happy
  Scenario: The scenes play in Eve's order
    When the visitor opens "/" at 1280 by 800
    And the sequence plays
    Then the frame elements first appear in this order:
      | scene | element                                                    |
      | 1     | posting "Senior Frontend Engineer" at "Quillmoor"          |
      | 2     | Eligibility rules "Location / Met" to "Industry / Met"     |
      | 3     | badge "Strong core Match"                                  |
      | 4     | fact and the tailored resume line                          |
      | 5     | status changes from "Prepared for you" to "Confirmed Submission" |
      | 6     | email "Applied: Senior Frontend Engineer at Quillmoor (QM-2047)" |

  @happy
  Scenario: The sequence reaches its end state within 5 seconds and stops
    When the visitor opens "/" at 1280 by 800
    And the sequence starts
    Then the frame reaches its end state within 5000 ms of the start
    And no animation runs on the frame 6000 ms after the start

  @happy
  Scenario: The end state shows the full example Application
    Given the sequence has finished
    Then the frame shows "Senior Frontend Engineer" (landing.frame.role), "Quillmoor" (landing.frame.company) and "QM-2047" (landing.frame.requisition)
    And the frame shows the rules "Location / Met", "Sponsorship / Not applicable", "Pay / Met", "Hours / Unverified" and "Industry / Met"
    And the frame shows "Strong core Match" (landing.frame.match_badge)

  @happy
  Scenario: The end state shows the fact beside its tailored line, the confirmation and the email
    Given the sequence has finished
    Then the frame shows "Led the move of a checkout app from Angular to React and cut the bundle from 1.4 MB to 610 KB." under "From your Career Profile"
    And the frame shows "Led a checkout rebuild in React, cutting the bundle from 1.4 MB to 610 KB." under "In the tailored resume"
    And the frame shows "Confirmed Submission" with "Confirmed by confirmation page", and "Prepared for you" is not visible
    And the frame shows the email from "Eve" at "10:42" with subject "Applied: Senior Frontend Engineer at Quillmoor (QM-2047)"

  @happy
  Scenario: The frame is labelled as a made-up example at all times
    When the visitor opens "/"
    Then the frame strip reads "Example. Made-up company and role." (landing.frame.label) before, during and after the sequence

  @happy
  Scenario: Frame status uses icon plus text
    Given the sequence has finished
    Then every rule badge, the Match badge and the status badge show an icon next to their text label

  # ── Replay ──────────────────────────────────────────────────

  @happy
  Scenario: Replay at the end state restarts the sequence from the first scene
    Given the sequence has finished
    When the visitor activates the button "Replay" (landing.frame.replay)
    Then the frame content fades out over 150 ms
    And the sequence starts again from scene 1
    And the frame reaches its end state again within 5000 ms of the restart

  @happy
  Scenario: Replay is announced with a specific name
    Then the Replay button's accessible name is "Replay animation" (landing.a11y.replay)

  @sad
  Scenario: Replay pressed mid-sequence restarts cleanly
    Given the sequence is at 1500 ms
    When the visitor activates "Replay"
    Then every frame animation from the first run is cancelled
    And each frame element has at most one running animation
    And the sequence starts again from scene 1

  @sad
  Scenario: Replay never shows the end state between runs
    Given the sequence is at 1500 ms
    When the visitor activates "Replay"
    Then the status badge "Confirmed Submission" is not visible until scene 5 of the new run

  # ── Duplicate / idempotency ─────────────────────────────────

  @boundary
  Scenario: A second Replay press during the fade is ignored
    Given the sequence has finished
    When the visitor activates "Replay"
    And the visitor activates "Replay" again 50 ms later
    Then exactly one new run starts
    And each frame element has at most one running animation

  @boundary
  Scenario: Five rapid Replay presses leave one run
    Given the sequence has finished
    When the visitor activates "Replay" 5 times, 200 ms apart
    Then each frame element has at most one running animation
    And the frame reaches its end state within 5000 ms of the last accepted press

  @boundary
  Scenario: The sequence plays once per page load
    Given the sequence has finished
    When the visitor scrolls the frame out of view and back into view
    Then the frame stays in its end state
    And no new run starts

  # ── Pause and resume ────────────────────────────────────────

  @sad
  Scenario: Hiding the tab pauses the sequence and showing it resumes from the same frame
    Given the sequence is at 1500 ms
    When the tab becomes hidden for 10 seconds
    And the tab becomes visible again
    Then the sequence resumes from 1500 ms
    And the frame reaches its end state about 1760 ms after the tab is visible again

  @sad
  Scenario: The sequence does not start while the tab is hidden
    Given the visitor opens "/" in a background tab
    When 10 seconds pass with the tab hidden
    And the visitor switches to the tab
    Then the sequence starts from scene 1 after the tab is visible

  @sad
  Scenario: Scrolling the frame off-screen pauses the sequence
    Given the sequence is at 1500 ms
    When the visitor scrolls until the frame is fully outside the viewport
    And 5 seconds pass
    And the visitor scrolls the frame back into view
    Then the sequence resumes from 1500 ms

  @sad
  Scenario: Window blur pauses the sequence
    Given the sequence is at 1500 ms
    When the browser window loses focus to another application
    And the window regains focus
    Then the sequence resumes from 1500 ms

  @sad
  Scenario: Hover pauses the sequence on fine pointers and shows the Paused label
    Given the visitor uses a mouse
    And the sequence is at 1500 ms
    When the pointer moves over the frame
    Then the sequence holds its current frame
    And "Paused" (landing.frame.paused) appears beside Replay
    And the "Paused" label is hidden from assistive technology

  @sad
  Scenario: Leaving the frame with the pointer resumes the sequence
    Given the visitor uses a mouse
    And the pointer is over the frame with the sequence paused at 1500 ms
    When the pointer leaves the frame
    Then the sequence resumes from 1500 ms
    And the "Paused" label fades out

  @boundary
  Scenario: Pointer leaving while the tab is hidden does not resume playback
    Given the sequence is paused by hover at 1500 ms
    And the tab becomes hidden
    When the pointer leaves the frame
    Then the sequence stays paused at 1500 ms until the tab is visible

  @boundary
  Scenario: Touch does not pause the sequence
    Given the visitor uses a touch screen
    And the sequence is at 1500 ms
    When the visitor taps inside the frame
    Then the sequence keeps playing

  @boundary
  Scenario: Focusing Replay does not pause the sequence
    Given the sequence has finished
    When the visitor activates "Replay" with the keyboard
    Then the new run plays to its end state with focus still on Replay

  # ── Motion rules ────────────────────────────────────────────

  @happy
  Scenario: Frame animations change only transform and opacity
    When the sequence plays
    Then every frame animation changes only the transform and opacity properties

  @happy
  Scenario: Step durations and staggers stay in range
    When the sequence plays
    Then every frame animation lasts between 150 and 400 ms
    And grouped items stagger between 30 and 80 ms

  @happy
  Scenario: Frame easing is a custom ease-out curve
    When the sequence plays
    Then every frame animation uses "cubic-bezier(0.25, 1, 0.5, 1)" or "cubic-bezier(0.23, 1, 0.32, 1)"

  @boundary
  Scenario: No element scales up from below 0.9
    When the sequence plays
    Then every scale entrance starts at 0.92 or above

  @happy
  Scenario: The email enters from the bottom edge
    When scene 6 plays
    Then the email card moves upward into place
    And its transform origin is the bottom centre

  @happy
  Scenario: The frame holds its final size from first paint
    When the visitor opens "/" at 1280 by 800
    Then the frame's height at first paint equals its height at the end state
    And no element outside the frame moves while the sequence plays

  @happy
  Scenario: The headline is the LCP element and paints at full opacity
    When the visitor opens "/" at 1280 by 800
    Then the largest contentful paint element is the headline or the subhead
    And the headline has opacity 1 in the first painted frame

  # ── Fictional data ──────────────────────────────────────────

  @happy
  Scenario: The frame uses only the fictional example data
    When the visitor opens "/"
    Then every frame string matches a landing.frame.* key in the copy deck
    And the frame names no real employer, person or posting

  # ── Screen readers ──────────────────────────────────────────

  @happy
  Scenario: The frame is hidden from assistive tech and a text summary sits before it
    When the visitor opens "/" with a screen reader
    Then the hero frame is hidden from assistive technology and inert
    And the screen reader reads the hidden summary (landing.a11y.frame_summary) after the hero buttons and before Replay

  @happy
  Scenario: The animation makes no live announcements
    When the sequence plays with a screen reader running
    Then the page holds no live region
    And the screen reader announces nothing while the sequence plays

  @happy
  Scenario: Pressing Replay announces nothing beyond the button
    Given a screen reader is running
    When the visitor activates "Replay animation"
    Then the screen reader announces nothing after the press

  # ── Resize ──────────────────────────────────────────────────

  @boundary
  Scenario: Resizing across 768px mid-run finishes the run without layout shift
    Given the visitor opens "/" at 1024 by 800
    And the sequence is at 1500 ms
    When the window is resized to 700 by 800
    Then the frame jumps to its end state
    And the next Replay plays the narrow scene list with three rules

# ── TL;DR ────────────────────────────────────────────────────────────
# Features:          1
# Total scenarios:   36  (36 automated, 0 @manual)
# Path coverage:     happy, sad, boundary, duplicate (Replay presses), empty (hidden tab before start)
# Gaps:              None for AC 3. Screen-reader silence is also checked by hand in a11y-keyboard.feature (VoiceOver).
# ─────────────────────────────────────────────────────────────────────
