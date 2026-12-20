# Privacy

In plain words: **your work stays on your device.** NeuroBuddy tools don't have servers, accounts or analytics.

## Norte

| Norte reads | Norte keeps (on your device) | Norte never keeps |
|---|---|---|
| The title of the front window, the app name, whether you're idle | Today's goals, tomorrow's first step, minutes per goal for the last 14 days, minutes outside your goals per app name for the last 14 days, how many nudges per hour of the day for the last 14 days, monthly counters for the last 3 months, your settings | Window titles, websites, what you type anywhere |

- **Window titles are read and forgotten.** Norte compares the title with your task, decides, and throws it away. If you refuse the macOS Accessibility permission, Norte only sees app names.
- **Planned change:** [decision 0004](docs/decisions/0004-where-time-goes.md) says Norte should show time by state (on task, drifting, away), not by app. Until the code changes, Norte keeps app names for the time spent outside your goals.
- **Nothing is sent anywhere.** No telemetry, no cloud, no account.
- **The monthly report** has numbers only (sessions, nudges, days with a start and a close). It leaves your device only if you export it or press Send in your own email, and you can read every line first.
- **Voice** is played on your device. Norte only speaks when headphones are connected, if you ask it to.
- **Deleting:** remove Norte and its settings folder, and everything is gone.

## The survey

We publish aggregated results only. Raw answers are shared, if ever, only anonymised and only from people who agreed to it. Participant IDs are never published.

## Optional AI (planned)

If we add AI to the re-entry card, it will be **off by default**, run **on your device** (for example through a local model) and never send your data to a cloud service.

## Questions or a problem

See [SECURITY.md](SECURITY.md) to report a privacy issue privately.
