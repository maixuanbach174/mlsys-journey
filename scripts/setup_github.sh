#!/bin/bash
# Create the workflow labels and protect main. Safe to run again.
# Usage: scripts/setup_github.sh <owner>/<repo>
set -euo pipefail
[ $# -eq 1 ] || { sed -n '2,3s/^# //p' "$0" >&2; exit 2; }
repo="$1"

label() { gh label create "$1" --color "$2" --description "$3" --force -R "$repo"; }
label status:draft          d4d4d4 "Being written, agents ignore it"
label status:ready          0e8a16 "Owner approved, agents may start it"
label status:in-progress    1d76db "A builder is working"
label status:in-review      5319e7 "PR open, review loop running"
label status:ready-to-merge 0e8a16 "Checks and review passed, owner merges"
label status:needs-human    d93f0b "Agents stopped and need a decision"
label status:rework         fbca04 "Owner left PR comments for agents to fix"
label priority:p0 b60205 "First"
label priority:p1 fbca04 "Next"
label priority:p2 c2e0c6 "Later"
label model:haiku  bfdadc "Mechanical edits"
label model:sonnet bfd4f2 "Normal work"
label model:opus   d4c5f9 "Hard or risky work"

gh repo edit "$repo" --delete-branch-on-merge

# A PR and a passing "check" job are required, for admins too. No approval is
# required because GitHub doesn't let an account approve its own PR.
gh api -X PUT "repos/$repo/branches/main/protection" --input - >/dev/null <<'JSON'
{
  "required_status_checks": {"strict": false, "contexts": ["check"]},
  "enforce_admins": true,
  "required_pull_request_reviews": {"required_approving_review_count": 0},
  "restrictions": null,
  "allow_force_pushes": false,
  "allow_deletions": false
}
JSON
echo "Labels and branch protection are set on $repo"
