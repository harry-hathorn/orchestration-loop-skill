## Build & Run

Succinct rules for how to BUILD the project:

## Validation

Run these after implementing to get immediate feedback. This is the orchestrator's green gate — it
re-runs this trio itself after every sub-agent and before writing the loop marker, so these commands must
be exact.

- Tests: `[test command]`
- Typecheck: `[typecheck command]`
- Lint: `[lint command]`

## Orientation

A short, STABLE map of where things live. Every orchestrator and sub-agent reads this to orient cheaply
instead of re-deriving it from scratch each iteration. Keep it to the load-bearing bones — it loads every
iteration, so don't let it bloat. (Status and progress notes do NOT go here; they go in
IMPLEMENTATION_PLAN.md.)

- Shared utilities / standard library: `src/lib/*`
- Data shapes / DTOs / types: `[path]`
- Error / Result spine: `[path]`
- Canonical test to mirror for house style: `[path]`
- Conventions: `[one-liner, e.g. strict TS, no any/!, named exports, node: protocol]`

## Operational Notes

Succinct learnings about how to RUN the project:

## Codebase Patterns
