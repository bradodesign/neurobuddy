# Contributing

Thanks for wanting to help. You don't need to write code to make a difference.

New here? Start with [Getting started](docs/getting-started.md).

## Ways to help

**No code**
- **Share your experience.** If you're neurodivergent (self-ID is enough), take part in research or testing. Calls are posted on [uxmessy.com](https://uxmessy.com).
- **Review the research.** Read [docs/research/](docs/research/) and open an issue if something looks wrong or missing.
- **Challenge a decision.** Each record in [docs/decisions/](docs/decisions/) can be questioned. Open an issue with your reasoning.
- **Accessibility and ethics.** Feedback on [ETHICS.md](ETHICS.md) is very welcome.
- **Translation.** Norte is in English. A European Portuguese version is [issue #3](https://github.com/bradodesign/neurobuddy/issues/3).

**Code**
- Fix a bug or improve [Norte](norte/). Run the tests with `node --test tests/*.test.mjs` inside `norte/`.
- Start with a [good first issue](https://github.com/bradodesign/neurobuddy/issues?q=is%3Aopen+label%3A%22good+first+issue%22).
- Keep changes small and explain *why* in the pull request.
- Before a pull request, check it with the [reviewers](.claude/agents/) (ADHD, autism, dyslexia, access, product design, code, UX research, privacy). Run them with an AI coding assistant, or use them as a checklist. People still have the final say.
- Changes to when Norte speaks or what it stores must follow [0004](docs/decisions/0004-where-time-goes.md) and [0005](docs/decisions/0005-when-norte-speaks.md).
- New dependencies must have a license compatible with this repository's [LICENSE](LICENSE).

## Ground rules

- Follow the [code of conduct](CODE_OF_CONDUCT.md).
- Never post anyone's personal data in issues.
- Security or privacy problems go by email, not issues. See [SECURITY.md](SECURITY.md).

By contributing, you agree your contributions are released under this repository's [LICENSE](LICENSE).
