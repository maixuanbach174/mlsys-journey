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

# The site. Its dependencies are installed when the lockfile changed since the last install.
export ASTRO_TELEMETRY_DISABLED=1
check_site() {
    local wanted
    wanted=$(cat site/.nvmrc)
    if ! command -v node >/dev/null; then
        fail "Node is missing. The site needs Node $wanted: run 'nvm install $wanted'"
        return
    fi
    if ! node -e '
        const parse = (v) => v.trim().replace(/^v/, "").split(".").map(Number);
        const [have, want] = process.argv.slice(1).map(parse);
        const diff = have.map((n, i) => n - want[i]).find((d) => d !== 0) || 0;
        process.exit(diff < 0 ? 1 : 0);
    ' "$(node -v)" "$wanted"; then
        fail "Node $(node -v) is too old. The site needs Node $wanted or newer: run 'nvm install $wanted'"
        return
    fi
    if ! cmp -s site/package-lock.json site/node_modules/.installed-lock.json; then
        (cd site && npm ci --no-audit --no-fund && cp package-lock.json node_modules/.installed-lock.json) \
            || { fail "site dependencies"; return; }
    fi
    (cd site && npm run build) || fail "site build"
    (cd site && npm test) || fail "site tests"
}
check_site

[ "$failed" -eq 0 ] && echo "All checks passed"
exit "$failed"
