# 0003: AI with boundaries

- **Status:** Accepted (to be validated in Q1 2027 testing)
- **Date:** 2026-12-15

## Context

In [survey round 1](../research/2026-12-survey-round-1.md), 44% of neurodivergent participants who use AI chats to get organised said "it helps, but I get lost in it". Most would accept a version without AI if it works well, but only a minority prefer it.

## Decision

NeuroBuddy uses AI as a **bounded helper**, not an open chat:

- AI produces short, specific outputs: a summary, a next step, a split of a task into steps.
- Every AI output can be checked, edited or ignored.
- Core features (saving where you stopped, steps, reminders) work **without AI**.
- **Local-first:** AI runs on the device where possible. Cloud models are opt-in.

## Why

- It keeps the benefit of AI without the endless chat people get lost in.
- It respects privacy: what you were working on can be sensitive.

## Watch

- Quality of local models on phones.
- How to show that a summary might be wrong, without adding friction.
