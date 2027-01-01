import unittest

from next_task import OWNER, blockers, select


def issue(number, *labels, blocked="none", author=OWNER):
    return {
        "number": number,
        "title": f"Task {number}",
        "author": {"login": author},
        "labels": [{"name": label} for label in labels],
        "body": f"### Goal\n\nx\n\n### Blocked by\n\n{blocked}\n\n### Out of scope\n\n_No response_",
    }


def ready(number, *labels, **kwargs):
    return issue(number, "status:ready", "model:sonnet", *labels, **kwargs)


def numbers(issues, done=(), warn=lambda message: None):
    return [task["number"] for task in select(issues, lambda n: n in done, warn)]


class NextTask(unittest.TestCase):
    def test_priority_then_oldest(self):
        self.assertEqual(numbers([ready(3, "priority:p1"), ready(2, "priority:p1")]), [2, 3])
        self.assertEqual(numbers([ready(1), ready(2, "priority:p2"), ready(3, "priority:p0")]), [3, 2])

    def test_rework_comes_first(self):
        rework = issue(9, "status:rework", "model:opus")
        self.assertEqual(numbers([ready(1, "priority:p0"), rework]), [9, 1])

    def test_waits_for_blockers(self):
        task = ready(5, blocked="#1, #2")
        self.assertEqual(numbers([task], done={1}), [])
        self.assertEqual(numbers([task], done={1, 2}), [5])

    def test_active_tasks_use_slots(self):
        tasks = [ready(1), ready(2), issue(3, "status:in-progress")]
        self.assertEqual(numbers(tasks), [1])
        self.assertEqual(numbers(tasks + [issue(4, "status:in-review")]), [])

    def test_ignores_strangers_and_unapproved(self):
        self.assertEqual(numbers([ready(1, author="stranger"), issue(2, "status:draft", "model:haiku")]), [])

    def test_unclear_tasks_are_skipped_with_a_warning(self):
        warnings = []
        unclear = [issue(1, "status:ready"), ready(2, "model:opus"), ready(3, blocked="after the login work"),
                   ready(4, "status:draft")]
        self.assertEqual(numbers(unclear, warn=warnings.append), [])
        self.assertEqual(len(warnings), 4)

    def test_blocked_by_parsing(self):
        self.assertIsNone(blockers("no such section"))
        self.assertIsNone(blockers(None))
        self.assertEqual(blockers("### Blocked by\r\n\r\n#1, #22"), [1, 22])


if __name__ == "__main__":
    unittest.main()
