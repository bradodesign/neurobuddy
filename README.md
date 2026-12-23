# NeuroBuddy

**Open, local-first cognitive accessibility tools for non-linear minds.**

[![Tests](https://github.com/bradodesign/neurobuddy/actions/workflows/tests.yml/badge.svg)](https://github.com/bradodesign/neurobuddy/actions/workflows/tests.yml)

> **In 5 seconds**
> - **What:** free, open-source tools that help you get back into your work after an interruption.
> - **For:** people with non-linear minds: ADHD, autism, dyslexia, or no label at all.
> - **Try it:** [Norte](norte/README.md#try-it-in-2-minutes), a focus companion for Mac and Chrome. Nothing leaves your device unless you say so.
> - **Who builds it:** a dyslexic designer, with the neurodivergent community, on our own terms. Not a tool to make you fit: a companion that adapts to you.

Most AI and productivity tools are designed for people who think in straight lines: long blocks of text, no pacing, no exit points. For people with ADHD, autism or dyslexia, that design adds load instead of removing it.

NeuroBuddy is a set of tools built the other way round: designed at the edge case, usable by everyone. Everything here runs on your own machine and keeps your data with you.

> Built by [Gustavo Brado](https://brado.design), a product designer and design educator who builds the tools he needs himself.

![Norte in five steps: start the day, pick one thing, focus, a short question if you drift, close the day. Then your month in numbers.](docs/images/norte-tour.gif)

*Norte, in 45 seconds. See [how it works](norte/README.md#how-it-works) and [how it got here](docs/norte-evolution.md).*

## What's in this repo

| Folder | What it is | Status |
| --- | --- | --- |
| [`framework/`](framework/MESSY.md) | The **M.E.S.S.Y. workframe** (Map, Externalize, Simplify, Sync, Yield), the design principles behind every tool here | Stable |
| [`norte/`](norte/) | **Norte**, a focus companion for macOS (menu bar app), Chrome and Firefox. You declare a task and a time; Norte only reminds you of it when you drift. | Working beta (v1.0.0) · [changelog](norte/CHANGELOG.md) |

## Status

Honest answer to "is this ready?":

| | State |
|---|---|
| **Works today** | Norte for Mac, Chrome and Firefox: plan the day, focus sessions, drift nudges, close the day, weekly view, monthly report. [Download v1.0.0](https://github.com/bradodesign/neurobuddy/releases/latest) |
| **Beta** | Apple hasn't checked the Mac app, so macOS warns you the first time ([what to press](docs/install-norte.md#mac-download-and-drag)). Nudge thresholds are tuned on one person so far. |
| **Next** | A re-entry card: where you stopped and the next small step, after an interruption. Reviewed by consulting psychologists, then tested with users. |
| **Later** | Optional on-device AI for the re-entry summary, Windows build, wrist nudges, preset profiles (low stimulation, burnout). |

Privacy in plain words: [PRIVACY.md](PRIVACY.md).

## Norte in one minute

The day runs in three modes: **start, focus and close**.

- **Start:** the first time you sit at the computer, Norte asks for 1 to 3 goals for today, or carries over the first step you left yesterday.
- **Focus:** a session is a task plus a time. If you drift to distracting apps, get stuck, or go 90 minutes without a break, Norte nudges you back with a short line, on the icon, as a notification or by voice.
- **Close:** you mark what got done, what stays open, and the **first step for tomorrow**. Tomorrow's start begins there.

**Privacy by design**

- Norte runs locally, with no account and no hidden telemetry. Two things are optional, and only happen if you say so: sharing a month's numbers, and sending a photo to be drawn as your avatar. See [PRIVACY](PRIVACY.md).
- Norte keeps what you type (settings, today's goals, tomorrow's first step) and minutes per goal and per app for 14 days, on your device.
- It never keeps window titles or websites. See [PRIVACY](PRIVACY.md).
- The optional monthly report holds only counts (sessions, nudges by type, goals done). It leaves the device only if you press Share, or turn on automatic sharing, which is off by default.

Requirements: macOS 13+ for the app, Chrome for the extension. See [Install Norte](docs/install-norte.md). The interface and voice lines are in English.

## Research

Before building more, we asked people how they get back to a task after an interruption. In the first round (130 responses, December 2026), **80% said they first need context**: where they stopped, or what's already done.

→ [Survey round 1](docs/research/2026-12-survey-round-1.md) · [Norte vs. the evidence](docs/research/2026-12-norte-vs-evidence.md) · [Design decisions](docs/decisions/)

## How M.E.S.S.Y. shows up in Norte

| Move | In Norte |
| --- | --- |
| **Map** | The start mode gets today's goals out of your head before you judge them |
| **Externalize** | The task you declared stays on screen, so you don't have to keep holding it |
| **Simplify** | The close mode leaves one small first step, which lowers tomorrow's activation barrier |
| **Sync** | Three sensitivity levels and nudges tuned to your capacity, not a fixed schedule |
| **Yield** | Break reminders and a deliberate end to the day: stopping is part of the system |

## Roadmap

- **Grounding loop:** a check-in that hands control back to the person instead of deciding for them (the Yield principle).
- **Local models:** an optional, on-device AI layer for the re-entry card, so cognitive accessibility doesn't depend on renting a cloud platform.
- **Co-design** of the roadmap with a panel of neurodivergent users.

## Background

NeuroBuddy began as an AI assistant for people with non-linear minds: a custom GPT (more than 1,000 conversations), a Gemini Gem and a Claude Skill. Two things became clear. People lose context when they're interrupted, and getting back in costs more than the task itself. And an assistant you have to remember to open gets forgotten, often by exactly the people it's meant for. Help has to live inside the system, where the work happens. This repo is where that work moves from closed AI platforms to open, local tools, starting with [Norte](norte/).

## Get involved

- New here? → [Getting started](docs/getting-started.md)
- Help out → [Contributing](CONTRIBUTING.md)
- Our principles for sensitive moments and data → [Ethics](ETHICS.md)
- Report a security or privacy issue → [Security](SECURITY.md)
- How we treat each other → [Code of conduct](CODE_OF_CONDUCT.md)

## What NeuroBuddy is not

- **Not a treatment** or a diagnosis tool, and not a substitute for clinical care. No diagnosis is ever asked for: self-identification is enough.
- **Not a productivity tracker.** It doesn't score you, rank you or report you to anyone.
- **Not surveillance.** Window titles are read and forgotten; nothing leaves your device unless you choose to send it.
- **Not a way to make people fit the system.** You choose to use it, for your own goals. It is not meant to be installed by an employer to make neurodivergent people adapt to neuronormative workplaces. Our research on interruptions is also about what workplaces can change.

## License

Code is released under the [MIT License](LICENSE). Note: if you generate Norte's voice clips with VoiceStudio's default engine (OmniVoice), those clips fall under that engine's non-commercial license (CC BY-NC).
