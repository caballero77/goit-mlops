#!/usr/bin/env bash
set -euo pipefail

LOG_FILE="$(dirname "$0")/install.log"

log() {
    local msg="[$(date '+%Y-%m-%d %H:%M:%S')] $*"
    echo "$msg"
    echo "$msg" >> "$LOG_FILE"
}

log "=== Starting environment setup ==="

# ── Docker ────────────────────────────────────────────────────────────────────
if command -v docker &>/dev/null; then
    log "Docker already installed: $(docker --version)"
else
    log "Installing Docker..."
    curl -fsSL https://get.docker.com | sh
    sudo usermod -aG docker "$USER" || true
    log "Docker installed: $(docker --version)"
fi

# ── Docker Compose ────────────────────────────────────────────────────────────
if command -v docker-compose &>/dev/null || docker compose version &>/dev/null 2>&1; then
    if command -v docker-compose &>/dev/null; then
        log "Docker Compose already installed: $(docker-compose --version)"
    else
        log "Docker Compose plugin already installed: $(docker compose version)"
    fi
else
    log "Installing Docker Compose plugin..."
    sudo apt-get update -qq
    sudo apt-get install -y docker-compose-plugin
    log "Docker Compose installed: $(docker compose version)"
fi

# ── Python ≥ 3.9 ──────────────────────────────────────────────────────────────
PYTHON_OK=false
for py in python3 python; do
    if command -v "$py" &>/dev/null; then
        PY_VER=$("$py" -c "import sys; print(f'{sys.version_info.major}.{sys.version_info.minor}')")
        PY_MAJOR=$(echo "$PY_VER" | cut -d. -f1)
        PY_MINOR=$(echo "$PY_VER" | cut -d. -f2)
        if [ "$PY_MAJOR" -ge 3 ] && [ "$PY_MINOR" -ge 9 ]; then
            PYTHON_BIN="$py"
            PYTHON_OK=true
            log "Python already installed: $($py --version)"
            break
        fi
    fi
done

if [ "$PYTHON_OK" = false ]; then
    log "Installing Python 3.11..."
    sudo apt-get update -qq
    sudo apt-get install -y python3.11 python3.11-venv python3.11-distutils
    PYTHON_BIN="python3.11"
    log "Python installed: $($PYTHON_BIN --version)"
fi

# ── pip ───────────────────────────────────────────────────────────────────────
if "$PYTHON_BIN" -m pip --version &>/dev/null; then
    log "pip already installed: $($PYTHON_BIN -m pip --version)"
else
    log "Installing pip..."
    curl -fsSL https://bootstrap.pypa.io/get-pip.py | "$PYTHON_BIN"
    log "pip installed: $($PYTHON_BIN -m pip --version)"
fi

# ── Python packages ───────────────────────────────────────────────────────────
install_py_pkg() {
    local pkg="$1"
    local import_name="${2:-$1}"
    if "$PYTHON_BIN" -c "import $import_name" &>/dev/null; then
        local ver
        ver=$("$PYTHON_BIN" -c "import importlib.metadata; print(importlib.metadata.version('$pkg'))" 2>/dev/null || echo "unknown")
        log "Python package '$pkg' already installed (version: $ver)"
    else
        log "Installing Python package '$pkg'..."
        "$PYTHON_BIN" -m pip install --quiet "$pkg"
        local ver
        ver=$("$PYTHON_BIN" -c "import importlib.metadata; print(importlib.metadata.version('$pkg'))" 2>/dev/null || echo "unknown")
        log "Installed '$pkg' (version: $ver)"
    fi
}

install_py_pkg "torch"
install_py_pkg "torchvision"
install_py_pkg "pillow" "PIL"
install_py_pkg "django" "django"

# ── Version summary ───────────────────────────────────────────────────────────
log "=== Version summary ==="
log "Docker:         $(docker --version 2>/dev/null || echo 'not found')"
log "Docker Compose: $(docker compose version 2>/dev/null || docker-compose --version 2>/dev/null || echo 'not found')"
log "Python:         $($PYTHON_BIN --version 2>/dev/null || echo 'not found')"
log "pip:            $($PYTHON_BIN -m pip --version 2>/dev/null || echo 'not found')"
log "torch:          $($PYTHON_BIN -c "import torch; print(torch.__version__)" 2>/dev/null || echo 'not found')"
log "torchvision:    $($PYTHON_BIN -c "import torchvision; print(torchvision.__version__)" 2>/dev/null || echo 'not found')"
log "Pillow:         $($PYTHON_BIN -c "import PIL; print(PIL.__version__)" 2>/dev/null || echo 'not found')"
log "Django:         $($PYTHON_BIN -c "import django; print(django.__version__)" 2>/dev/null || echo 'not found')"
log "=== Setup complete ==="
