#!/usr/bin/env bash
# install-skills.sh — instala las skills en Claude Code y Hermes
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS_DIR="$REPO_DIR/skills"

if [[ ! -d "$SKILLS_DIR" ]]; then
  echo "ERROR: directorio skills/ no encontrado en $REPO_DIR"
  exit 1
fi

SKILLS=$(ls "$SKILLS_DIR" | grep -v README)
COUNT=$(echo "$SKILLS" | wc -l)

# ── Claude Code ───────────────────────────────────────────────────────────────
echo "==> Instalando $COUNT skills en Claude Code (~/.claude/skills/)..."
for skill in $SKILLS; do
  mkdir -p ~/.claude/skills/$skill
  cp "$SKILLS_DIR/$skill/SKILL.md" ~/.claude/skills/$skill/SKILL.md
done
echo "    OK: $(ls ~/.claude/skills/ | wc -l) skills totales en Claude Code"

# ── Hermes ────────────────────────────────────────────────────────────────────
if command -v hermes &>/dev/null; then
  echo "==> Instalando en Hermes (~/.hermes/skills/frameworks/)..."
  mkdir -p ~/.hermes/skills/frameworks
  for skill in $SKILLS; do
    mkdir -p ~/.hermes/skills/frameworks/$skill
    cp "$SKILLS_DIR/$skill/SKILL.md" ~/.hermes/skills/frameworks/$skill/SKILL.md
  done
  cat > ~/.hermes/skills/frameworks/DESCRIPTION.md << 'EOF'
---
description: Thinking frameworks and decision-making tools — OODA, SWOT, 5-Whys, Feynman, Eisenhower, RICE, MoSCoW, Six Hats, SCAMPER, Wardley, graphify, and more.
---
EOF
  echo "    OK: $(ls ~/.hermes/skills/frameworks/ | grep -v DESCRIPTION | wc -l) skills en Hermes"
else
  echo "    Hermes no instalado — saltando"
fi

echo ""
echo "Skills disponibles:"
for skill in $SKILLS; do
  desc=$(grep '^description:' "$SKILLS_DIR/$skill/SKILL.md" | head -1 | sed 's/description: //')
  printf "  /%-20s %s\n" "$skill" "${desc:0:60}"
done
echo ""
echo "Uso: en Claude Code o Hermes escribe /<skill> para invocar"
