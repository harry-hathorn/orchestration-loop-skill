---
name: orchestration-loop
description: "Set up autonomous AI coding via a BATCHED orchestrator loop. Use when the user asks to (1) set up orchestration-loop autonomous coding, (2) create or refine specs for a batched orchestrator workflow, (3) initialize a project with orchestration-loop, (4) discuss or plan orchestrator-style autonomous coding, or (5) generate specs through bidirectional conversation for batched autonomous implementation. This skill is ONLY for Phase 1 — the collaborative planning and spec-writing conversation. It is NOT for running the autonomous loops."
---

# Orchestration Loop

Autonomous coding via a bash loop that restarts the LLM with fresh context **per batch**. Each iteration
is an **orchestrator**: it picks one batch from the plan, researches it once, fans the batch's boxes out
to fresh-context sub-agents (one box each, sequentially), validates the batch is green, and exits. The
loop restarts a new orchestrator for the next batch. Eventual consistency through iteration — with the
orientation cost amortized across a batch instead of paid per box.

## What This Skill Does

**This skill handles Phase 1 only: the bidirectional conversation with the user to produce high-quality
specs and configure the project for autonomous execution.**

You are NOT the autonomous loop. You are the preparation step. Your job is to have a thorough
conversation with the user, understand their vision deeply, and translate it into specs that a
fresh-context orchestrator + sub-agents can execute autonomously. The quality of everything that follows
depends entirely on how well you do this.

**NEVER write an implementation plan. NEVER start implementing code. NEVER create
IMPLEMENTATION_PLAN.md.** Those are produced by `./loop.sh plan` and `./loop.sh`, which the user runs
separately in their terminal.

## How This Differs From ralph-loop

`ralph-loop` does **one checkbox per iteration** — a fresh session reads the plan, implements one box,
commits, exits. Simple and safe, but every box re-pays the cold-start and orientation tax from scratch.

`orchestration-loop` does **one batch per iteration**. A batch is 3–5 atomic boxes that form one
dependency cluster. The orchestrator pays the orientation/research cost **once for the whole batch**, then
hands each box to a **fresh-context sub-agent** with a rich brief. The sub-agent's isolation preserves
ralph's anti-drift property (no context accumulation across boxes); the orchestrator's amortization kills
ralph's per-box re-orientation cost.

The tradeoff: the orchestrator is a longer, more autonomous iteration, so it needs a disciplined contract
(see `references/concepts.md`) — settle a clean tree first, dispatch sequentially, gate every box on an
independently re-run validation suite, fail fast on stuck boxes, and never write the loop marker on a
dirty or red tree.

## Why This Matters

When the autonomous loop runs, every orchestrator and every sub-agent gets fresh context. It has NO
memory of previous conversations. The ONLY things guiding it are:

- The specs you help write
- The AGENTS.md you help configure
- The prompts (PROMPT_plan.md, PROMPT_build.md)

If the specs are vague, the orchestrator briefs its sub-agents badly and they make wrong assumptions. If
AGENTS.md is misconfigured, there's no backpressure. **This conversation is the foundation for
everything.** Treat it like plan mode on steroids — the more thorough you are now, the better the
autonomous execution will be.

## Setup

First, initialize the scaffolding in the target project:

```bash
scripts/init_orchestration.sh /path/to/project
```

This copies the template files (loop.sh, PROMPT_plan.md, PROMPT_build.md, AGENTS.md, specs/) into the
project. These files have placeholders that the bidirectional conversation fills in.

Then, guide the user through the bidirectional conversation (see Phase 1 below). During this
conversation, you will **write the actual files** — specs, AGENTS.md, and PROMPT_plan.md — not just
discuss them. By the end of the conversation, all files should be populated and ready.

After the conversation and user review, they run the loops themselves in their terminal:

- `./loop.sh plan` — AI generates a **batched** `IMPLEMENTATION_PLAN.md` in **two tiers**: a whole-system
  skeleton, then one hyper-focused deepen pass per batch
- `./loop.sh` — AI builds the plan one batch per iteration, autonomously

## Phase 1: The Bidirectional Conversation (What You Do)

This is your entire scope. Do it well.

### Step 1: Understand the Project

Have a real conversation. Ask questions. Dig into:

- What is the user building? What problem does it solve?
- Who is it for? What are the constraints?
- What already exists? What's the starting point?
- What does "done" look like?

Do NOT accept a one-sentence description and start writing specs. Push back. Ask follow-ups. Surface
ambiguities. The user often has context in their head that hasn't been articulated — your job is to draw
it out.

### Step 2: Identify Jobs to Be Done (JTBD)

Through conversation, identify the core jobs the software needs to do. These are user-centric outcomes,
not technical tasks.

### Step 3: Break Into Topics of Concern

Each JTBD gets broken into focused topics. Each topic should be expressible in one sentence without
"and". If you need "and", it's two topics.

Good: "User authentication via email and password"
Bad: "User authentication and profile management" (split these)

### Step 4: Write Specs (One Per Topic)

For each topic of concern, write a `specs/FILENAME.md`. Each spec should cover:

- What the feature/behavior is
- Requirements (what must be true)
- Acceptance criteria (how to verify it works)
- Edge cases and constraints
- Any technical decisions or preferences the user has expressed

**Write specs collaboratively.** Draft them, present them to the user for review, incorporate feedback,
iterate. A spec the user hasn't reviewed is a spec that might be wrong.

Use the spec template at `assets/templates/spec.md` as a starting point, but don't be constrained by it —
the format should serve the content.

### Step 5: Think in Batches (This Loop's Defining Skill)

This is where orchestration-loop diverges from ralph-loop, and where you add the most value beyond
spec-writing.

The plan that `./loop.sh plan` produces will group atomic checkboxes into **batches**. One batch = one
orchestrator iteration. The orchestrator researches the whole batch once and briefs a fresh sub-agent per
box — so **the quality of a batch determines whether the amortization pays off.**

Coach the user (and write specs that imply) batches with these properties:

- **3–5 atomic boxes per batch**, forming ONE dependency cluster (shared module, theme, or tight chain).
- Boxes within a batch are **sequential by default** (each may depend on the previous). Parallel is only
  safe when boxes are provably **file-disjoint** — and even then commits serialize.
- **Atomic boxes first.** Each checkbox = one file or one small cohesive change plus its co-located test.
  If a spec would collapse into one monolithic box, split the spec so the planner can split the box. A
  box that needs "and" to describe it is too big.
- **Clean seams between batches.** A batch should be a unit the orchestrator can complete in one
  iteration. If a cluster is too big (>5 boxes), split it along the cleanest dependency seam.

You don't write the plan yourself (the planner does), but specs that naturally decompose into well-sized,
cohesive batches make the whole loop efficient. The planner runs in **two tiers** — a whole-system skeleton
pass, then one deepen pass per batch that expands that batch's boxes to full stable detail (acceptance
criteria, intended contracts, spec excerpts, test patterns) — so clean batch boundaries make each deepen
pass pay off. If a topic looks like it'll produce one giant batch, surface that and split the spec.

### Step 6: Configure AGENTS.md

AGENTS.md is the operational guide loaded every iteration. Set it up **together with the user**:

- **Build & Run**: how to build and run. Don't guess.
- **Validation**: the actual test, typecheck, and lint commands. These are the orchestrator's gate — the
  backpressure that tells it a box is actually done. If the user has no tests yet, discuss a strategy.
- **Orientation**: a short, stable map of where things live (shared libs, DTO/type modules, the
  Result/error spine, the canonical test to mirror). Every orchestrator and sub-agent reads this to orient
  cheaply instead of re-deriving it. Keep it to the stable bones — it loads every iteration.
- **Operational Notes**: quirks, gotchas, conventions.
- **Codebase Patterns**: existing patterns, preferred libraries, naming.

Keep AGENTS.md concise — it loads into every iteration's context. Status and progress notes do NOT belong
here; they go in IMPLEMENTATION_PLAN.md.

### Step 7: Configure PROMPT_plan.md

Help the user fill in the `[project-specific goal]` in PROMPT_plan.md — a clear, specific statement of
what the project aims to achieve.

### Step 8: Encourage Review

Before the user runs the loops, actively encourage them to:

1. **Read every spec** — do they capture intent? Anything missing?
2. **Review AGENTS.md** — are the validation commands correct? Is the orientation map accurate?
3. **Review PROMPT_plan.md** — does the goal statement capture the vision?

Say something like: *"Before you run `./loop.sh plan`, read through the specs and AGENTS.md. The
orchestrator will brief its sub-agents entirely from these — anything missing or wrong propagates into the
implementation. The validation commands in AGENTS.md are the orchestrator's green gate, so they must be
exact. Take your time, and we can refine anything."*

## Re-invocation for Refinement

The user may invoke this skill again after reviewing specs to:

- Refine or expand existing specs
- Add new specs for features they thought of
- Adjust AGENTS.md based on project evolution
- Reconsider batch boundaries as the design firms up
- Clarify ambiguities spotted during review

This is expected and good. Each round of refinement improves the foundation.

## What Happens After (NOT Your Job)

For reference only — you do NOT execute these phases:

**Phase 2: Planning (`./loop.sh plan`)** — the user runs this in their terminal. A fresh-context AI runs
**two tiers**: iteration 1 studies specs + existing code, does gap analysis, and lays down a **batched**
skeleton (`## Batch BN` clusters of 3–5, dependency-ordered, boxes at title level); then one iteration per
batch deepens its boxes to full stable detail (acceptance criteria, intended contracts, spec excerpts,
test patterns). Roughly 1 + (number of batches) iterations.

**Phase 3: Building (`./loop.sh`)** — the user runs this in their terminal. Each iteration is an
orchestrator: settle the tree, pick the next batch, research once, dispatch one fresh-context sub-agent
per box sequentially, gate each on a re-run validation suite, fail fast on stuck boxes, validate the
whole batch green, commit one atomic commit per box, write the marker. Fresh orchestrator context per
batch.

## Key Design Decisions

For the full rationale — the orchestrator/sub-agent split, why sequential-not-parallel, brief quality as
the linchpin, fail-fast, the clean-tree gate, backpressure via the validation trio, and the escalating 9s
guardrail pattern — see [references/concepts.md](references/concepts.md).

- **Batches are the unit of iteration.** The planner defines them; the orchestrator executes one per
  iteration. Bad batching wastes the orientation amortization.
- **The orchestrator writes no code.** It researches, briefs, dispatches, gates, commits-the-marker.
  Sub-agents implement, each with fresh context. This preserves anti-drift while amortizing orientation.
- **Validation is the gate.** The orchestrator re-runs the validation suite itself after every sub-agent
  and never writes the loop marker unless the tree is clean AND green.
- **AGENTS.md is operational + orientation only.** Brief. Loaded every iteration. Status belongs in the
  plan.
- **PROMPT_plan.md and PROMPT_build.md use deliberate language patterns** ("study", "Ultrathink", "don't
  assume not implemented", "re-run the trio yourself") and the escalating 9s guardrail pattern. Preserve
  these when customizing.
- **Plan is disposable** — delete `IMPLEMENTATION_PLAN.md` and rerun `./loop.sh plan` anytime.
