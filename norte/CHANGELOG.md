# Changelog — Norte

How Norte has changed, version by version. Newest first. For pictures and the reasons behind them, see [How Norte got here](../docs/norte-evolution.md).
Norte is a working beta, built and tested daily by its author on macOS.

## v1.0.0 (23 December 2026)

**Norte looks like UX Messy.**

- **The first time, three questions, then tips where you need them.** Norte asks your name, what pulls you away and how often to ask (the Mac app also asks about window titles). After that, one small tip at a time appears beside the real thing: where to write, what the dots mean, how to hide the window. Some have an example you can use. You can stop them at any point, and see them again from Settings.
- **Where you stopped.** If you leave a task in the middle, Norte shows it when you come back, with the time that was left and one button: **Carry on**. It keeps only the task you wrote, for that day.
- **Bigger, and you choose.** Letters, buttons and windows are 20% larger. Small, Medium and Large are in Settings.
- **Light, dark, or like your computer.** You choose in Settings.
- **New Settings**, made of the same pieces as the rest. Every change is saved as you make it. Sites are pieces you add and remove, not a list to edit by hand.
- **No voice for now.** The system voices did not sound good enough, so Norte does not speak, and the voice options are hidden until there are better ones.
- Two looks: lilac with dark teal dots, or dark teal with lilac dots. Green, red and black are gone.
- Main buttons are two pieces that touch, the words and a symbol on the right, as on uxmessy.com.
- **What you can press has its own tone.** Buttons and choices are lighter than everything around them, so you can tell them from information at a glance.
- Labels are in sentence case and larger. No more capitals.
- New icon: the dot compass from uxmessy.com, lilac on dark.
- Focus time is a ring of dots that shows what is left. It starts full, and the dots go out one by one. When it is empty, Norte asks: **It's done**, or **Not yet**. The extension shows it too.
- The extension carries its own fonts, so it no longer asks Google for them.
- **The clock** in a focus session is bigger, with the minutes written in dots inside the ring. **Mute** and **End session** have a symbol at each end.
- **Report** is now called **Your month** in the window too.
- **Fixed:** a session no longer gets stuck if Chrome closes in the middle. It carries on, or ends quietly if its time is over.
- **Fixed:** the day now changes at 5 in the morning. If you work past midnight, your plan stays and you can still close the day.
- **Fixed:** you can undo **Mute**, and it shows how many minutes are left.
- **Fixed:** **Start** tells you when the task is missing, and Enter works in your goals.
- **Buttons** in two pieces close their gap when you point at them.
- **Your month** (the report) now shows your numbers written in dots, in pieces that fit together, with an illustration. It ends with how often you came back, and two or three small things to try. These change every month. The round button in the picture lets you send a photo, with your consent, and get a drawing of you to put there. **Share this month** opens a small panel: rate Norte from 1 to 5, say what helped or what to improve, and send it with that month's numbers. No email needed, and every answer is optional. You can also choose to share every month automatically: it's off until you turn it on. You can delete what you shared.
- GitHub now builds the Mac app and the extension by itself, so nobody needs a terminal to install Norte.
- **Fixed:** the Mac app now has a valid local signature. Without it, macOS could say Norte was damaged, with no way to open it. macOS still asks the first time: [how to answer](../docs/install-norte.md#mac-download-and-drag), with a short video.
- Mac: the week is drawn in dots too.
- **Three sizes, you choose.** Large shows everything, with today in numbers. Small is one line. Hidden leaves only the compass and the minutes in the menu bar on the Mac, or the minutes on the Norte icon in Chrome and Firefox.
- **When Norte asks you something**, the question is its own piece, touching the window, with the answers in it: going back, it's part of it, or I switched task. The extension could only show the question before. If Norte is hidden on the Mac, a small question comes down under the menu bar.
- **Today in numbers:** minutes of focus, sessions finished and goals done. Only today, only on your device.
- **Norte for Firefox.** The same extension, from the same code.
- New tour film, made from the real screens.
- New guides: [Install Norte](../docs/install-norte.md) and [How Norte looks, and why](../docs/norte-design.md).
- Texts that were still in Portuguese are now in English, including the days of the week on the Mac.

## v0.6.0

**Norte speaks English.**

- The whole interface is in English: the Mac app, the Chrome extension, the installer (now **Install Norte.command**), the monthly report and the 111 voice lines.
- The system voice and dates default to English (en-GB).
- Phrases stay literal: no "the day is won", no cheering. See [ETHICS](../ETHICS.md).
- Window-title matching still understands both English and Portuguese titles.
- New English README with how Norte works (flows, nudges, privacy) and a 45-second onboarding animation.

## v0.5.1

**From lists of apps to reading context.**

- **Context instead of app lists.** Norte compares the title of the front window (a Chrome tab, a Figma file, a Claude chat…) with your task and today's goals. Titles are read, compared and forgotten: they are never stored. Needs the macOS Accessibility permission, which you can refuse.
- **"This is part of the task"** on a nudge teaches Norte: that kind of title stops counting as drift.
- **Working on another goal?** After 3 min on a different goal of the day: "Switch the session there?"
- **Forgot to start?** After 8 min working on a goal without a session: "Start counting?"
- **Where the time went**, at the close of the day: minutes per goal. **Week view**: the last 7 days.
- **Reading isn't being stuck:** in a document for the task, the "stuck" nudge waits 8 min.
- **Monthly report (beta):** only counts (sessions, nudges by type, days with a start and a close). Never app names, sites, tasks or times. Nothing leaves the device unless the person sends it.
- Journey fixes: sessions survive closing the app, Bluetooth speakers, edit/delete goals, workdays only, the widget remembers where you left it, **⌥⌘N** shortcut.
- App classification (work/distraction) is now optional.
- Norte icon for the app, menu bar, extension and favicon.
- Language: removed motivational lines ("the day is won", "feels good, doesn't it?"). Norte says what happened, literally. See [ETHICS](../ETHICS.md).
- **42 automated tests**, including 10 simulated journeys. The Swift engine mirrors the JavaScript one line by line.

## v0.3.x (v0.3.4 was the version first listed in this repo)

**From one session to a whole day: Start → Focus → Close.**

- **Daily modes:** Arranque (start), Foco (focus), Fecho (close). The close leaves tomorrow's first step, and tomorrow's start begins there. If you don't close, the start suggests what was left open.
- **One source of truth:** phrases and thresholds in `shared/core.json`, instead of duplicated in JS and Swift.
- Mac app split by responsibility (the old `main.swift` did everything).
- Fixes: "Snooze" no longer uses up nudges; same-tab navigation counts as a switch; the icon badge clears after a session; "stuck" no longer fires while looking at a distraction; the "Snoozed" button resets.

## v0.2

**The first MVP.**

- A session = a declared task + a time. When you drift, Norte reminds you of the task.
- Setup with your name and how you want to be addressed.
- Voice nudges (spoken in your headphones) and ambient nudges.
- Chrome extension + macOS menu-bar app.

## What's next

See the [README roadmap](../README.md). The first gap, found by testing Norte against our own survey: Norte handles drift, but not **getting back in** after an interruption. A re-entry card ("you stopped at…, next step…") comes first.
