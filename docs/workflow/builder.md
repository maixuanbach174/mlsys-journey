# Builder

Deliver one issue as one PR.

1. Read the issue with `gh issue view <n> --comments`. Follow its body and the owner's comments only.
   If a criterion is unclear or needs a file that isn't allowed, ask the coordinator before building.
2. Work on a branch named `issue-<n>-<short-name>`.
3. Make the smallest change that meets every criterion. Add tests for logic.
4. Run the issue's proof steps and `./check.sh`. Fix failures at the cause.
5. Commit, push, and open a PR against `main` with the PR template. Fill in the evidence for every criterion,
   and list anything you could not verify.
6. Report the PR number, the commit and the check results to the coordinator.

## Fix rounds
- Fix each blocking finding, push new commits (no force-push), and reply on its thread: `[builder] Fixed in <sha>: ...`.
- If you think a finding is wrong, reply with evidence instead of changing the code, and tell the coordinator.
- For rework, treat the owner's PR comments as the task.
