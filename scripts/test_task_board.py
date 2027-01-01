import contextlib
import io
import unittest
from unittest import mock

import task_board
from next_task import OWNER
from task_board import board


def issue(number, *labels, author=OWNER):
    return {
        "number": number,
        "title": f"Task {number}",
        "author": {"login": author},
        "labels": [{"name": label} for label in labels],
    }


class TaskBoard(unittest.TestCase):
    def test_one_line_per_issue_with_priority(self):
        issues = [issue(1, "status:ready"), issue(2, "status:ready", "priority:p2"),
                  issue(3, "status:ready", "priority:p0", "model:opus")]
        self.assertEqual(board(issues), "ready\n  #3 Task 3 [p0]\n  #2 Task 2 [p2]\n  #1 Task 1 [no priority]")

    def test_group_order(self):
        order = ["needs-human", "ready-to-merge", "draft", "in-review", "in-progress", "rework", "ready"]
        issues = [issue(n, f"status:{name}") for n, name in enumerate(reversed(order), 1)]
        headings = [line for line in board(issues).splitlines() if line and not line.startswith(" ")]
        self.assertEqual(headings, order)

    def test_empty_groups_are_not_printed(self):
        self.assertEqual(board([issue(1, "status:draft")]), "draft\n  #1 Task 1 [no priority]")
        self.assertEqual(board([]), "")

    def test_missing_or_several_statuses_are_listed_once(self):
        issues = [issue(1, "priority:p1"), issue(2, "status:ready", "status:draft"), issue(3, "status:typo")]
        self.assertEqual(board(issues), "Check labels\n  #1 Task 1 [p1]\n"
                                        "  #2 Task 2 [no priority]\n  #3 Task 3 [no priority]")

    def test_only_the_owners_issues(self):
        self.assertEqual(board([issue(1, "status:ready", author="stranger"), issue(2, author="stranger")]), "")

    def test_gh_failure_exits_2(self):
        stderr = io.StringIO()
        with mock.patch.object(task_board, "gh", side_effect=RuntimeError("no auth")), \
                contextlib.redirect_stderr(stderr):
            self.assertEqual(task_board.main(), 2)
        self.assertEqual(stderr.getvalue(), "error: no auth\n")


if __name__ == "__main__":
    unittest.main()
