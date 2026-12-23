# Reviewers

NeuroBuddy changes are reviewed from eight points of view before they ship. Each file here is a reviewer you can run with an AI coding assistant (for example Claude Code picks these up from `.claude/agents/`), or simply read as a checklist.

| Reviewer | Looks at |
|---|---|
| [adhd-reviewer](adhd-reviewer.md) | Attention, working memory, time, interruptions |
| [autism-reviewer](autism-reviewer.md) | Literal language, predictability, sensory load |
| [dyslexia-reviewer](dyslexia-reviewer.md) | Reading load and clarity |
| [access-reviewer](access-reviewer.md) | Screen reader, keyboard, contrast, large text, movement |
| [product-designer](product-designer.md) | The whole flow, every state, one main action |
| [code-reviewer](code-reviewer.md) | Bugs: restarts, time, odd data, releases |
| [ux-researcher](ux-researcher.md) | Claims against evidence, feedback turned into tests |
| [privacy-reviewer](privacy-reviewer.md) | What is read, stored, exported or sent |

You don't need all eight every time:

- **Words changed:** dyslexia, autism.
- **A screen or a step changed:** product designer, ADHD, access.
- **Code changed:** code. Add privacy if it reads, stores or sends anything.
- **A claim or a number changed:** UX researcher.
- **Before a release:** all of them.

They are checklists that an AI reads, not people. They are a first pass, not the last word. What they say is never user feedback, and never goes into our research numbers. The final say belongs to people: our testers, and the psychologists who advise us on language and critical moments. A reviewer never speaks for a whole community.
