# LLM Server — Hermes + Qwen3 en Red Local

Servidor de inferencia local con modelos Qwen3 corriendo en GPU, accesible desde cualquier máquina en la red local. Los agentes (Hermes, Antigravity, Claude Code) se conectan al servidor como si fuera la API de OpenAI.

## Arquitectura

```
Red local (192.168.x.x)
│
├── Servidor (esta máquina, GPU)
│   ├── Docker: hermes-qwen32b  →  puerto 11436
│   │   ├── qwen3:8b      (implementación, ~18 tok/s)
│   │   ├── qwen3:30b-a3b (planificación, ~72 tok/s, MoE)
│   │   └── qwen3:32b     (máxima calidad, ~1.6 tok/s)
│   └── Ollama local snap (fuente de modelos)
│
├── Cliente A (Mac/Linux) ──── hermes → http://servidor:11436/v1
├── Cliente B (Windows/WSL) ── hermes → http://servidor:11436/v1
└── Agente Claude Code ──────── hermes → http://servidor:11436/v1
```

## Modelos y cuándo usarlos

| Modelo | Velocidad | RAM | Comando | Cuándo |
|--------|-----------|-----|---------|--------|
| `qwen3:8b` | ~18 tok/s | 11 GB | `hermes` | Implementación, código rápido |
| `qwen3:30b-a3b` | ~72 tok/s | 18 GB | `hermes /plan` | Diseño, arquitectura, análisis |
| `qwen3:32b` | ~1.6 tok/s | 31 GB | `hermes -m qwen3:32b` | Tareas complejas sin prisa |

> **qwen3:30b-a3b** es un modelo Mixture-of-Experts: activa solo ~3B parámetros por token. Velocidad de 8B con capacidad de razonamiento de 30B. Soporta modo thinking (`/think`).

---

## Setup del Servidor

### Requisitos

- Linux (x86_64 o ARM/Jetson aarch64)
- GPU NVIDIA con driver ≥ 520
- Docker instalado
- 50+ GB de espacio libre para modelos
- 32+ GB de RAM (o VRAM unificada en Jetson)

### Opción A — Script automático

```bash
git clone <este-repo>
cd llm-server
chmod +x scripts/setup-linux.sh
./scripts/setup-linux.sh
```

### Opción B — Manual paso a paso

#### 1. Docker

```bash
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER
newgrp docker
```

#### 2. NVIDIA Container Toolkit

**x86_64:**
```bash
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | \
  sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg

curl -s -L https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list | \
  sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
  sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list

sudo apt-get update && sudo apt-get install -y nvidia-container-toolkit
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
```

**ARM / Jetson (JetPack ya incluye el toolkit):**
```bash
sudo apt-get install -y nvidia-container-toolkit
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
```

#### 3. Ollama (para descargar modelos)

**x86_64:**
```bash
curl -fsSL https://ollama.com/install.sh | sh
```

**ARM / Jetson:**
```bash
sudo snap install ollama
```

#### 4. Descargar modelos

```bash
ollama pull qwen3:8b
ollama pull qwen3:30b-a3b
ollama pull qwen3:32b        # opcional, 20 GB
```

> La descarga inicial puede tomar 30-60 min dependiendo de tu internet.

#### 5. Identificar el directorio de modelos

```bash
# Snap (Jetson/ARM)
ls /var/snap/ollama/common/models   # si existe → usa esta ruta

# Instalación estándar
ls ~/.ollama/models                  # usuario actual

# Servicio systemd
ls /usr/share/ollama/.ollama/models  # usuario ollama
```

#### 6. Levantar el contenedor GPU

Reemplaza `MODELS_PATH` con la ruta del paso anterior:

```bash
MODELS_PATH="/var/snap/ollama/common/models"  # ajustar según paso 5

docker run -d \
  --name hermes-qwen32b \
  --runtime=nvidia \
  --gpus all \
  -p 0.0.0.0:11436:11434 \
  -v "${MODELS_PATH}:/root/.ollama/models:ro" \
  -e OLLAMA_HOST=0.0.0.0 \
  -e OLLAMA_NUM_PARALLEL=2 \
  -e OLLAMA_KEEP_ALIVE=30m \
  --restart unless-stopped \
  ollama/ollama:latest
```

#### 7. Verificar GPU y modelos

```bash
# GPU detectada por ollama
docker logs hermes-qwen32b | grep "inference compute"
# Debe mostrar: library=CUDA ... type=GPU

# Modelos disponibles
curl -s http://localhost:11436/api/tags | python3 -c \
  "import sys,json; [print(m['name']) for m in json.load(sys.stdin)['models']]"
```

#### 8. Instalar Hermes en el servidor

```bash
curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash
```

Configurar `~/.hermes/config.yaml`:

```yaml
model:
  default: qwen3:8b
  provider: ollama
  base_url: http://localhost:11436/v1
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
```

---

## Setup de Clientes

### Linux / macOS

```bash
# Con la IP del servidor (ej: 192.168.1.125)
chmod +x scripts/setup-client.sh
./scripts/setup-client.sh 192.168.1.125 11436
```

O manualmente — instalar Hermes y crear `~/.hermes/config.yaml`:

```yaml
model:
  default: qwen3:8b
  provider: ollama
  base_url: http://192.168.1.125:11436/v1   # IP del servidor
  context_length: 65536
  ollama_num_ctx: 65536
toolsets:
- hermes-cli
quick_commands:
  plan: -m qwen3:30b-a3b
agent:
  max_turns: 90
```

### Windows (WSL2)

#### Paso 1 — Instalar WSL2 (PowerShell como Administrador)

```powershell
wsl --install -d Ubuntu
# Reiniciar Windows cuando lo pida
```

#### Paso 2 — Dentro de Ubuntu (WSL)

```bash
# Actualizar e instalar dependencias
sudo apt-get update && sudo apt-get install -y python3 curl git

# Instalar Hermes
curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash
export PATH="$HOME/.local/bin:$PATH"  # agregar al ~/.bashrc también

# Configurar apuntando al servidor LAN
mkdir -p ~/.hermes
cat > ~/.hermes/config.yaml << 'EOF'
model:
  default: qwen3:8b
  provider: ollama
  base_url: http://192.168.1.125:11436/v1   # IP del servidor
  context_length: 65536
  ollama_num_ctx: 65536
toolsets:
- hermes-cli
quick_commands:
  plan: -m qwen3:30b-a3b
agent:
  max_turns: 90
EOF
```

#### Paso 3 — Script automático (alternativa)

```powershell
# Desde PowerShell como Administrador
.\scripts\setup-windows-wsl.ps1
# Edita la variable $OLLAMA_SERVER en el script antes de ejecutar
```

---

## Uso diario

```bash
# Modo implementación (rápido, qwen3:8b por defecto)
hermes

# Modo planificación (razonamiento profundo, qwen3:30b-a3b)
hermes /plan

# Modelo completo (máxima calidad)
hermes -m qwen3:32b

# Sesión en VSCode: abrir terminal integrada y ejecutar hermes
```

### Desde Claude Code

Agregar en tu proyecto `.claude/settings.json` o directamente en la sesión:

```bash
# El agente llama directamente a la API
curl http://192.168.1.125:11436/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{"model":"qwen3:30b-a3b","messages":[{"role":"user","content":"hola"}]}'
```

---

## Gestión del servidor

```bash
# Ver estado del contenedor
docker ps | grep hermes-qwen32b

# Ver modelos cargados en GPU
docker exec hermes-qwen32b ollama ps

# Ver uso de GPU
nvidia-smi

# Logs del servidor
docker logs -f hermes-qwen32b

# Reiniciar
docker restart hermes-qwen32b

# Detener sin borrar
docker stop hermes-qwen32b

# Liberar GPU (descargar modelo activo)
docker exec hermes-qwen32b ollama stop qwen3:8b
```

## Firewall (si el cliente no llega al servidor)

```bash
# Ubuntu/Debian — abrir puerto 11436
sudo ufw allow 11436/tcp
sudo ufw reload

# Verificar que el puerto es accesible desde la red
# (ejecutar desde el cliente)
curl http://IP_SERVIDOR:11436/api/tags
```

---

## Notas de compatibilidad

| Plataforma | Soporte GPU | Notas |
|------------|-------------|-------|
| NVIDIA Jetson (aarch64) | ✓ iGPU + CUDA | Memoria unificada, `snap install ollama` |
| Linux x86_64 + NVIDIA | ✓ CUDA | Instalación estándar |
| Linux x86_64 CPU only | Parcial | Lento en modelos >8B |
| macOS (Apple Silicon) | ✗ | Solo cliente; Metal no soportado en Docker |
| Windows (WSL2) | ✓ si GPU disponible | Seguir guía WSL; GPU pasa a WSL automáticamente |

> En macOS como **cliente** funciona perfecto — solo apunta el `base_url` al servidor Linux.

---

## Troubleshooting

**"model not found"**
```bash
# Verificar que el modelo está en el contenedor
docker exec hermes-qwen32b ollama list
# Si falta, copiar del ollama host o hacer pull dentro del contenedor:
docker exec hermes-qwen32b ollama pull qwen3:8b
```

**"context window below minimum"**
```bash
# Agregar en config.yaml bajo model:
context_length: 65536
ollama_num_ctx: 65536
```

**GPU no detectada (100% CPU)**
```bash
# Verificar runtime nvidia
docker info | grep -i nvidia
# Debe aparecer: Runtimes: nvidia runc

# Si falta, reconfigurar:
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
```

**Puerto no accesible desde red local**
```bash
# El contenedor debe exponerse en 0.0.0.0, no solo localhost
docker inspect hermes-qwen32b | grep HostIp
# Debe ser "" o "0.0.0.0", no "127.0.0.1"
```
