# 0002: The resume card is the core feature

- **Status:** Accepted (to be validated in Q1 2027 testing)
- **Date:** 2026-12-15

## Context

In [survey round 1](../research/2026-12-survey-round-1.md), 80% of 130 people said the first thing they need when returning to a task is context: where they stopped, or what's already done. The pattern held across all three samples and appeared in open answers.

## Decision

NeuroBuddy's core is a **resume card**, shown when you come back to a task:

1. **Where you stopped**: the last thing you were doing.
2. **What's done**: a short summary.
3. **Next small step**: one action, with up to 2 more available.

By default, no more than 3 steps are visible.

## Why

- It answers the most common need first.
- It keeps the screen short, matching the "3 steps or fewer" finding.

## Watch

- "Where I stopped" was listed first in the survey, which may inflate it. Testing will show whether people actually use the card.
- Summaries must be short and correct. A wrong summary is worse than none.
