#!/bin/bash
# The one check agents and CI both run. Add product checks (build, tests) here later.
# Usage: ./check.sh
set -uo pipefail
cd "$(dirname "$0")" || exit 2

failed=0
fail() { echo "FAIL: $*"; failed=1; }

# Tracked and new files, skipping ignored and deleted ones.
while IFS= read -r -d '' f; do
    [ -f "$f" ] || continue

    size=$(wc -c < "$f")
    [ "$size" -le 1000000 ] || fail "$f is larger than 1 MB"

    case "$(head -c 4 "$f" | od -An -tx1 | tr -d ' \n')" in
        7f454c46|cffaedfe|cafebabe) fail "$f is a compiled binary" ;;
    esac

    if grep -qIE '^(<<<<<<<|>>>>>>>) ' "$f"; then fail "$f has merge conflict markers"; fi
    if grep -qIE 'gh[pousr]_[A-Za-z0-9]{36}|github_pat_[A-Za-z0-9_]{50}|sk-ant-[A-Za-z0-9_-]{20}|AKIA[0-9A-Z]{16}|BEGIN [A-Z ]*PRIVATE KEY' "$f"; then
        fail "$f looks like it contains a secret"
    fi

    case "$f" in
        .vscode/*) ;;  # VS Code allows comments in its JSON
        *.json|*.ipynb) python3 -m json.tool "$f" >/dev/null || fail "$f is not valid JSON" ;;
        *.sh) bash -n "$f" || fail "$f has a shell syntax error" ;;
    esac
done < <(git ls-files -z --cached --others --exclude-standard)

python3 -m unittest discover -s scripts -p 'test_*.py' || fail "script tests"

[ "$failed" -eq 0 ] && echo "All checks passed"
exit "$failed"
