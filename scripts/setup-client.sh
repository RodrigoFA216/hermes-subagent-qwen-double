#!/usr/bin/env bash
# setup-client.sh — configura Hermes en cualquier cliente Linux/macOS
# apuntando al servidor LLM en red local
set -euo pipefail

OLLAMA_SERVER="${1:-192.168.1.125}"
OLLAMA_PORT="${2:-11436}"

echo "==> Configurando cliente Hermes -> http://${OLLAMA_SERVER}:${OLLAMA_PORT}"

# ── 1. Verificar conectividad ─────────────────────────────────────────────────
echo "==> Verificando conexión al servidor..."
if ! curl -s --max-time 5 "http://${OLLAMA_SERVER}:${OLLAMA_PORT}/api/tags" >/dev/null; then
  echo "ERROR: No se puede alcanzar http://${OLLAMA_SERVER}:${OLLAMA_PORT}"
  echo "Verifica que el servidor esté encendido y en la misma red."
  exit 1
fi

echo "    Modelos disponibles en el servidor:"
curl -s "http://${OLLAMA_SERVER}:${OLLAMA_PORT}/api/tags" | \
  python3 -c "import sys,json; [print('   -', m['name']) for m in json.load(sys.stdin).get('models',[])]"

# ── 2. Instalar Hermes ────────────────────────────────────────────────────────
if ! command -v hermes &>/dev/null; then
  echo "==> Instalando Hermes..."
  curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash
  export PATH="$HOME/.local/bin:$PATH"
fi

# ── 3. Escribir config ────────────────────────────────────────────────────────
mkdir -p ~/.hermes
cat > ~/.hermes/config.yaml <<YAML
model:
  default: qwen3:8b
  provider: ollama
  base_url: http://${OLLAMA_SERVER}:${OLLAMA_PORT}/v1
  context_length: 65536
  ollama_num_ctx: 65536
providers:
  gemini:
    provider: gemini
    base_url: https://generativelanguage.googleapis.com/v1beta
toolsets:
- hermes-cli
quick_commands:
  plan: -m qwen3:30b-a3b
agent:
  max_turns: 90
  gateway_timeout: 1800
  tool_use_enforcement: auto
  reasoning_effort: medium
terminal:
  backend: local
  persistent_shell: true
display:
  personality: helpful
  streaming: true
YAML

echo ""
echo "✓ Hermes configurado."
echo ""
echo "Uso:"
echo "  hermes                 # implementacion rapida (qwen3:8b)"
echo "  hermes /plan           # planificacion con pensamiento (qwen3:30b-a3b)"
echo "  hermes -m qwen3:32b    # modelo completo"
echo ""
hermes --version
