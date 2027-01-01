#!/usr/bin/env python3
"""Print the tasks agents may start now, best first, as JSON.

Exits 0 if there is at least one and 1 if there is none, so a schedule can use it
as a precheck and skip the run without spending tokens. Exits 2 on errors.
"""
import json
import re
import subprocess
import sys

OWNER = "maixuanbach174"
REPO = f"{OWNER}/mlsys-journey"
MAX_ACTIVE = 2
ACTIVE = {"status:in-progress", "status:in-review"}
STARTABLE = {"status:rework", "status:ready"}
PRIORITIES = ["priority:p0", "priority:p1", "priority:p2"]
MODELS = {
    "model:haiku": "claude-haiku-5-5",
    "model:sonnet": "claude-sonnet-5-6",
    "model:opus": "claude-opus-5-6",
}


def blockers(body):
    """Issue numbers under 'Blocked by', or None if that section is missing or unclear."""
    match = re.search(r"^### Blocked by[ \t]*\r?\n(.*?)(?=^### |\Z)", body or "", re.M | re.S)
    if not match:
        return None
    text = match.group(1).strip()
    if text.lower() == "none":
        return []
    if not re.fullmatch(r"#\d+(?:[\s,]+#\d+)*", text):
        return None
    return [int(n) for n in re.findall(r"#(\d+)", text)]


def select(issues, is_done, warn=lambda message: None):
    """Pick startable tasks. Anything unclear is skipped with a warning, never guessed."""
    tasks, active = [], 0
    for issue in issues:
        if issue["author"]["login"] != OWNER:
            continue
        labels = {label["name"] for label in issue["labels"]}
        statuses = {label for label in labels if label.startswith("status:")}
        if statuses & ACTIVE:
            active += 1
            continue
        if not statuses & STARTABLE:
            continue

        number = issue["number"]
        models = [MODELS[label] for label in MODELS if label in labels]
        blocked_by = blockers(issue["body"])
        if len(statuses) != 1:
            warn(f"#{number}: needs exactly one status label")
        elif len(models) != 1:
            warn(f"#{number}: needs exactly one model label")
        elif blocked_by is None:
            warn(f"#{number}: 'Blocked by' must be 'none' or a list like '#12, #15'")
        elif all(is_done(n) for n in blocked_by):
            rework = "status:rework" in statuses
            rank = next((i for i, p in enumerate(PRIORITIES) if p in labels), len(PRIORITIES))
            tasks.append((not rework, rank, number, {
                "number": number,
                "title": issue["title"],
                "model": models[0],
                "rework": rework,
            }))
    tasks.sort(key=lambda task: task[:3])
    return [task[3] for task in tasks[:max(0, MAX_ACTIVE - active)]]


def gh(*args):
    result = subprocess.run(["gh", *args, "-R", REPO], capture_output=True, text=True, timeout=45)
    if result.returncode:
        raise RuntimeError(result.stderr.strip())
    return json.loads(result.stdout)


def is_done(number):
    """A blocker counts as done only when closed as completed, which merging its PR does."""
    issue = gh("issue", "view", str(number), "--json", "state,stateReason")
    return issue["state"] == "CLOSED" and issue["stateReason"] == "COMPLETED"


def main():
    try:
        issues = gh("issue", "list", "--state", "open", "--author", OWNER, "--limit", "500",
                    "--json", "number,title,body,author,labels")
        tasks = select(issues, is_done, lambda message: print(message, file=sys.stderr))
    except (RuntimeError, OSError, subprocess.TimeoutExpired) as error:
        print(f"error: {error}", file=sys.stderr)
        return 2
    print(json.dumps(tasks, indent=2))
    return 0 if tasks else 1


if __name__ == "__main__":
    sys.exit(main())
