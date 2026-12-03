---
name: lesson
description: Turn a mistake that was corrected twice into a check in code, so it cannot happen again. Use when the user corrects the same thing a second time, or says "remember this", "don't do this again", "make this a rule".
---

# Lesson

A sentence in instructions works only when the agent remembers it. A check works every time. Take the first rung of this ladder that fits:

1. **Make it impossible by design.** Change the code so the wrong thing cannot be written: one function that everyone must call, a type that rejects bad values, a required argument.
2. **Lint rule.** Turn on a ruff rule, or add a small script under `checks/` that greps or parses the code and fails with a message that names the fix ("use `send()` from `notify.py`, not `requests.post`"). Register it in `.pre-commit-config.yaml` as a `local` hook.
3. **Test.** A test that fails when the mistake comes back.
4. **Text, only when the rule needs judgment.** One line in the project's `AGENTS.md`: what to do, and why, without dates or history.

Then prove the check works: bring the mistake back in a scratch change, see the check fail with a clear message, remove the mistake, see it pass. Run the project's checks, commit, and tell the user in one line what you added and where.
