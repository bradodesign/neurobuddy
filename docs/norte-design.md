# How Norte looks, and why

Norte shares its look with [uxmessy.com](https://uxmessy.com): one colour, dots, and very little movement.

![The four moments of Norte: start the day, choose a task, focus, close the day. Lilac on top, dark below.](images/norte-look.png)

## Two looks

They follow the computer's light or dark mode.

| | Lilac | Dark |
|---|---|---|
| Background | `#B9B2F7` | `#12262A` |
| Fields and cards | `#D3CEFB` | `#183036` |
| Text | `#0B2227` | `#F1EADF` |
| Small text | `#2F414D` | `#9DB3A7` |
| Main button | `#0B2227` | `#B9B2F7` |

Text has a contrast of at least 4.5 to 1 in both.

The colours live in `norte/extension/ui.css` and `norte/mac-app/Sources/Norte/UI/Theme.swift`. Change both together.

## Dots

- **Focus time** is a ring of dots. It starts full, and the dots go out one by one, starting at north. There are always 30, whatever the length. When the last one goes out, the session is over and Norte asks if it is done.
- **Goals** are one dot each.
- **Your month** shows days, sessions and goals as dots.
- Dots never move. Norte sits next to your work, so it must not pull your eyes.
- A dot is never the only signal. The number is always there in words too.

## Pieces

Blocks about the same thing touch, with a small notch where the corners meet. A gap means a new topic. [Why the pieces touch](why-pieces.md) has the research, and what we don't know yet.

## Buttons

- The main button is two pieces that touch: the words, and a symbol on the right.
- The words sit in the middle of their own piece.
- An arrow opens the day. The compass starts a session. A tick closes the day.
- One main button on each screen. Everything else is an outline.

## Words

- Sentence case, never capitals.
- Say what happened. No praise, no guilt, no streaks. See [ETHICS](../ETHICS.md).
- Letters are Atkinson Hyperlegible Next and Bricolage Grotesque in the extension, and the system font on the Mac. The extension carries its own copies, so no other site is asked.

## Your month

![Your month in Norte: 18 days, 79% of sessions finished, 71% of goals done, shown as dots. Example numbers.](images/norte-month.png)

The pieces fit together with no gap, and the big numbers are written in dots, as in the [Cases](https://uxmessy.com/cases/) on uxmessy.com. Each percentage comes with its count in words. The last row has the colour behind the illustration. Its title is one number about starting or coming back. Below it are two or three small things to try. The tips come from the numbers of that month, and the last one always leaves room to change nothing. No praise and no blame. The texts change every month. To add or edit one, open `norte/extension/notes.js`. It shows what happened, with no score and no comparison with other people. The numbers above are an example. Sending them is a separate step, lower on the page, and you see every line first.

See how it changed over time in [How Norte got here](norte-evolution.md).

*Illustrations by UX Messy, made with AI. The people in them are invented.*
