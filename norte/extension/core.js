// GERADO por scripts/sync.sh a partir de shared/core.json. Não editar à mão.
export default {
  "version": "0.6.0",
  "appName": "Norte",
  "levels": {
    "1": {
      "switches": 12,
      "distraction": 240,
      "cooldown": 600,
      "stuck": 300
    },
    "2": {
      "switches": 8,
      "distraction": 120,
      "cooldown": 300,
      "stuck": 180
    },
    "3": {
      "switches": 5,
      "distraction": 60,
      "cooldown": 180,
      "stuck": 120
    }
  },
  "timing": {
    "switchWindow": 120,
    "switchMemory": 600,
    "away": 600,
    "breakAfter": 5400,
    "pauseIdle": 180,
    "activeIdle": 15,
    "streakReset": 900,
    "maxBackoffSteps": 3,
    "ambient": 25,
    "snooze": 900,
    "readingStuck": 480
  },
  "session": {
    "minutes": [
      25,
      40,
      60,
      90
    ],
    "defaultMinutes": 40
  },
  "day": {
    "maxGoals": 3,
    "closeHour": 17,
    "startHour": 5
  },
  "phrases": {
    "drift": [
      "{n}, still on {t}?",
      "Back to {t}, {n}?",
      "{n}, is this for {t}?"
    ],
    "stuck": [
      "I'm here with you, {n}. Shall we continue?",
      "No rush, {n}. I'm here.",
      "Slowly is fine. I'm with you."
    ],
    "pause": [
      "You've been going for {m} minutes, {n}. Break?"
    ],
    "end": [
      "Session over, {n}. How did {t} go?"
    ],
    "morning": [
      "Good morning, {n}. What's today's north?"
    ],
    "morningCarry": [
      "Good morning, {n}. Yesterday you left: {t}. Start there?"
    ],
    "closePrompt": [
      "{n}, shall we close the day?"
    ],
    "closed": [
      "Day closed, {n}. Tomorrow we start with {t}.",
      "Day closed, {n}. Tomorrow: {t}."
    ],
    "closedEmpty": [
      "Day closed, {n}. See you tomorrow."
    ],
    "goalDone": [
      "Done, {n}.",
      "One less.",
      "Crossed off.",
      "Another one, {n}."
    ],
    "allDone": [
      "Three of three, {n}.",
      "You did what you said you'd do.",
      "All done. Close the day?"
    ]
  },
  "report": {
    "feedbackEmail": "[NORTE EMAIL]",
    "keepMonths": 3
  },
  "context": {
    "otherGoalAfter": 180,
    "forgotSessionAfter": 480,
    "anchorFirst": 180,
    "pollSeconds": 5
  }
}
;
