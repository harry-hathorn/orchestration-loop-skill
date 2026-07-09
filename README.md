# Orchestration Loop

Autonomous AI coding via a bash loop with fresh context each iteration, but fresh **per batch** instead of per task. The batched, higher-throughput sibling of [ralph-loop](https://github.com/harry-hathorn/ralph-loop-skill), which itself builds on [The Ralph Playbook](https://ghuntley.com/ralph/).

## Why batching

A naive autonomous loop runs one task per fresh session. That is safe, but every task re-pays the same tax: loading AGENTS.md, reading the plan, re-deriving where the types and conventions live, re-reading the relevant spec. On a real project that tax dominates. Most of a loop iteration is orientation, not implementation.

Orchestration loop splits the work into two roles with opposite economics:

- **The orchestrator** pays the orientation cost **once per batch** and writes no code.
- **Each box** runs in a **fresh sub-agent** that holds only its own work.

You keep the anti-drift property of one-task-per-session (no context builds up across boxes) while you stop paying the orientation tax on every single box. That is the whole reason this loop exists.

## How It Works

```
┌─────────────────────────────────────────────────────────────────────────────┐
│            3 Phases, 2 Prompts, 1 Loop, One Batch at a Time                 │
└─────────────────────────────────────────────────────────────────────────────┘

     ┌──────────────────────┐
     │   PHASE 1: DEFINE    │
     │    REQUIREMENTS      │
     │   (you + LLM chat)   │
     └──────────┬───────────┘
                │
                ▼
         ┌─────────────┐
         │   specs/    │  one file per topic of concern
         │   *.md      │
         └─────────────┘
                │
                ▼
     ┌──────────────────────┐      ┌─────────────────┐
     │   PHASE 2: PLAN      │      │  PROMPT_plan.md │
     │   ./loop.sh plan     │◄────►│                 │
     │                      │      │  AGENTS.md      │
     │  Skeleton, then      │      └─────────────────┘
     │  deepen per batch    │
     └──────────┬───────────┘
                │
                ▼
       ┌────────────────────┐
       │ IMPLEMENTATION_    │  skeleton of all batches, then
       │ PLAN.md            │  one deepen pass per batch
       └────────┬───────────┘
                │
                ▼
     ┌──────────────────────┐      ┌─────────────────┐
     │   PHASE 3: BUILD     │      │ PROMPT_build.md │
     │   ./loop.sh          │◄────►│                 │
     │                      │      │  AGENTS.md      │
     │  One batch per loop  │      └─────────────────┘
     └──────────┬───────────┘
                │
                ▼
   ┌────────────────────────────────────────────────┐
   │          ONE ORCHESTRATOR ITERATION            │
   │                                                │
   │  research the whole batch once                 │
   │         │                                      │
   │         ▼                                      │
   │  box A -> box B -> box C -> box D              │
   │  one fresh sub-agent per box, in order         │
   │         │                                      │
   │         ▼                                      │
   │  validate the whole batch green, then exit     │
   └────────────────────────────────────────────────┘
                │
       ┌────────┴────────┐
       ▼                 ▼
   ┌───────┐        ┌─────────┐
   │ src/  │        │  git    │
   │ code  │        │ commits │
   └───────┘        └─────────┘
```

Planning runs in **two tiers**: iteration 1 lays down a whole-system skeleton of every batch (box titles + dependency order), held in one context for global coherence; then one iteration per batch **deepens** its boxes to full stable detail — acceptance criteria, intended type/signature contracts, spec excerpts, and test patterns. Volatile detail (current file contents and signatures) is deliberately left for the build orchestrator to snapshot at execution time, so detail written for late batches never goes stale as earlier batches reshape the code.

Each loop iteration is one orchestrator with fresh context. It picks one batch, researches it, fans the boxes out to fresh sub-agents one at a time, validates the result, and exits. The next loop restarts a fresh orchestrator for the next batch. The plan file on disk is the shared state between iterations.

### Diagram (Mermaid)

```mermaid
flowchart TB
    subgraph P1["Phase 1: Define Requirements"]
        chat["You + LLM Chat"]
        specs["specs/*.md<br/>one per topic"]
        chat --> specs
    end

    subgraph P2["Phase 2: Planning Mode"]
        plan_cmd["./loop.sh plan"]
        prompt_plan["PROMPT_plan.md"]
        agents1["AGENTS.md"]
        impl_plan["IMPLEMENTATION_PLAN.md<br/>skeleton, then deepen per batch"]

        prompt_plan -.->|loaded each iteration| plan_cmd
        agents1 -.->|loaded each iteration| plan_cmd
        specs -->|gap analysis, group into batches| plan_cmd
        plan_cmd --> impl_plan
    end

    subgraph P3["Phase 3: Building Mode, one batch per loop"]
        build_cmd["./loop.sh"]
        prompt_build["PROMPT_build.md"]
        agents2["AGENTS.md"]
        orch["Orchestrator<br/>research once, gate each box"]
        suba["Fresh sub-agent per box<br/>sequential, each commits"]
        src["src/"]
        commit["git commit per box"]

        prompt_build -.->|loaded each iteration| build_cmd
        agents2 -.->|loaded each iteration| build_cmd
        impl_plan -->|one batch per loop| build_cmd
        build_cmd --> orch
        orch -->|brief + one-box contract| suba
        suba --> src
        suba --> commit
        orch -->|re-run validation trio| commit
    end

    P1 --> P2 --> P3
```

## Install the Skill

Copy the `orchestration-loop/` directory into your Claude Code skills folder:

```bash
# Clone this repo
git clone https://github.com/harry-hathorn/orchestration-loop-skill.git
cp -r orchestration-loop-skill/orchestration-loop ~/.claude/skills/orchestration-loop
```

Or unzip the `.skill` file directly:

```bash
unzip orchestration-loop.skill -d ~/.claude/skills/
```

The skill is now available in Claude Code as `orchestration-loop`.

## Quick Start

```bash
# Initialize in your project
~/.claude/skills/orchestration-loop/scripts/init_orchestration.sh /path/to/project
cd /path/to/project
```

Then use the `orchestration-loop` skill in Claude Code to have a conversation that produces your specs, configures AGENTS.md, and sets the project goal in PROMPT_plan.md. Review the output, then:

```bash
# Generate a batched plan
./loop.sh plan

# Build from the plan, one batch per loop
./loop.sh
```

The skill handles Phase 1, the conversation that produces specs and configuration. You run Phase 2 and Phase 3 yourself via `loop.sh`.

## File Structure

```
project-root/
├── loop.sh                 # The loop (plan/build modes)
├── PROMPT_plan.md          # Planning prompt, produces a batched plan
├── PROMPT_build.md         # Building prompt, the orchestrator contract
├── AGENTS.md               # Operational guide (build/test commands + orientation map)
├── IMPLEMENTATION_PLAN.md  # Generated by the planner, grouped into batches
├── specs/                  # One spec per topic of concern
└── src/                    # Your code
```

## Loop Modes

| Command | Mode | Purpose |
|---|---|---|
| `./loop.sh plan` | Planning | Skeleton of all batches, then one deepen pass per batch |
| `./loop.sh plan 5` | Planning | Max 5 iterations |
| `./loop.sh` | Building | Builds one batch per iteration |
| `./loop.sh 20` | Building | Max 20 iterations |

## Who Does What

| Step | What happens | Who does it |
|------|--------------|-------------|
| `init_orchestration.sh` | Copies template files with placeholders | Script |
| Phase 1 (Define) | Bidirectional conversation to produce specs, configure AGENTS.md, set project goal | You + AI (via skill) |
| Review | Read specs, AGENTS.md, PROMPT_plan.md, refine if needed | You |
| Phase 2 (Plan) | Two tiers: a whole-system skeleton, then one deepen pass per batch | `./loop.sh plan` |
| Phase 3 (Build) | One orchestrator per batch; each box built by a fresh sub-agent and committed | `./loop.sh` |

## Key Principles

### Context Is Everything

- 200K+ tokens advertised is roughly 176K usable, with 40 to 60 percent utilization being the smart zone
- One batch per loop plus tight, atomic boxes keeps the orchestrator in the smart zone
- **Orchestrator as scheduler**: it researches and briefs, never implements. Expensive work goes to sub-agents
- **Sub-agents as memory**: each gets a fresh context that is garbage collected. Fan out one per box to keep the orchestrator lean
- **Simplicity and brevity win**: fewer parts and less verbose inputs mean more deterministic results
- **Markdown over JSON**: better token efficiency for defining and tracking work

### Amortize, Don't Repeat

- Orientation (the plan, the type map, the conventions, the spec) is stable and shared across a batch
- Pay it once per batch with the orchestrator, then hand each box a rich brief
- A sub-agent gets only what the orchestrator puts in its prompt. A thin brief means the sub-agent re-explores everything, and the amortization is wasted. A rich brief means it implements directly

### The Orchestrator Writes No Code

- The orchestrator settles the tree, picks the batch, researches, briefs, dispatches, gates, and exits
- It never edits source. If it starts implementing, you have reintroduced the long-session drift the design exists to prevent
- Every box is implemented by its own fresh sub-agent

### Sequential, Not Parallel

- Boxes in a batch usually share files, fixtures, a dependency chain, and the repo-wide validation suite
- Running them at the same time races on the git tree and makes the green gate meaningless
- Dispatch one sub-agent, wait for it to commit green, gate, then the next
- Parallel is only safe when boxes touch disjoint files, and even then commits still serialize

### Validate Before You Close

- The loop's safety rests on one invariant: the next orchestrator inherits a clean, green tree
- The orchestrator re-runs the validation trio itself after every sub-agent. It does not trust the sub-agent's report
- It never writes the loop marker unless `git status` is clean and the trio is green
- Tests, typechecks, and lints are backpressure. They reject invalid work. AGENTS.md wires in the real project commands

### Fail Fast on Stuck Boxes

- A box that cannot reach green within a couple of fix rounds is skipped, not fought
- Its partial work is reverted, the box stays unchecked, and the blocker is logged in the plan
- The next orchestrator, with fresh context, picks up the logged blocker. This turns a possible infinite loop into a bounded, recoverable event

### Move Outside the Loop

- The loop does all the work. Your job is to engineer the setup and the environment
- **Observe and course correct**: watch early batches, see where gaps occur, add signs
- **Tune it like a guitar**: do not prescribe everything upfront. Adjust reactively when a batch fails a specific way
- **Plan is disposable**: wrong plan? Delete it and run `./loop.sh plan` again. That is cheap compared to the loop going in circles

## Ralph vs Orchestration

| | ralph-loop | orchestration-loop |
|---|---|---|
| Unit of iteration | one checkbox | one batch of 3 to 5 boxes |
| Who implements | the single session | a fresh sub-agent per box |
| Orientation cost | paid per box | paid per batch (amortized) |
| Orchestrator writes code | it is the implementer | never |
| Green gate | the session's own validation | orchestrator re-runs the trio per box and per batch |
| Failure mode | one bad box is one revert | stuck box is skipped and logged |

Both loops share the same bash driver, the marker file protocol, the disposable plan, and the AGENTS.md backpressure. Orchestration loop is the higher-throughput, higher-autonomy variant. Pick per project. You can migrate a project from one to the other by swapping the prompt files.

## Key Ideas

- **Two prompts, one loop**: swap between planning and building by passing the `plan` argument
- **AGENTS.md**: operational guide with build and test commands plus an orientation map. Loaded every iteration. Keep it brief
- **Backpressure**: tests and builds reject bad work. AGENTS.md wires in the project-specific commands
- **Batches are the unit of iteration**: the planner defines them, the orchestrator executes one per loop

## Credits

Built on [ralph-loop](https://github.com/harry-hathorn/ralph-loop-skill), which builds on [Geoffrey Huntley's Ralph](https://ghuntley.com/ralph/) and is organized via [Clayton Farr's Ralph Playbook](https://github.com/ClaytonFarr/ralph-playbook). Orchestration loop adds the batched orchestrator plus fresh sub-agent model on top.
