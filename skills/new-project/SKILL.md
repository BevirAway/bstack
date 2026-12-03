---
name: new-project
description: Create a new Python project with checks from day one (uv, ruff, pyright strict, pytest, pre-commit, GitHub Actions CI) and a short AGENTS.md. Use when the user starts a new project, repo, app, bot or agent in Python.
---

# New project

1. Run the script from this skill's folder:

   ```bash
   <this skill's folder>/new_project.sh <path> [name]
   ```

   It copies the template, creates the virtual environment, installs the git hook, runs every check once and makes the first commit. It refuses a folder that is not empty and a name that clashes with a Python built-in module (`calendar`, `email`, `logging`). If a step fails, it puts the folder back as it was: fix the error it printed and run it again.
2. If the user wants the code on GitHub: `gh repo create <name> --private --source <path> --push`. Then protect `main` so nobody, agent included, can merge red code or force-push:

   ```bash
   gh api -X POST repos/<owner>/<name>/rulesets --input - <<'JSON'
   {"name": "main", "target": "branch", "enforcement": "active",
    "conditions": {"ref_name": {"include": ["~DEFAULT_BRANCH"], "exclude": []}},
    "rules": [{"type": "non_fast_forward"}, {"type": "deletion"},
              {"type": "required_status_checks", "parameters": {"strict_required_status_checks_policy": false,
               "required_status_checks": [{"context": "checks"}]}}]}
   JSON
   ```

   Rulesets on a private repo need a paid GitHub plan. If the call is refused, say so and continue.

   With the ruleset on, a direct `git push` to `main` is refused until CI is green. Work on a branch and merge through a pull request: `git switch -c <branch>`, push, `gh pr create --fill`, `gh pr merge --auto --squash`. The ruleset stops mistakes, not an admin: a token with admin rights can delete it, so never do that to get a change through.
3. Fill the project's `AGENTS.md` only with what is specific to this project. Leave it short.

All checks run with one command: `uv run pre-commit run --all-files`. CI runs the same command.
