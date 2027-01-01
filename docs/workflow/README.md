# How work flows

The owner defines and merges. Agents build and review. GitHub Issues are the source of truth;
Orca's own task list only tracks the current run.

| Status label | Meaning | Set by |
|---|---|---|
| `status:draft` | Being written, agents ignore it | issue form, task master |
| `status:ready` | Approved, agents may start it | **owner only** |
| `status:in-progress` | A builder is working | coordinator |
| `status:in-review` | PR open, review loop running | coordinator |
| `status:ready-to-merge` | Checks and review passed | coordinator |
| `status:needs-human` | Agents stopped, the last comment says why | coordinator |
| `status:rework` | Owner left comments on the PR for agents to fix | **owner only** |

An issue has exactly one status. Merging its PR closes it, which unblocks tasks that depend on it.

Every ready task also needs one model label (`model:haiku`, `model:sonnet`, `model:opus`) and should have
a priority (`priority:p0` is first). Milestones group tasks by release; they don't affect the order.

## Owner
1. Create an issue with the "Agent task" form, or draft one with the task master.
2. Check the criteria, model and priority, then replace `status:draft` with `status:ready`.
3. At `status:ready-to-merge`, read the PR and merge it. For changes, comment on the PR and set `status:rework`.
4. At `status:needs-human`, answer on the issue, then set `status:ready` (no PR yet) or `status:rework`.

## Limits
- Two active tasks at most (`MAX_ACTIVE` in `scripts/next_task.py`).
- Two fix rounds per review, then `status:needs-human`.

`scripts/next_task.py` decides what can start: it checks author, status, model, priority, blockers and free slots.

To reuse this in another project, see [setup.md](setup.md).
