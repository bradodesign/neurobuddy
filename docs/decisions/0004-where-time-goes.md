# 0004: Where time goes

- **Status:** Proposed (to be validated in Q1 2027 testing)
- **Date:** 2026-12-16

## Context

People want to see where their day went. The easy way is to log apps and sites. That turns a focus tool into a surveillance tool, and it breaks [PRIVACY.md](../../PRIVACY.md): window titles are read and forgotten.

Today Norte keeps monthly counters only (sessions, nudges, closes). There is no daily view.

## Decision

Norte shows time by **state**, not by app.

- **States** are a short, public list: on task, other goal, drifting, stuck, away, break. Each has a documented rule (see `norte/shared/core.json`). No hidden scores.
- **Today:** one stacked bar in the menu. **Week:** seven small bars at day close. **Month:** the existing numbers-only report.
- **Stored:** minutes per state per day, plus how often and how fast you got back to your task. Numbers only, on the device, kept for 3 months.
- **Optional labels** (for example "email", "Figma"): off by default. Turning them on is an explicit choice. Labels stay on the device for 7 days and can be deleted with one button.
- **No judgement:** no score, no streak, no "good day". Drifting uses a neutral colour.

## Options we rejected

- **Time per app or site.** More detail, but it records what people do, and it can be used against them (for example by an employer).
- **One "focus score".** Easy to read, but it hides how it is calculated and turns a bad day into a grade.

## Watch

- Whether states alone are enough to be useful.
- Whether seeing the week helps, or adds pressure. Ask the psychologists.
