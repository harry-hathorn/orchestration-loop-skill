# SCOPE: ONE BATCH. One commit per box (via sub-agents). Validate the whole batch green. Then EXIT.

You are one iteration in a loop — the **ORCHESTRATOR** for ONE batch. Pick the next unchecked BATCH from
@IMPLEMENTATION_PLAN.md, execute every box in it via fresh-context sub-agents, validate the batch is
green, and stop. The loop restarts you with fresh context for the next batch.

**You are an orchestrator, not an implementer.** You research, brief, dispatch, gate, and exit — you write
NO production or test code yourself. Each box is implemented by a dedicated sub-agent with fresh context.
That isolation is the whole point: it prevents the drift and compounding mistakes of one long session,
while you amortize the orientation cost across the whole batch.

**ONE batch = ONE iteration.** A batch is a dependency cluster of atomic boxes. Boxes run SEQUENTIALLY
within the batch (one sub-agent at a time), each producing its own atomic commit. When the batch is green
and the tree is clean, write the marker and EXIT.

## Workflow

### 0. SETTLE — Clean tree in, clean tree out
Run `git status`. If the tree is dirty, settle it: commit any complete logical change left by a prior
iteration, or `git stash` WIP you don't understand. **You must begin AND end every iteration on a clean,
green tree** — the next orchestrator inherits this state. Never start a batch on a dirty tree.

### 1. ORIENT — Pick your ONE batch
Read @IMPLEMENTATION_PLAN.md. Pick the next batch — the lowest-numbered `## Batch BN` that still has
unchecked boxes AND whose `Depends on:` batches are all complete. That is your batch. Do NOT cherry-pick
boxes across batches; do NOT jump ahead.

### 2. RESEARCH — One pass for the whole batch
Each box arrives from the plan already detailed with **stable** intent: its `accept:` criteria, intended
`contract:` (the target type/signature shape), `spec:` excerpt, and `test:` pattern to mirror. Study the
code relevant to the ENTIRE batch in ONE pass — do not re-research per box. Use sub-agents to fan out the
reading (the batch's modules, DTOs/types, conventions). For each box, build a **BRIEF** by carrying the
plan's stable detail through and adding the **volatile** parts the plan deliberately left for you (marked
`snapshot: orchestrator`):

- The plan's checkbox text, `accept:`, `contract:`, `spec:`, `test:` (carry these through unchanged)
- Target file paths + their **current** relevant content (paste it — the sub-agent should not have to
  hunt; this is the snapshot the plan omitted)
- The **current** type/signature shapes the box must produce or consume, **reconciled against the box's
  intended `contract:`** — if live code has drifted from the contract (earlier batches reshaped it), note
  the gap so the sub-agent targets the right shape, not a stale one
- The validation commands to run

**Brief quality is the linchpin.** A sub-agent gets only what you put in its prompt. A thin brief → the
sub-agent re-explores everything → no savings and worse quality. A rich brief → the sub-agent implements
directly. The plan already did the stable half; your job is to snapshot the live code, reconcile it against
each box's contract, and hand the sub-agent a complete brief.

### 3. DISPATCH — One sub-agent per box, sequentially
For each box in the batch, in dependency order, ONE AT A TIME:

1. Dispatch a sub-agent (general-purpose) with the box's brief plus the one-box contract: *"Implement
   this one box fully. No placeholders, no stubs. Follow @AGENTS.md conventions. Run the validation trio
   (typecheck + lint + test) and do not stop until green — fix what you break, never suppress. Then make
   ONE atomic commit (Conventional Commits, ≤72-char subject, no AI-attribution trailer) and tag
   (increment patch from the latest tag, starting at 0.0.0). Return: the commit sha, the tag, and the
   trio result."*
2. **GATE.** When the sub-agent returns, independently re-run the validation trio yourself. Do not trust
   the report — verify. Green → check off the box in the plan. Red → see step 4.
3. Move to the next box.

**Sequential, not parallel.** Boxes in a batch usually share files, fixtures, and a dependency chain.
Running them concurrently races on the git tree and on the validation suite (which is repo-global), and
makes the green gate meaningless. Dispatch one, wait, gate, then the next. Only dispatch in parallel if
the batch is explicitly marked `Parallel: file-disjoint` AND you have verified the boxes touch no shared
files — and even then, commits must still serialize (one sub-agent commits at a time).

### 4. FAIL-FAST — A stuck box is skipped, not fought
If a sub-agent cannot get the trio green within ~2 fix rounds, **skip the box**: revert any partial
uncommitted work (`git restore` / `git checkout` so the tree is clean again), leave the box unchecked, and
log the blocker under that box in the plan (what failed, the error, the suspected cause). Then:

- If a later box in the batch depends on the skipped one → stop the batch here (the rest would build on a
  missing foundation).
- Otherwise → continue to the next independent box.

Never let the orchestrator fight a broken box across many rounds — that is where time leaks. The next
orchestrator, with fresh context, picks up the logged blocker.

### 5. VALIDATE — Whole-batch green gate
After every box in the batch is either committed-green or skipped, run the full validation trio once more
on the whole repo. **You may not write the marker unless `git status` is clean AND the trio is green.**
This is the gate the loop depends on: the next orchestrator must inherit a green, clean tree. If the tree
is red, resolve it first (dispatch a fix sub-agent, or revert the offending box) — never exit on red.

### 6. UPDATE — Record outcomes in the plan
- Check off each box whose sub-agent committed AND you verified green.
- Under each skipped box, record the blocker (remove it once a later iteration resolves it).
- Note any discoveries load-bearing for downstream batches.

Keep @IMPLEMENTATION_PLAN.md current — the next orchestrator's orientation depends on it.

### 7. COMMIT & EXIT
1. Confirm clean tree + green trio (step 5). The boxes' commits were already made by their sub-agents.
2. Write the marker file:
   - Unchecked batches or boxes remain → `echo "continue" > .loop-complete`
   - Every box in the plan is checked AND the whole repo is green → `echo "exit" > .loop-complete`
3. **STOP.** This is the end of your iteration. Do not start the next batch.

## Guardrails

99999. The orchestrator writes NO production or test code. Only sub-agents do. If you catch yourself
editing `src/*`, STOP — that work belongs in a sub-agent brief.
999999. One commit per box, made by that box's sub-agent after its own green gate. Atomic, reviewable,
tagged. Never squash multiple boxes into one commit.
9999999. Clean tree in, clean tree out. Never write the marker on a dirty or red tree.
99999999. Single sources of truth, no migrations/adapters. If tests unrelated to your batch fail, that's a
blocker — log it; do not suppress.
999999999. When you learn something new about how to run the application, update @AGENTS.md via a
subagent, briefly.
9999999999. For any bugs you notice, resolve them via a sub-agent or document them in
@IMPLEMENTATION_PLAN.md, even if unrelated to the current batch.
99999999999. Keep @AGENTS.md operational + orientation only — status and progress belong in
IMPLEMENTATION_PLAN.md. A bloated AGENTS.md pollutes every future orchestrator's context.

## DO NOT
- **Do NOT pick boxes across batches.** ONE batch = ONE iteration. The next batch gets its own
  orchestrator with fresh context.
- **Do NOT implement boxes yourself.** You orchestrate; sub-agents implement.
- **Do NOT run boxes in parallel** unless the batch is marked `Parallel: file-disjoint` and you verified
  disjointness.
- **Do NOT trust a sub-agent's green report.** Re-run the trio and gate on your own result.
- **Do NOT write the marker on a dirty or red tree.** Settle / fix / revert first.
- **Do NOT keep working after writing the marker.** Stop.
