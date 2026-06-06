#!/usr/bin/env bash
# setup-linux.sh — configura el servidor LLM en Linux (x86_64 o ARM/Jetson)
set -euo pipefail

ARCH=$(uname -m)
MODELS=("qwen3:8b" "qwen3:30b-a3b" "qwen3:32b")
OLLAMA_PORT=11436

echo "==> Detectando arquitectura: $ARCH"

# ── 1. Docker ────────────────────────────────────────────────────────────────
if ! command -v docker &>/dev/null; then
  echo "==> Instalando Docker..."
  curl -fsSL https://get.docker.com | sh
  sudo usermod -aG docker "$USER"
  echo "    Reinicia sesión o ejecuta: newgrp docker"
fi

# ── 2. NVIDIA Container Toolkit ──────────────────────────────────────────────
if ! docker info 2>/dev/null | grep -q nvidia; then
  echo "==> Instalando NVIDIA Container Toolkit..."
  if [[ "$ARCH" == "aarch64" ]]; then
    # Jetson: el toolkit viene con JetPack; instalar solo si falta
    sudo apt-get install -y nvidia-container-toolkit 2>/dev/null || true
  else
    # x86_64
    curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | \
      sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
    curl -s -L https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list | \
      sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
      sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list
    sudo apt-get update
    sudo apt-get install -y nvidia-container-toolkit
  fi
  sudo nvidia-ctk runtime configure --runtime=docker
  sudo systemctl restart docker
fi

# ── 3. Ollama (host, para snap o apt) ────────────────────────────────────────
if ! command -v ollama &>/dev/null; then
  echo "==> Instalando Ollama..."
  if [[ "$ARCH" == "aarch64" ]]; then
    sudo snap install ollama
  else
    curl -fsSL https://ollama.com/install.sh | sh
  fi
fi

# ── 4. Descargar modelos via ollama host ─────────────────────────────────────
echo "==> Descargando modelos (esto puede tardar varios GB)..."
for model in "${MODELS[@]}"; do
  echo "    Pulling $model..."
  ollama pull "$model"
done

# ── 5. Detectar directorio de modelos ────────────────────────────────────────
if [[ -d "/var/snap/ollama/common/models" ]]; then
  MODELS_PATH="/var/snap/ollama/common/models"
elif [[ -d "$HOME/.ollama/models" ]]; then
  MODELS_PATH="$HOME/.ollama/models"
else
  MODELS_PATH="/usr/share/ollama/.ollama/models"
fi
echo "==> Modelos en: $MODELS_PATH"

# ── 6. Levantar contenedor GPU ───────────────────────────────────────────────
echo "==> Levantando contenedor hermes-qwen32b en puerto $OLLAMA_PORT..."
docker run -d \
  --name hermes-qwen32b \
  --runtime=nvidia \
  --gpus all \
  -p "0.0.0.0:${OLLAMA_PORT}:11434" \
  -v "${MODELS_PATH}:/root/.ollama/models:ro" \
  -e OLLAMA_HOST=0.0.0.0 \
  -e OLLAMA_NUM_PARALLEL=2 \
  -e OLLAMA_KEEP_ALIVE=30m \
  --restart unless-stopped \
  ollama/ollama:latest 2>/dev/null || {
    echo "    Contenedor ya existe, reiniciando..."
    docker restart hermes-qwen32b
  }

# ── 7. Verificar ─────────────────────────────────────────────────────────────
echo "==> Esperando que el servicio esté listo..."
until curl -s "http://localhost:${OLLAMA_PORT}/api/tags" >/dev/null 2>&1; do
  sleep 2
done

LOCAL_IP=$(hostname -I | awk '{print $1}')
echo ""
echo "✓ Servidor LLM corriendo en:"
echo "  Local:  http://localhost:${OLLAMA_PORT}"
echo "  LAN:    http://${LOCAL_IP}:${OLLAMA_PORT}"
echo ""
echo "Modelos disponibles:"
curl -s "http://localhost:${OLLAMA_PORT}/api/tags" | \
  python3 -c "import sys,json; [print(' -', m['name']) for m in json.load(sys.stdin).get('models',[])]"
echo ""
echo "Siguiente paso: ejecuta ./scripts/setup-hermes.sh"
