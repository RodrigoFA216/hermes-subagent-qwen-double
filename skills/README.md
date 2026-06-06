# Skills incluidas

Skills de los repos [neurofoo/agent-skills](https://github.com/neurofoo/agent-skills) y [safishamsi/graphify](https://github.com/safishamsi/graphify/tree/v8).

## Frameworks de pensamiento (neurofoo/agent-skills)

| Skill | Comando | Cuándo usar |
|-------|---------|-------------|
| `5whys` | `/5whys` | Análisis de causa raíz iterativo |
| `aar` | `/aar` | After-Action Review post-proyecto |
| `cynefin` | `/cynefin` | Clasificar complejidad del problema |
| `design` | `/design` | Design thinking estructurado |
| `eisenhower` | `/eisenhower` | Matriz urgente/importante |
| `eos-composition` | `/eos-composition` | Composición de escritura EOS |
| `eos-style` | `/eos-style` | Estilo de escritura EOS |
| `eos-usage` | `/eos-usage` | Uso del sistema EOS |
| `feynman` | `/feynman` | Explicar conceptos desde cero |
| `jtbd` | `/jtbd` | Jobs-To-Be-Done framework |
| `moscow` | `/moscow` | Priorización Must/Should/Could/Won't |
| `ooda` | `/ooda` | Observe-Orient-Decide-Act para decisiones complejas |
| `postmortem` | `/postmortem` | Análisis post-incidente |
| `premortem` | `/premortem` | Identificar riesgos antes de comenzar |
| `redteam` | `/redteam` | Análisis adversarial de ideas/planes |
| `retro` | `/retro` | Retrospectiva de sprint/proyecto |
| `rice` | `/rice` | Priorización por Reach/Impact/Confidence/Effort |
| `scamper` | `/scamper` | Creatividad: Substitute/Combine/Adapt/Modify/Put/Eliminate/Reverse |
| `sixhats` | `/sixhats` | Seis sombreros de De Bono |
| `socratic` | `/socratic` | Método socrático para clarificar ideas |
| `swot` | `/swot` | Fortalezas/Debilidades/Oportunidades/Amenazas |
| `wardley` | `/wardley` | Mapeo estratégico de Wardley |
| `wrap` | `/wrap` | Widen/Reality-test/Attain-distance/Prepare-to-be-wrong |

## Herramientas de codebase

| Skill | Comando | Cuándo usar |
|-------|---------|-------------|
| `graphify` | `/graphify` | Navegar arquitectura de código con knowledge graph |

## Instalación en una nueva máquina

```bash
# Desde el repo llm-server
chmod +x scripts/install-skills.sh
./scripts/install-skills.sh
```

O manualmente:

```bash
# Claude Code
cp -r skills/* ~/.claude/skills/

# Hermes (como bundle "frameworks")
mkdir -p ~/.hermes/skills/frameworks
cp -r skills/* ~/.hermes/skills/frameworks/
cat > ~/.hermes/skills/frameworks/DESCRIPTION.md << 'EOF'
---
description: Thinking frameworks and decision-making tools — OODA, SWOT, 5-Whys, Feynman, Eisenhower, RICE, MoSCoW, Six Hats, SCAMPER, Wardley, graphify, and more.
---
EOF
```
