# CUDA learning site: functional spec

Status: draft v1, 2027-01-01

## Goal

An interactive CUDA course, written by someone learning it in public, where a learner
can see what each thread does, then run the code on a real GPU.

## Decisions

| Topic | Decision |
|---|---|
| Priority | Learners first. Recruiters get one dedicated page. |
| Scope | Phase 1 only. Phases 2–5 appear only as a roadmap. |
| Language | English. |
| Content | Notes are drafts. Each chapter is technically reviewed before publishing. |
| Running code, R1 | Learners run it in their own Colab. |
| Running code, R3 | Managed GPU sandbox (proposed, not yet agreed). |

## Releases

| Release | Outcome |
|---|---|
| R1 | Chapters 1–3 are public, with one visualization and "Open in Colab" |
| R2 | Every published chapter has a visualization |
| R3 | Approved learners run CUDA inside the site |

---

## R1: Public site

### F1. Chapter pages
As a learner, I want to read a chapter as a web page, so I can study without cloning the repo.

- AC1: Pages are generated from the Markdown in `phase1/notes/`. Content is not copied elsewhere.
- AC2: Code, tables and images render correctly on desktop and at 375 px width.
- AC3: Each page has a table of contents and previous/next links.
- AC4: No page requires login.

### F2. Publishing and review status
As the author, I want to control what is public, so unfinished or unchecked notes don't mislead learners.

- AC1: Each chapter has a status: `planned`, `draft` or `reviewed`.
- AC2: `planned` chapters appear in the roadmap, but have no page.
- AC3: `draft` chapters are not publicly reachable.
- AC4: `reviewed` chapters show their last review date.
- AC5: Merging to `main` publishes the site with no manual step. A failed build leaves the live site unchanged.
- AC6: Each page has a "Report a mistake" link that opens a GitHub issue naming the chapter.

### F3. Code with recorded results
As a learner, I want to see a kernel and its real output, so I know what to expect before running it.

- AC1: Source shown on the page comes from the `.cu` file in the repo.
- AC2: Recorded output shows GPU, input size, date and source commit.
- AC3: If the source changed after the recording, the page marks the output as outdated.
- AC4: Kernels that are still TODO are not shown as finished.

### F4. Open in Colab
As a learner, I want to run an example on a GPU for free, without asking for access.

- AC1: Each runnable example has an "Open in Colab" button.
- AC2: On a T4 runtime, "Run all" on a fresh notebook compiles and runs the example with no edits.
- AC3: Without a GPU runtime, the notebook says how to enable one.
- AC4: The notebook contains none of the author's credentials or account details.

### F5. Thread index explorer
As a learner, I want to see which thread handles which element, so I understand
`blockIdx.x * blockDim.x + threadIdx.x`.

- AC1: The learner can change `n`, `blockDim.x` and `gridDim.x` within small display limits.
- AC2: Selecting a thread shows its `blockIdx.x`, `threadIdx.x`, `idx` and the array element it touches.
- AC3: Threads with `idx >= n` are marked as skipped by the bounds check.
- AC4: If `gridDim.x * blockDim.x < n`, the unprocessed elements are highlighted with an explanation.
- AC5: It works by keyboard, and does not rely on colour alone.
- AC6: The index logic has automated tests.

### F6. Roadmap and results page
As a recruiter, I want to see what the author built, so I can judge their skill quickly.

- AC1: One page links to finished kernels, benchmarks and the GitHub repo.
- AC2: It separates finished work from planned work.
- AC3: It states which parts were AI-assisted.

### R1 release checklist
- [ ] Chapters 1 and 2 corrected and reviewed
- [ ] Chapter 3 written, including 2D/3D indexing
- [ ] `gray_convert.cu` buffer sizes and correctness check fixed
- [ ] `vector_add` and `gray_convert` outputs recorded on a T4
- [ ] `os-kernel.png` rights confirmed, or image redrawn
- [ ] Repo public on GitHub

### Out of scope for R1
Accounts, comments, quizzes, running code inside the site, 3D graphics, other languages.

---

## R2: Visualizations (outline)

- V1: Amdahl's Law sliders (ch. 1, 2D)
- V2: Async CPU/GPU timeline, with and without synchronize (ch. 1, 2D)
- V3: `malloc → memcpy → kernel → memcpy → free` stepper (ch. 2, 2D)
- V4: `void**` memory diagram (ch. 2, 2D)
- V5: Grid → block → thread explorer (ch. 3, 3D)
- V6: RGB to gray memory access (ch. 3, 2D)

## R3: CUDA playground (outline)

Flow: request access → author approves → edit → run → see output and timing.

- Every submission is treated as hostile, including those from approved users.
- Each run compiles and executes in a fresh sandbox, with no network and no secrets.
- Time, memory and output are capped. There are per-user quotas, a global budget and a kill switch.
- A written threat model is approved before launch.

Detailed ACs are written once R1 is live and the hosting choice is agreed.
