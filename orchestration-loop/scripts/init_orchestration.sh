#!/bin/bash
# Initialize Orchestration Loop in a project

set -e

if [ -z "$1" ]; then
    echo "Usage: init_orchestration.sh /path/to/project"
    exit 1
fi

TARGET_DIR="$1"

if [ ! -d "$TARGET_DIR" ]; then
    echo "Error: Directory '$TARGET_DIR' does not exist"
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATES_DIR="$SCRIPT_DIR/../assets/templates"

# Create directories
mkdir -p "$TARGET_DIR/specs"
mkdir -p "$TARGET_DIR/src"

# Copy files to project root
cp "$TEMPLATES_DIR/loop.sh" "$TARGET_DIR/loop.sh" && chmod +x "$TARGET_DIR/loop.sh" && echo "Created loop.sh"
cp "$TEMPLATES_DIR/PROMPT_plan.md" "$TARGET_DIR/PROMPT_plan.md" && echo "Created PROMPT_plan.md"
cp "$TEMPLATES_DIR/PROMPT_build.md" "$TARGET_DIR/PROMPT_build.md" && echo "Created PROMPT_build.md"
cp "$TEMPLATES_DIR/AGENTS.md" "$TARGET_DIR/AGENTS.md" && echo "Created AGENTS.md"

# Copy example spec into specs/
cp "$TEMPLATES_DIR/spec.md" "$TARGET_DIR/specs/spec.md" && echo "Created specs/spec.md"

# Add .loop-complete to .gitignore
if [ -f "$TARGET_DIR/.gitignore" ]; then
    if ! grep -q '.loop-complete' "$TARGET_DIR/.gitignore"; then
        echo '.loop-complete' >> "$TARGET_DIR/.gitignore" && echo "Added .loop-complete to .gitignore"
    fi
else
    echo '.loop-complete' > "$TARGET_DIR/.gitignore" && echo "Created .gitignore"
fi

echo ""
echo "Project structure:"
echo "  loop.sh              - Orchestration loop script (plan/build modes)"
echo "  PROMPT_plan.md       - Planning mode prompt — produces a BATCHED plan (edit [project-specific goal])"
echo "  PROMPT_build.md      - Build mode prompt — the orchestrator contract (one batch per iteration)"
echo "  AGENTS.md            - Operational + orientation guide (fill validation commands + orientation map)"
echo "  specs/spec.md        - Example spec (one per topic of concern)"
echo "  src/                 - Application source code"
echo ""
echo "How it works (build mode):"
echo "  - Each iteration is an ORCHESTRATOR that picks ONE batch from IMPLEMENTATION_PLAN.md"
echo "  - It researches the batch once, then dispatches one fresh-context sub-agent per box (sequentially)"
echo "  - It gates every box on a re-run validation trio and skips boxes that can't go green"
echo "  - It never writes the loop marker unless the tree is clean AND green"
echo "  - The loop restarts a fresh orchestrator for the next batch"
echo ""
echo "Next steps:"
echo "  1. Edit PROMPT_plan.md — replace [project-specific goal]"
echo "  2. Edit AGENTS.md — add build/test/lint commands + the orientation map"
echo "  3. Write specs in specs/ (one per topic of concern; keep them cohesive so they batch well)"
echo "  4. Run: ./loop.sh plan    (generates a batched IMPLEMENTATION_PLAN.md)"
echo "  5. Run: ./loop.sh         (builds the plan, one batch per iteration)"
