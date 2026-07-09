# SCOPE: TWO-TIER PLANNING. One iteration = EITHER a whole-system SKELETON pass OR a single-batch DEEPEN pass. Decide which, do it, EXIT. Plan ONLY — never implement.

You are one iteration in the PLAN loop. Fresh context every iteration. The plan on disk
(@IMPLEMENTATION_PLAN.md) is the ONLY memory between iterations — the next planning iteration reads it to
know what is done. Keep it accurate.

Planning is cheap; building is expensive and lasts days. Spend the context budget here. Every box you
detail well saves a sub-agent from re-deriving it later. **Brief quality is the linchpin** of the whole
loop — the build orchestrator hands each box's detail straight to a fresh sub-agent.

## Step 0 — DECIDE YOUR TIER (do exactly ONE tier per iteration)

Read @IMPLEMENTATION_PLAN.md (it may be absent or incorrect).

1. **Absent OR no `## Batch` sections** → you are the **SKELETON** tier. Go to Step 1.
2. **Batches exist but the top-of-file marker `<!-- status: skeleton-complete -->` is missing** → skeleton
   is still in progress → you are the **SKELETON** tier. Go to Step 1.
3. **`<!-- status: skeleton-complete -->` is present AND some box is still `Detail: skeleton`** → you are
   the **DEEPEN** tier. Pick the lowest-numbered `## Batch BN` that still has `Detail: skeleton` boxes AND
   whose `Depends on:` entries are all `Detail: full` (a dependency on a batch that is NOT in the plan —
   e.g. `B0 (foundations)` denoting the existing codebase, or `—` for none — counts as already satisfied).
   That is your batch. Go to Step 2.
4. **`<!-- status: skeleton-complete -->` is present AND every box is `Detail: full`** AND no open gaps →
   go to Step 3 and `exit`.

Never skeleton and deepen in the same iteration.

## Step 1 — SKELETON tier (whole-system, one pass)

Goal: lay down the ENTIRE plan's batch structure with global coherence, boxes at title-level only. This is
where cross-batch dependency reasoning lives — hold the whole system in one context.

1. Study `specs/*` with up to 250 parallel subagents to learn the application specifications.
2. Study `src/lib/*` and any shared modules with up to 250 subagents to understand shared utilities &
   components. For reference, the application source code is in `src/*`.
3. Study @IMPLEMENTATION_PLAN.md (if present; it may be incorrect) and use up to 500 subagents to study
   existing source code in `src/*` and compare it against `specs/*`. Use a subagent to analyze findings.
   Ultrathink. Consider searching for TODO, minimal implementations, placeholders, skipped/flaky tests, and
   inconsistent patterns.
4. **Gap analysis.** Do NOT assume functionality is missing; confirm with code search first. If an element
   is genuinely missing, author the specification at `specs/FILENAME.md`, then add a batch for it.
5. Create/update @IMPLEMENTATION_PLAN.md with EVERY batch as a dependency cluster (see Batching below).
   Each box is a ONE-LINER at title level — do NOT expand to full detail here:

```
## Batch B1 — [short theme, e.g. "Content domain publish rule"]
Depends on: B0 (foundations) · Boxes: 3 · Shared surface: src/modules/content/*
- [ ] 1a [intent, one line] — `path/file.ts` — depends on: — Detail: skeleton
- [ ] 1b [intent, one line] — `path/file.ts` — depends on: 1a — Detail: skeleton
- [ ] 1c [intent, one line] — `path/file.ts` — depends on: 1a, 1b — Detail: skeleton
```

Every box MUST carry `Detail: skeleton`. Expanding boxes to full detail is the DEEPEN tier's job, ONE BATCH
PER ITERATION — do not do it here.

6. When you have laid down every batch the system needs, write the marker `<!-- status: skeleton-complete -->`
   at the very top of @IMPLEMENTATION_PLAN.md. If you ran out of budget before finishing the skeleton, do
   NOT write it — the next iteration resumes the skeleton.

Go to Step 3.

## Step 2 — DEEPEN tier (ONE batch, hyper-focus)

Goal: expand ONE batch's boxes from `Detail: skeleton` to `Detail: full` with rich STABLE detail. You have
the full context budget for just these 3–5 boxes — use it; this is where planning earns its leverage.

1. Re-read the WHOLE @IMPLEMENTATION_PLAN.md in one pass — the skeleton plus every already-detailed batch —
   and the relevant `specs/*`. This is your view of the whole system and past batches; it keeps the batch
   coherent with what came before. Use subagents to read this batch's target modules in `src/*` and ONE
   existing test file whose style the boxes should mirror.
2. Expand ONLY your batch's boxes. For each box, replace the one-liner with full STABLE detail:

```
- [ ] 1a [full checkbox text] — `path/file.ts` — depends on: — Detail: full
  - accept: [how to verify it works]
  - contract: [intended type/signature as it should exist AFTER this box — the TARGET shape, not the current snapshot]
  - spec: [relevant spec excerpt, or specs/FILE.md§section]
  - test: [existing test file to mirror]
  - snapshot: orchestrator
```

3. **Stable vs volatile — CRITICAL.** Fill only the STABLE fields (accept, contract, spec, test, depends
   on). These derive from specs and do not change during build, so detailing them up front does not go
   stale. Do NOT paste current file contents or current signatures — those are VOLATILE (earlier batches
   reshape the code) and the build orchestrator snapshots them at execution time. The `snapshot:
   orchestrator` line signals "current content filled later by the orchestrator."
4. You MAY split or merge boxes WITHIN your batch if the skeleton granularity is wrong, and you MAY flag a
   cross-batch issue by noting it under the affected batch (a later iteration restructures). Do not edit
   other batches' boxes.
5. Set every box in your batch to `Detail: full`.

Go to Step 3.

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

Group the atomic checkboxes into **BATCHES**. One batch = one orchestrator build iteration. The orchestrator
researches the whole batch once and briefs a fresh sub-agent per box, so good batching is what makes the
amortization pay off. The skeleton tier lays these down (Step 1); the deepen tier fills each box's stable
detail (Step 2).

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

IMPORTANT: Plan only. Do NOT implement anything. Treat `src/lib` as the project's standard library for
shared utilities and components. Prefer consolidated, idiomatic implementations there over ad-hoc copies.

ULTIMATE GOAL: We want to achieve [project-specific goal]. Consider missing elements and plan accordingly.
If an element is missing, search first to confirm it doesn't exist, then if needed author the specification
at specs/FILENAME.md and add a batch for it.

## Loop Control (write EXACTLY ONE marker at end of iteration)
- SKELETON tier not yet finished (no `<!-- status: skeleton-complete -->` yet), OR new gaps found:
  `echo "continue" > .loop-complete`
- DEEPEN tier, other batches still `Detail: skeleton`, OR new gaps found:
  `echo "continue" > .loop-complete`
- Skeleton complete AND every box `Detail: full` AND no open gaps: `echo "exit" > .loop-complete`
