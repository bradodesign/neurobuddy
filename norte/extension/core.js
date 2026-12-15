// GERADO por scripts/sync.sh a partir de shared/core.json. Não editar à mão.
export default {
  "version": "0.5.1",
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
    "closeHour": 17
  },
  "phrases": {
    "drift": [
      "{n}, ainda vamos em {t}?",
      "Voltamos a {t}, {n}?",
      "{n}, isto é para {t}, certo?"
    ],
    "stuck": [
      "Estou aqui contigo, {n}. Continuamos?",
      "Sem pressa, {n}. Estou aqui.",
      "Vamos devagar. Estou contigo."
    ],
    "pause": [
      "Já vais há {m} minutos, {n}. Pausa?"
    ],
    "end": [
      "Sessão terminada, {n}. Como correu {t}?"
    ],
    "morning": [
      "Bom dia, {n}. Qual é o norte de hoje?"
    ],
    "morningCarry": [
      "Bom dia, {n}. Ontem ficou: {t}. Começamos por aí?"
    ],
    "closePrompt": [
      "{n}, fechamos o dia?"
    ],
    "closed": [
      "Dia fechado, {n}. Amanhã começamos por {t}.",
      "Bom trabalho, {n}. Amanhã: {t}."
    ],
    "closedEmpty": [
      "Dia fechado, {n}. Até amanhã."
    ],
    "goalDone": [
      "Feito. Boa, {n}.",
      "Um a menos.",
      "Riscado. Sabe bem, não sabe?",
      "Mais um, {n}. Estás a andar."
    ],
    "allDone": [
      "Três de três, {n}. O dia está ganho.",
      "Fizeste o que disseste que ias fazer.",
      "Tudo feito. Fechamos o dia?"
    ]
  },
  "report": {
    "feedbackEmail": "[EMAIL DO NORTE]",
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
