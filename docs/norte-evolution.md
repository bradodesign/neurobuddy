# How Norte got here

Norte changes in the open. This page shows each step: what it looked like, what changed, and why.
The pictures come from the real code of each version, with example data.

For every detail, read the [changelog](../norte/CHANGELOG.md). For the rules behind the design, read [How Norte looks, and why](norte-design.md).

## Now, in 45 seconds

![Norte in five steps: start the day, pick one thing, focus, a short question if you drift, close the day. Then your month in numbers.](images/norte-tour.gif)

No sound. [Watch it as a video](images/norte-tour.mp4), if you want to pause it.

The film uses the real screens. The dots around them move only in the film: in Norte, nothing moves by itself while you focus. To film it again after a change, run `python3 norte/scripts/tour/film.py`.

## The focus screen

![The focus screen in five steps, from a black box with small text to a lilac screen with the minutes written in dots.](images/evolution/focus.png)

| Version | What changed | Why |
|---|---|---|
| **v0.5.1** | A task, the minutes left, two buttons. In Portuguese. | It had to work before it looked like anything. |
| **v0.6.0** | English, in literal words. No cheering. | More people can use it. Praise can feel like pressure. |
| **Step 1** | Dark teal and lilac. No more black, red and green. | Red said "alarm". Norte is a companion, not an alarm. |
| **Step 2** | A light look. Time as a ring of dots. | You see how much is left without reading a number. |
| **v1.0** | The minutes are in dots too. Both buttons on one line, each with a symbol. | The number you look for is the biggest thing on the screen. |

## Starting the day

![The start of the day in five steps. The questions stay the same. Capitals and red leave, and the main button becomes two pieces that touch.](images/evolution/start.png)

The questions never changed. The way they look did:

- **Capitals went away.** They are harder to read, above all with dyslexia.
- **One main button.** It is the darkest thing on the screen, in two pieces that touch: the words and a symbol.
- **Enter works.** You can plan the day without touching the mouse.

## Your month

![The monthly report in five steps, from a form with a text file to one screen with dots, an illustration and one button.](images/evolution/month.png)

| Step | What changed | Why |
|---|---|---|
| **v0.6.0** | A form and a block of text to send by email. | It was made for us, not for the person using Norte. |
| **Step 1** | Numbers, dots and an illustration. | The month belongs to the person first. |
| **Step 2** | Pieces that fit together, as on uxmessy.com. | One picture to look at, not a list to read. |
| **Step 3** | How often you came back, and a few things to try. One button to share. | Coming back matters more than never stopping. |
| **v1.0** | Fits a laptop screen. Feedback opens only if you ask. | Less on the page, and nothing sent by accident. |

## What we tried and dropped

- **An all-lilac icon.** Too loud next to other apps. It is lilac on dark now.
- **"Well done" messages.** What would Norte say in a bad month? It says what happened instead.
- **The compass lady in every question.** She looked kind, but a question in the middle of your work should be small. She stays in Your month.
- **A tip about ten-minute sessions.** The shortest session is 25 minutes, so the tip was not true. We removed it.
- **A line between the last title and its tips.** The cut between two pieces does the same with less.

## What walking through it taught us

On 22 December we went through Norte as twelve different days: a first day, a closed browser, work after midnight, and more. It broke in four places:

| What happened | Now |
|---|---|
| Closing Chrome in the middle left the session stuck | It carries on, or ends quietly if its time is over |
| At 3 in the morning, Norte said "Good morning" and hid your plan | The day changes at 5 |
| **Mute** could not be undone | One more press, and it shows the minutes left |
| **Start** without a task did nothing | It tells you what is missing |

This was a simulation. It finds what is broken. It does not tell us how Norte feels. For that we need people.

## What comes next

**v1.0** is this look, on Mac and Chrome. After it:

**v1.1: a better start**

1. A first screen, when you install Norte: what it is, your name, how it should speak to you.
2. Settings that are easier to read and more yours: how often it speaks, voice, colours, your picture.

**v1.2: built from what you tell us**

3. We read the feedback from **Share this month** and the notes on GitHub, and change what comes up most. Each change says which feedback it came from.
4. Already on the list: **Pause**, with one line for "Where did you stop?" ([decision 0006](decisions/0006-resume-card-behaviour.md)), a place to answer when a session ends, and a ten-minute session.

## Keeping this page alive

With each version, add:

1. one new picture to each strip, taken from the real app with example data
2. one row that says what changed and **why**
3. anything we tried and dropped

Keep the old pictures. The first ones are part of the story: [the first animation, in the old colours](images/evolution/onboarding-v0.6.0.gif).

*Illustrations by UX Messy, made with AI. The people in them are invented.*
