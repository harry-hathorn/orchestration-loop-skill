# Orchestration Loop — Concepts

The design rationale behind orchestration-loop. Read this to understand *why* the contract in
`PROMPT_build.md` is shaped the way it is, and to make good judgment calls when the loop hits edge cases.

## The problem this solves

A naive autonomous loop does **one task per fresh session**: read the plan, implement one box, commit,
exit, restart. It's simple and safe — each box gets a clean context, so no drift accumulates. But every
box re-pays two costs from scratch:

1. **Cold start** — loading the system prompt, AGENTS.md, skills, MCP servers, project context.
2. **Orientation** — reading the plan, finding the next task, re-deriving where the DTOs/types/conventions
   live, re-extracting the relevant spec rules.

These costs are **stable** (they change slowly) and **shared** (every box in a cluster needs roughly the
same map), yet the one-box-per-session loop pays them in full, every time. Empirically they can dominate:
well over half of an iteration's wall-clock can be orientation and re-reading, with the actual
implementation a minority.

The binding constraint is usually **not** the raw context-window size — it's the *quality* cost of a long
single session (attention dilution, half-remembered decisions) plus the per-restart re-orientation tax.

## The split: orchestrator + fresh-context sub-agents

Separate the two things that have opposite economics:

| | Expensive? | Scope | Stable? |
|---|---|---|---|
| **Understanding** (plan, type map, conventions, specs, tree state) | yes | shared across the batch | yes — changes slowly |
| **Implementing one box** (write + validate + commit) | yes | per-box | must be isolated |

- The **orchestrator** pays the *understanding* cost **once per batch** and writes no code.
- Each **box** runs in a **fresh sub-agent** that holds only its own work — preserving the anti-drift
  property of the one-box loop.
- A sub-agent returns only its **final summary** to the orchestrator, so the orchestrator's context grows
  by ~one paragraph per box, not by the sub-agent's full transcript. That's what makes a multi-box batch
  viable in a single session.

**The orchestrator writes no production or test code.** This is the load-bearing rule. If the orchestrator
starts implementing, you've reintroduced exactly the long-session drift the design exists to prevent. The
orchestrator only: settles the tree, orients, researches, briefs, dispatches, gates, updates the plan,
writes the marker.

## Why sequential, not parallel

The intuitive appeal of "fan out all the boxes at once" is a trap for most real batches. Boxes in a
dependency cluster usually:

- **Share files** (a domain's `entities.ts`, a barrel `index.ts`, shared fixtures).
- **Share a dependency chain** (box 3 wires what boxes 1–2 built).
- **Share the validation suite**, which is repo-global — you can't meaningfully validate box A's change
  while box B is mid-edit in the same tree.
- **Race on the git tree** if two sub-agents edit and commit concurrently.

So the default is **sequential**: dispatch one sub-agent, wait for it to commit green, gate, then the next.
You still get the win — orientation amortized, one cold start per batch — because the amortization is the
point, not the parallelism.

**Parallel is only safe when boxes are provably file-disjoint** (e.g., a presentational UI component vs.
an unrelated API function). Even then, commits must serialize (one sub-agent commits at a time), so the
speedup is partial. If you do run a file-disjoint batch in parallel, the planner marks it
`Parallel: file-disjoint` and the orchestrator verifies disjointness before fanning out.

## Brief quality is the linchpin

A sub-agent does **not** inherit the orchestrator's research; it gets only the prompt the orchestrator
writes. This is the single biggest determinant of whether the design pays off:

- **Thin brief** ("implement box 1a, see the plan") → the sub-agent re-explores everything → you've added
  an orchestration layer for *no* gain, possibly worse than the one-box loop.
- **Rich brief** (exact target paths + their current content, precise type/signature shapes, the spec
  excerpt, the test/fixture pattern to mirror, the validation commands) → the sub-agent implements
  directly, skipping exploration.

The orchestrator's research pass exists to *produce these briefs*. If the research doesn't end up in the
briefs, the research was wasted. Most of a brief's stable content is now produced up front by the plan's
deepen tier (see [Two-tier planning](#two-tier-planning--stable-vs-volatile-detail) below); the
orchestrator's job is to carry that through and add the live snapshot.

## Two-tier planning & stable vs volatile detail

The plan loop runs in two tiers, for the same reason the rest of the design is split: spend cheap thinking
early to save expensive building later.

- **Tier 1 — skeleton (one iteration, whole system).** A fresh-context pass lays down every batch's
  structure — themes, dependency order, shared surfaces, box titles — in a single context. Holding the
  whole system at once is what keeps cross-batch decisions coherent (where the error/Result spine lives,
  which DTO is shared, how the dependency chain orders). Boxes stay at title level (`Detail: skeleton`).
- **Tier 2 — deepen (one iteration per batch).** Each subsequent iteration takes ONE batch and spends its
  full context budget expanding those 3–5 boxes to rich detail: acceptance criteria, intended
  type/signature contracts, spec excerpts, the test pattern to mirror (`Detail: full`). Hyper-focus per
  batch is the point — instead of spreading one iteration's budget across every batch (shallow
  everywhere), each batch gets a dedicated deep pass.

The detail produced here is exactly what a brief needs, so the orchestrator's research pass shrinks to
verifying and snapshotting rather than writing briefs from scratch.

**Stable vs volatile — why this doesn't go stale.** Detailing every batch up front would be wasteful if it
went stale: by the time batch 6 runs, batches 1–5 have reshaped the code. The split that prevents this:

- **Stable detail** (acceptance criteria, intended contracts, spec excerpts, test patterns, dependency
  wiring) derives from specs, which do not change during build. Safe to write up front for every batch.
- **Volatile detail** (current file contents, current signatures) changes as earlier batches land. The
  plan deliberately omits it — the orchestrator snapshots it at execution time (its step-2 research). A
  box carries `snapshot: orchestrator` to mark "filled later."

So the plan front-loads the richness that is durable and leaves the snapshot to the moment it is accurate.
A late batch's plan stays correct even after the code beneath it has moved, because it describes the
intended contract, not the current contents.

## Fail-fast on stuck boxes

A box that can't reach green will burn unbounded time if the orchestrator keeps retrying. The contract
caps this: a sub-agent that can't get the trio green within ~2 fix rounds is **skipped** — its partial
work is reverted, the box stays unchecked, and the blocker is logged in the plan. Then:

- If a later box depends on the skipped one, the batch stops there.
- Otherwise the orchestrator continues to the next independent box.

The next orchestrator, with fresh context, picks up the logged blocker. This turns a potential infinite
loop into a bounded, logged, recoverable event. **Never let the orchestrator fight a broken box across
many rounds — that is where time leaks.**

## The clean-tree gate (validate before closing)

The loop's correctness rests on one invariant: **the next orchestrator inherits a clean, green tree.**
Everything else is optimization; this is safety. So the orchestrator:

1. **Settles** a clean tree before starting (commit or stash anything dirty).
2. **Re-runs the validation trio itself** after every sub-agent — it does not trust the sub-agent's
   "green" report; it verifies.
3. **Never writes the loop marker** (`.loop-complete`) unless `git status` is clean AND the trio is green.
   If the tree is red at the end, it resolves first (dispatch a fix sub-agent, or revert the offending
   box) rather than exiting on red.

This is the explicit "validate outputs before closing the loop for the next orchestrator" requirement.

## Backpressure via the validation trio

The validation commands in `AGENTS.md` (typecheck + lint + test) are the orchestrator's source of truth
for "is this box actually done." They are **backpressure**: the loop cannot declare progress the
validation disagrees with. This is why `AGENTS.md` must carry the *exact* commands — a wrong command is
no backpressure at all. Warnings-fail-the-gate (if the linter is configured that way) is desirable: it
stops drift early.

## Bounded batches (3–5 boxes)

A batch is one orchestrator iteration. Too small (1–2 boxes) and you've barely amortized the orientation
— you might as well run ralph. Too large (>5) and:

- The orchestrator's own context grows (research + N summaries + N gate runs), raising drift risk in the
  one component (the orchestrator) that is *not* fresh-per-box.
- A single stuck box jeopardizes more work.
- The commit history of one iteration becomes hard to review.

3–5 is the sweet spot, clustered by **real dependency cohesion** (shared module/theme/chain), not by
hitting a count. If a cluster exceeds 5, split it along the cleanest dependency seam into two batches.

## The escalating 9s guardrail pattern

The prompts use a numbered guardrail list where the numbers escalate in 9s (`99999`, `999999`, …). This is
deliberate: it sorts the guardrails so the most fundamental ("orchestrator writes no code", "clean tree
in/out") appear first when the list is rendered/sorted, and the visual escalation signals priority. When
you customize the prompts, preserve both the content of these guardrails and the 9s-escalation ordering.

## Ralph vs orchestration, at a glance

| | ralph-loop | orchestration-loop |
|---|---|---|
| Unit of iteration | one checkbox | one batch (3–5 boxes) |
| Who implements | the single session | a fresh sub-agent per box |
| Orientation cost | paid per box | paid per batch (amortized) |
| Cold starts | one per box | one per batch |
| Anti-drift | fresh session per box | fresh sub-agent per box |
| Orchestrator writes code | n/a (it is the implementer) | **never** — it only orchestrates |
| Green gate | the session's own validation | orchestrator re-runs the trio per box + per batch |
| Failure mode | one bad box = one revert | stuck box skipped + logged; batch continues or stops cleanly |
| Best for | tiny tasks, maximum simplicity, low autonomy | medium clusters where per-box re-orientation is the bottleneck |

Both loops share the same bash driver, marker-file protocol, disposable plan, and AGENTS.md backpressure.
orchestration-loop is the higher-throughput, higher-autonomy variant; ralph-loop is the simpler, lower-risk
one. Choose per project — and you can migrate a project from one to the other by swapping the prompt files
and (for orchestration) regenerating the plan with batch grouping.
