# Norte in the Firefox store

What goes in each box on addons.mozilla.org.

- **Name:** Norte
- **Summary:** Remembers what you sat down to do. Say your task and for how long. Norte asks one short question when you drift.
- **Categories:** Tabs; Other
- **License:** the same as this repository
- **Support site:** https://github.com/bradodesign/neurobuddy/issues
- **Homepage:** https://uxmessy.com/norte
- **Privacy policy:** https://uxmessy.com/privacy/

## Description

Norte is a quiet companion for focus.

1. Start the day with one to three goals.
2. Pick one, and how long you want to give it.
3. Time shows as dots. Nothing blinks and nothing chases you.
4. If you drift, Norte asks one short question.
5. Close the day with tomorrow's first step.

There is no score and no streak. Your month shows what happened, in numbers.

Your work stays in your browser. Norte sends nothing unless you ask it to: a month's numbers, if you share them, or a photo, if you want us to draw your avatar. Firefox asks you too.

Free and open. Built by UX Messy, for people.

## Why each permission (for the reviewer)

- **tabs:** compares the address of the open tab with your list of work and distraction sites. Nothing is stored or sent.
- **alarms, idle:** the session clock, and knowing when you are away.
- **storage:** goals, settings and the month's counts, on the device.
- **Data collection:** none required. `technicalAndInteraction` is asked only when you press Share. `personallyIdentifyingInfo` is asked only when you send a photo and an email for the avatar.

No build step, no minified code. `norte/scripts/build_firefox.sh` only changes the manifest.
