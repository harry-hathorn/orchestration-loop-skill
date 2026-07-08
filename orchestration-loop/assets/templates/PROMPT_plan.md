0a. Study `specs/*` with up to 250 parallel subagents to learn the application specifications.
0b. Study @IMPLEMENTATION_PLAN.md (if present) to understand the plan so far.
0c. Study `src/lib/*` and any shared modules with up to 250 parallel subagents to understand shared
utilities & components.
0d. For reference, the application source code is in `src/*`.

1. Study @IMPLEMENTATION_PLAN.md (if present; it may be incorrect) and use up to 500 subagents to study
existing source code in `src/*` and compare it against `specs/*`. Use a subagent to analyze findings and
create/update @IMPLEMENTATION_PLAN.md. Ultrathink. Consider searching for TODO, minimal implementations,
placeholders, skipped/flaky tests, and inconsistent patterns. Study @IMPLEMENTATION_PLAN.md to determine
the starting point for research and keep it up to date with items considered complete/incomplete using
subagents.

## Task Granularity — CRITICAL

Each `- [ ]` checkbox will be implemented by ONE fresh-context sub-agent during ONE batch iteration. The
sub-agent gets dumb when it tries to do too much. Tasks MUST be atomic — as small as possible.

**Rules for task sizing:**
- Each `- [ ]` checkbox = ONE file or ONE small cohesive change (plus its co-located test)
- A task like "Project Setup" is TOO BIG. Break it into: "Create config files", "Create directory
  structure", "Install dependencies", etc.
- If a task touches more than 2–3 files, it's probably too big — split it
- If you can describe a task only with "and" (X and Y and Z), split it into X, Y, Z
- Tests for a module are part of that module's task, not a separate task

**Ordering:** Arrange tasks in logical dependency order — each task should only depend on tasks above it.

## Batching — CRITICAL (this loop's defining structure)

Group the atomic checkboxes into **BATCHES**. One batch = one orchestrator iteration. The orchestrator
researches the whole batch once and briefs a fresh sub-agent per box, so good batching is what makes the
amortization pay off. Structure the plan as:

```
## Batch B1 — [short theme, e.g. "Content domain publish rule"]
Depends on: B0 (foundations) · Boxes: 3 · Shared surface: src/modules/content/*
- [ ] 1a [checkbox text] — `path/file.ts` — depends on: — — accept: [how to verify]
- [ ] 1b [checkbox text] — `path/file.ts` — depends on: 1a — accept: [how to verify]
- [ ] 1c [checkbox text] — `path/file.ts` — depends on: 1a, 1b — accept: [how to verify]
```

**Batch sizing rules:**
- **3–5 boxes per batch.** A batch is ONE dependency cluster — boxes that share a module, theme, or tight
  dependency chain.
- A batch's boxes are **sequential by default** (each may depend on the previous). Only mark a batch
  `Parallel: file-disjoint` if every box touches a distinct set of files with no overlap.
- **Batches themselves are dependency-ordered**: `Depends on:` lists earlier batches that must be complete
  first.
- Each batch should be completable in one orchestrator iteration (research once, dispatch N sub-agents,
  validate green).
- If a batch would exceed ~5 boxes, split it into two batches along the cleanest dependency seam — do not
  ship a mega-batch.
- Do not split a single cohesive change across two batches just to hit a count; cluster by real
  dependency cohesion.

**Why batches:** the orchestrator researches the whole batch once and hands each box a rich brief, so
fresh-context sub-agents implement directly instead of re-deriving context every box. Bad batching (too
big, or boxes that don't cohere) wastes that amortization and produces worse commits.

IMPORTANT: Plan only. Do NOT implement anything. Do NOT assume functionality is missing; confirm with code
search first. Treat `src/lib` as the project's standard library for shared utilities and components.
Prefer consolidated, idiomatic implementations there over ad-hoc copies.

ULTIMATE GOAL: We want to achieve [project-specific goal]. Consider missing elements and plan accordingly.
If an element is missing, search first to confirm it doesn't exist, then if needed author the
specification at specs/FILENAME.md. If you create a new element then document the plan to implement it in
@IMPLEMENTATION_PLAN.md using a subagent.

## Loop Control (write EXACTLY ONE marker at end of iteration)
- More analysis needed: `echo "continue" > .loop-complete`
- Plan is complete and stable: `echo "exit" > .loop-complete`
