---
name: review
description: Review a code change with two independent fresh reviewers before reporting done. Use after a change that touches more than one file, or when the user asks for a review.
---

# Review

Two plain independent passes find about as many real bugs as long review procedures, at a fraction of the cost. Keep it plain.

1. Collect the change: `git diff HEAD` plus new untracked files (`git status --short`). On a branch, use `git diff <base>...HEAD`.
2. Start two reviewers in parallel, each with a fresh context. Use your tool for that: a subagent, or `delegate_task` in T3 Code. If a second model or provider is available, give the second pass to it. Send each reviewer the same brief:
   - what the change is for, in one or two sentences;
   - the diff, or the command that prints it;
   - this instruction: "Report only defects: wrong logic, unhandled edge cases (empty input, missing file, timeout, rerun, concurrent writers), broken callers outside the diff, missing tests for new behaviour. For each: file:line, a concrete failure scenario (input → wrong result), the fix in one line. No style remarks. If there are none, say so and list what you checked. Do not edit files."
3. Do not trust a finding until you confirm it: reproduce it with a test or a command. Drop the ones you cannot reproduce and say why.
4. Fix the confirmed ones (for a bug: the failing test first), run the project's checks, and report what each reviewer found and what you did with it.
