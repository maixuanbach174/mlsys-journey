# Set up this workflow

Needs: Orca, Claude Code, Git, Python 3 and the GitHub CLI.
Branch protection needs a public repo, or a paid GitHub plan for a private one.

1. Log in, keeping SSH for Git: `gh auth login --git-protocol ssh --web`
2. Copy these into the project: `CLAUDE.md`, `check.sh`, `.claude/settings.json`, `.github/`, `docs/workflow/`, `scripts/`
3. Change what is specific to this repo:
   - `CLAUDE.md`: the description, owner, owner-written files and CUDA notes
   - `scripts/next_task.py`: `OWNER`, `REPO`, `MAX_ACTIVE` and the model IDs
   - `check.sh`: add the project's build and tests
   - `docs/workflow/reviewer.md`: the CUDA rule
4. Push `main`, then run `scripts/setup_github.sh <owner>/<repo>`
5. Run one throwaway task from issue to merge before giving agents real work.

## What enforces what
| Rule | Enforced by |
|---|---|
| Changes to `main` need a PR and a passing check | GitHub branch protection |
| Only the owner's approved issues start | `scripts/next_task.py` |
| Agents don't merge | `CLAUDE.md` and `.claude/settings.json`: a guardrail, not a lock, because agents use the owner's account |
| Fix-round limit, allowed files | The playbooks, so they depend on agents following them |

Agents start when a coordinator is asked to run. Running on a schedule is not set up yet.
