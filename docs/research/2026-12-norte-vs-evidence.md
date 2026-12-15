# Norte vs. the evidence (December 2026)

We tested Norte v0.5.1 against what people told us in [survey round 1](2026-12-survey-round-1.md) (130 responses), plus one month of the author's own usage report.

Method: each finding is ranked by **strength of evidence and consequence**, not by frequency alone. Each is sorted into **Act** (do now), **Watch** (thin signal, keep measuring) or **Keep** (Norte already does this).

| Finding | Based on | Strength | Does Norte do it today? | Decision |
|---|---|---|---|---|
| **80% want context first** ("where I stopped") | 130 people, 3 rounds | Strong, but option order may inflate it | **No.** Coming back after 10+ min away, Norte says nothing. The only context is the morning "yesterday you left…", which depends on closing the day | **Act** |
| The day's close is not used: 0 of 5 prompts | 1 person (author, Oct 2026) | Weak: one person | The close exists but isn't used, so the next morning starts empty | **Act**, because it reinforces the row above |
| **73% want 3 steps or fewer** | 44 (round B) | Medium | **Yes.** Max 3 goals a day | Keep |
| Gentle tone: 32% in the neurodivergent round | ~14 people | Weak | **No tone setting.** Some lines were motivational, against our literal-language principle (fixed in v0.5.1) | **Watch** |
| AI helps but scatters (44% of AI users) | subgroup of round B | Weak | **Yes.** No AI; context is read locally | Keep |
| Without AI: 18% prefer, 50% accept "if it works well" | 44 | Medium | Aligned | Keep |
| 1 in 4 mention an emotional cost | open answers, round B | Weak | Nudges are gentle questions, never scolding | **Watch** |

## The main gap

Norte handles **drift** well, but not **re-entry**: the thing most people asked for first. The fix is small and concrete: when you come back after being away, show a card with *where you stopped* and *the next step*. This is [decision 0002](../decisions/0002-resume-card-core.md), built into Norte rather than as a separate app, and it doesn't depend on the person closing the day.

## Limits

- Round 1 only; samples and caveats in the [survey summary](2026-12-survey-round-1.md).
- The usage data is one person, the author. It's a prompt for questions, not proof.
