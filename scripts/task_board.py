#!/usr/bin/env python3
"""Print the owner's open issues grouped by status label, those needing the owner first.

Exits 2 if gh fails.
"""
import subprocess
import sys

from next_task import OWNER, PRIORITIES, gh

GROUPS = ["needs-human", "ready-to-merge", "draft", "in-review", "in-progress", "rework", "ready"]
CHECK = "Check labels"


def board(issues):
    """The board as text. An issue without exactly one known status goes under CHECK."""
    groups = {name: [] for name in [*GROUPS, CHECK]}
    for issue in issues:
        if issue["author"]["login"] != OWNER:
            continue
        labels = {label["name"] for label in issue["labels"]}
        statuses = [label.removeprefix("status:") for label in labels if label.startswith("status:")]
        group = statuses[0] if len(statuses) == 1 and statuses[0] in GROUPS else CHECK
        rank, priority = next(((i, p) for i, p in enumerate(PRIORITIES) if p in labels),
                              (len(PRIORITIES), "no priority"))
        line = f"  #{issue['number']} {issue['title']} [{priority.removeprefix('priority:')}]"
        groups[group].append((rank, issue["number"], line))

    return "\n\n".join(
        "\n".join([name, *(line for _, _, line in sorted(rows))])
        for name, rows in groups.items() if rows
    )


def main():
    try:
        issues = gh("issue", "list", "--state", "open", "--author", OWNER, "--limit", "500",
                    "--json", "number,title,author,labels")
    except (RuntimeError, OSError, subprocess.TimeoutExpired) as error:
        print(f"error: {error}", file=sys.stderr)
        return 2
    text = board(issues)
    if text:
        print(text)
    return 0


if __name__ == "__main__":
    sys.exit(main())
