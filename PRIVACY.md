# Privacy

In plain words: **your work stays on your device.** NeuroBuddy tools don't have accounts or analytics. Two things can leave it, and only if you say so: a month's numbers, if you share them, and a photo, if you ask us to draw your avatar.

## Norte

| Norte reads | Norte keeps (on your device) | Norte never keeps |
|---|---|---|
| The title of the front window, the app name, whether you're idle | Today's goals, tomorrow's first step, the task you left in the middle (for that day), minutes per goal for the last 14 days, minutes outside your goals per app name for the last 14 days, how many nudges per hour of the day for the last 14 days, monthly counters for the last 3 months, your settings | Window titles, websites, what you type anywhere |

- **Window titles are read and forgotten.** Norte compares the title with your task, decides, and throws it away. If you refuse the macOS Accessibility permission, Norte only sees app names.
- **Planned change:** [decision 0004](docs/decisions/0004-where-time-goes.md) says Norte should show time by state (on task, drifting, away), not by app. Until the code changes, Norte keeps app names for the time spent outside your goals.
- **Norte sends nothing unless you ask it to.** No hidden telemetry, no account.
- **Your avatar (optional).** In Your month you can send us a photo, to be drawn in the picture. Only the photo, your email and a random code go, only when you press Send photo, and only after you tick that you are 18 or older, that the photo is of you, and that you agree. Norte makes the photo smaller first and removes hidden data, such as where it was taken. It goes through uxmessy.com to our mailbox, and we use an AI image tool to make the drawing. We delete the photo when we send you the drawing, or within 30 days. The code is made for that one request. It tells us which drawing is which, and we never use it to follow what you do. The drawing you add stays in your browser. You can change your mind: write to g.brado@uxmessy.com.
- **The monthly report** has numbers only (sessions, nudges, days with a start and a close). It leaves your device only if you export it or press **Share this month** and then **Send**, one month at a time. You can read every line first. It goes to our database in the EU with a random code, and with no name, email or IP address. If you write an answer, that goes too. We keep it for up to 12 months. Press **Delete what I shared** and it's gone.
- **Sharing every month (optional, off by default).** If you turn on **Share every month automatically**, Norte sends the numbers of each month when it ends, starting with the month you turned it on. It never sends your written answers this way, it tells you each time, and you can turn it off or delete a month whenever you want.
- **Voice** is off in this version. Norte does not speak and does not listen.
- **Deleting:** remove Norte and its settings folder, and everything is gone.

## The survey

We publish aggregated results only. Raw answers are shared, if ever, only anonymised and only from people who agreed to it. Participant IDs are never published.

## Optional AI (planned)

If we add AI to the re-entry card, it will be **off by default**, run **on your device** (for example through a local model) and never send your data to a cloud service.

## Questions or a problem

See [SECURITY.md](SECURITY.md) to report a privacy issue privately.
