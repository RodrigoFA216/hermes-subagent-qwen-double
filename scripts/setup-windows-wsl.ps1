# setup-windows-wsl.ps1
# Ejecutar en PowerShell como Administrador
# Instala WSL2 + Ubuntu + configura el entorno para conectarse al servidor LLM

#Requires -RunAsAdministrator

$ErrorActionPreference = "Stop"
$OLLAMA_SERVER = "192.168.1.125"   # <-- cambia a la IP de tu servidor LLM
$OLLAMA_PORT   = "11436"

Write-Host "==> Verificando WSL2..." -ForegroundColor Cyan

# ── 1. Instalar WSL2 ──────────────────────────────────────────────────────────
$wslStatus = wsl --status 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "==> Instalando WSL2 + Ubuntu..."
    wsl --install -d Ubuntu
    Write-Host "   Reinicia Windows y vuelve a ejecutar este script." -ForegroundColor Yellow
    exit 0
}

# ── 2. Establecer WSL2 como default ──────────────────────────────────────────
wsl --set-default-version 2

# ── 3. Verificar conectividad con el servidor LLM ────────────────────────────
Write-Host "==> Verificando conexión con servidor LLM en ${OLLAMA_SERVER}:${OLLAMA_PORT}..."
try {
    $response = Invoke-WebRequest -Uri "http://${OLLAMA_SERVER}:${OLLAMA_PORT}/api/tags" -TimeoutSec 5
    Write-Host "   Servidor LLM accesible." -ForegroundColor Green
} catch {
    Write-Host "   ADVERTENCIA: No se pudo alcanzar http://${OLLAMA_SERVER}:${OLLAMA_PORT}" -ForegroundColor Yellow
    Write-Host "   Asegurate de que el servidor este encendido y en la misma red."
}

# ── 4. Instalar Hermes en WSL ─────────────────────────────────────────────────
Write-Host "==> Instalando Hermes en WSL Ubuntu..."
wsl -d Ubuntu -- bash -c @"
set -e
# Python y dependencias
sudo apt-get update -qq
sudo apt-get install -y python3 python3-pip curl git

# Instalar Hermes
if ! command -v hermes &>/dev/null; then
    curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash
fi

# Configurar para apuntar al servidor LLM de la red
mkdir -p ~/.hermes
cat > ~/.hermes/config.yaml << 'YAML'
model:
  default: qwen3:8b
  provider: ollama
  base_url: http://${OLLAMA_SERVER}:${OLLAMA_PORT}/v1
  context_length: 65536
  ollama_num_ctx: 65536
providers:
  plan:
    provider: ollama
    base_url: http://${OLLAMA_SERVER}:${OLLAMA_PORT}/v1
toolsets:
- hermes-cli
quick_commands:
  plan: -m qwen3:30b-a3b
agent:
  max_turns: 90
YAML

echo "Hermes configurado apuntando a http://${OLLAMA_SERVER}:${OLLAMA_PORT}"
hermes --version
"@

Write-Host ""
Write-Host "Instalacion completa." -ForegroundColor Green
Write-Host ""
Write-Host "Para usar Hermes desde WSL:" -ForegroundColor Cyan
Write-Host "  wsl -d Ubuntu"
Write-Host "  hermes                      # modo implementacion (qwen3:8b)"
Write-Host "  hermes /plan                # modo planificacion (qwen3:30b-a3b)"
