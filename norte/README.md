![Illustration of an older woman holding a small compass, next to the words Norte, a quiet companion that remembers what you sat down to do](../docs/images/norte-banner.jpg)

# Norte — v1.0.0

**A focus companion for macOS (menu bar app), Chrome and Firefox.** You say what you're going to do and for how long. Norte reads *the context* (the title of the front window) to tell whether what you're doing has to do with it, and only speaks up when you drift. Today's close leaves tomorrow's first step, and tomorrow starts there.

![The four moments of Norte: start the day, choose a task, focus, close the day. Lilac on top, dark below.](../docs/images/norte-look.png)

*See [how Norte got here](../docs/norte-evolution.md), version by version.*

Norte follows your computer: lilac in light mode, dark teal in dark mode. [How it looks, and why](../docs/norte-design.md).

Everything stays on your device, unless you choose to share a month's numbers or a photo for your avatar. Norte keeps: settings, today's goals, tomorrow's first step, minutes per goal and app for the last 14 days, and monthly counters. **It never stores window titles**: they are read, compared and forgotten.

---

## Try it in 2 minutes

Step by step, with updates, removal and fixes: **[Install Norte](../docs/install-norte.md)**.

**Mac app (recommended)** — macOS 13+, Apple Silicon.

**Quickest:** download `Norte-1.0.0.dmg` from the [latest release](https://github.com/bradodesign/neurobuddy/releases/latest), open it and drag Norte to Applications. Apple hasn't checked the app, so macOS stops it the first time: [how to open it](../docs/install-norte.md#mac-download-and-drag).

**Or build it yourself:**

1. Download or clone this repo.
2. In the `norte` folder, double-click **Install Norte.command**. If macOS blocks it: right-click → Open.
3. The installer builds the app, puts it in `~/Applications/Norte.app` and opens it. You'll see a small compass in the menu bar and a small widget in the corner.
4. Optional: allow **Accessibility** when asked, so Norte can read window titles. You can refuse; Norte then only sees app names.

It needs Apple's command line tools (the installer asks for them if they're missing). The first time, macOS may stop it: [how to open it](../docs/install-norte.md#mac-download-and-drag).

**Chrome extension (Windows, Linux, ChromeOS, Mac)** — or download `norte-extension-1.0.0.zip` from the [latest release](https://github.com/bradodesign/neurobuddy/releases/latest) and unzip it.

1. `chrome://extensions` → turn on **Developer mode** → **Load unpacked** → choose the `extension/` folder.
2. Click the Norte icon to plan the day or start a session.

The extension and the Mac app don't share data yet: each has its own plan for the day.

---

## How it works

### The day in three modes

```mermaid
flowchart LR
    A["Start<br/>up to 3 goals"] --> B["Focus<br/>task + time"]
    B --> B
    B --> C["Close<br/>what got done +<br/>tomorrow's first step"]
    C -.->|next morning| A
```

| Mode | When | What happens |
|---|---|---|
| **Start** | The first time you're at the computer that day | A quiet line on the icon ("Good morning… Yesterday you left: X"). You write 1 to 3 goals, or skip. |
| **Focus** | When you start a session | Task + time (25/40/60/90 min). Pick one of today's goals or type something else. Nudges when you drift, when you're stuck, and after 90 min without a break. |
| **Close** | Whenever you want; from 17:00 (configurable) there's a quiet suggestion | Tick what got done, note what's still open and write **tomorrow's first step**. You see where the time went. |

Nothing pops up in a window by itself. Start and Close suggestions appear once a day, on the icon only.

### What happens during a session

Every 5 seconds Norte looks at the front window. Every 15 seconds the drift engine decides whether to say something.

```mermaid
flowchart TD
    W["Front window title<br/>e.g. 'Benchmarking – Claude'"] --> C{"Related to the task<br/>or today's goals?"}
    C -->|yes, this task| OK["Count as on-task<br/>(minutes per goal)"]
    C -->|yes, another goal| OG["After 3 min:<br/>'Looks like you're on X. Switch the session there?'"]
    C -->|distraction| D["After the threshold:<br/>'Still on your task?'"]
    C -->|unclear| S["Count app switches;<br/>many in 2 min = drift"]
    W --> F["Title forgotten"]
    D --> R{"Your answer"}
    R -->|Going back| B1["Back to focus"]
    R -->|It's part of it| B2["Norte learns: this kind of title<br/>stops counting as drift"]
    R -->|Switched| B3["Session ends"]
```

- **Drift:** continuous time on a distraction, or many app switches in a short time.
- **Stuck:** no activity for 3 minutes while you're not looking at a distraction ("I'm here with you"). Reading a document for the task waits 8 minutes.
- **Away:** 10+ minutes idle counts as a break, not as being stuck.
- **Break:** after 90 minutes active.
- **Forgot to start?** 8 minutes working on one of today's goals with no session: "Start counting?"
- **Back-off:** if you ignore nudges, Norte spaces them out by itself. Snooze (15 min) doesn't use them up.

Thresholds and phrases live in one file, `shared/core.json`, shared by the extension and the Mac app.

### Privacy, by design

| Norte reads | Norte stores | Norte never stores |
|---|---|---|
| The front window title, the app name, idle time | Today's goals, tomorrow's first step, minutes per goal and app (14 days), monthly counters (3 months) | Window titles, sites, what you typed elsewhere, times of day in the report |

Norte sends nothing unless you ask it to. The **monthly report** has numbers only. It leaves the device only if you export it press Share this month, or turn on automatic sharing, which is off by default. You can delete it later.

---

## Tests

```
node --test tests/*.test.mjs
```

48 tests, including 10 simulated journeys (`tests/journeys.test.mjs`): pure focus, AI in the browser on the task, unrelated tabs, YouTube, forgetting the task, reading without moving, working without a session, "it's part of it", ignored nudges, where the time went. The Swift engine (`ContextEngine.swift`, `DriftEngine.swift`) mirrors the JavaScript one line by line.

## Structure

```
shared/core.json         thresholds, timings and phrases: SINGLE SOURCE for both sides
scripts/sync.sh          copies core.json to the extension and the app (run after editing it)
extension/
  drift.js day.js context.js stats.js   pure logic (tested in Node)
  tips.js left.js prefs.js look.js       first-time tips, where you stopped, settings, light and dark
  background.js                          connects Chrome and Firefox to the logic
  popup.* options.* report.* ui.css  avatar.js notes.js share.js code.js      interface (report = your month)
  fonts/ woman-*.webp                    letters and illustration, kept inside
mac-app/Sources/Norte/
  Core/    Core, DriftEngine, ContextEngine, Day, Phrases, Prefs, Stats, WeekHistory
  UI/      MenuBar, Views, Controls, Panels, PrefsView, Theme
  Output/  Notifier (ambient → voice → notification), Voice, VoiceBank, ContextReader, HotKey
  App/     AppDelegate, NorteModel
shared/voice-lines.json  lines to render as audio
scripts/gen_voices.py    renders the audio with VoiceStudio (local)
tests/                   node --test tests/*.test.mjs
```

To change a phrase or a threshold: edit `shared/core.json`, run `sh scripts/sync.sh` and reload both.

## Build by hand

```
cd mac-app && swift run                 # run from source
sh scripts/build_app.sh ~/Applications  # build Norte.app
sh scripts/make_dmg.sh                  # dist/Norte-<version>.dmg to share
```

## Voices (off for now)

Norte does not speak in version 1.0: the system voices did not sound good enough. The code stays, behind `VOICE_READY` in `extension/voice.js` and `Prefs.voiceReady` in the Mac app. To turn it back on in Chrome, also add the `tts` and `offscreen` permissions to the manifest.

111 short lines in `shared/voice-lines.json`, in 9 kinds (drift, stuck, break, end of session, good morning, goal done, all done, suggest closing, day closed). No name and no task: the task shows on the card. The apps pick a clip at random without repeating until all have been used. Without clips, Norte uses the system voice.

```
python3 scripts/gen_voices.py --list                                 # list voices
python3 scripts/gen_voices.py --voice Norte --kinds drift --limit 3  # try 3
python3 scripts/gen_voices.py --voice Norte                          # render all
sh scripts/sync.sh                                                   # copy to the extension and the app
```

Note: VoiceStudio's default engine (OmniVoice) has a **non-commercial** licence (CC BY-NC) and asks for credit to its authors. No voice clips are included in this repo.

## Known limits

- The app isn't signed or notarised yet (first launch: right-click → Open).
- The extension and the Mac app keep separate plans for the day.
- Thresholds are educated guesses, tuned on one person so far. See [Norte vs. the evidence](../docs/research/2026-12-norte-vs-evidence.md).
- Norte handles drift well but not yet **getting back in** after an interruption. A re-entry card is the next milestone.

See the [changelog](CHANGELOG.md) for what changed in each version.

*Illustrations by UX Messy, made with AI. The people in them are invented.*
