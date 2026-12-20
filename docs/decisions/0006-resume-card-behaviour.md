# 0006: How the resume card behaves

- **Status:** Proposed (to be validated in Q1 2027 testing)
- **Date:** 2026-12-20
- **Builds on:** [0002](0002-resume-card-core.md), which decided what the card shows

## Context

0002 decided *what* the resume card shows. This decides *how* it behaves.

Two inputs:

- Our December 2026 research on pauses and getting back to work.
- A real test on 20 December 2026: a 30-minute research survey with about 120 questions was hard to finish with ADHD traits. It became doable when it was split into blocks of 8 to 11, with progress shown ("last block") and a warning before a heavy question.

## Decision

1. **Remember only the task and your note.** They stay on your device until you come back, for up to 3 days, then they are deleted. Window titles are never saved (see [PRIVACY](../../PRIVACY.md)).
2. **Show progress, not the whole task.** For example "block 3 of 5", not a long list.
3. **One small next step**, as in 0002.
4. **Ask before assuming.** If something looks off, for example the task doesn't match what you're doing, Norte asks instead of acting.
5. **Warn before heavy content, and let people skip it.** Never surprise.
6. **Close the day.** At the end of the day Norte offers to close it. Unfinished tasks become tomorrow's first step. No guilt, no streak.

## Not now

- **A "help me finish any form" mode.** A good idea, but a different product. Parked.
- **Rewriting text in plain language.** Many tools already do this well.

## Watch

- **Long pauses.** One survey respondent pauses for weeks. 3 days may be too short for them. Testing will show whether pause length should change what the card gives back.
- **Per-app time.** The Mac app keeps minutes per app for time outside your goals (14 days), but [0004](0004-where-time-goes.md) rejected per-app time. [PRIVACY](../../PRIVACY.md) now says what the code does. Next: change the code to time by state, as 0004 decided.
