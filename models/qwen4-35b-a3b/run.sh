#!/usr/bin/env bash
set -euo pipefail

# Qwen4-35B-A3B (Unsloth UD-Q4_K_XL) launcher for llama-server on Omarchy
# Tuned for: RTX 5070 Ti (16 GB VRAM, ~14.2 GB free w/ Hyprland) + Ryzen 9 5950X (16c/32t) + 31 GiB RAM
#
# Usage:
#   ./run.sh [12k|128k|low-vram] [--mtp] [extra llama-server args...]
#
# Env overrides:
#   MODEL_DIR   (default: $HOME/Models/Qwen4-35B-A3B-UD-Q4_K_XL)
#   HOST        (default: 127.0.0.1)
#   PORT        (default: 8080)
#   THREADS     (default: 24)
#   MOE_CACHE   (override --moe-cache-mib in MiB)

MODEL_DIR="${MODEL_DIR:-$HOME/Models/Qwen4-35B-A3B-UD-Q4_K_XL}"
MODEL_FILE="${MODEL_FILE:-$MODEL_DIR/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf}"
LLAMA_CPP_DIR="${LLAMA_CPP_DIR:-$HOME/.local/opt/llama.cpp}"
if [[ -x "$LLAMA_CPP_DIR/llama-server" ]]; then
  LLAMA_SERVER="$LLAMA_CPP_DIR/llama-server"
  export LD_LIBRARY_PATH="$LLAMA_CPP_DIR${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
else
  LLAMA_SERVER="llama-server"
fi
HOST="${HOST:-127.0.0.1}"
PORT="${PORT:-8080}"
THREADS="${THREADS:-24}"

PRESET="12k"
USE_MTP=0
EXTRA_ARGS=()

while (($# > 0)); do
  case "$1" in
    12k|128k|low-vram)
      PRESET="$1"
      shift
      ;;
    --mtp)
      USE_MTP=1
      shift
      ;;
    *)
      EXTRA_ARGS+=("$1")
      shift
      ;;
  esac
done

if [[ ! -f "$MODEL_FILE" ]]; then
  echo "Model file not found: $MODEL_FILE" >&2
  echo "Run ./download.sh first to fetch unsloth/Qwen4-35B-A3B-GGUF (UD-Q4_K_XL)." >&2
  exit 1
fi

case "$PRESET" in
  12k)
    CTX=12288
    DEFAULT_MOE_CACHE=9216   # ~3.4 GB base + 9 GB cache = ~12.4 GB VRAM
    ;;
  128k)
    CTX=131072
    DEFAULT_MOE_CACHE=7680   # ~3.1 GB base + ~1.7 GB q8_0 KV + 7.5 GB cache + -ub 1024 = ~13.9 GB VRAM incl. desktop (~2.4 GiB free)
    ;;
  low-vram)
    CTX=12288
    DEFAULT_MOE_CACHE=0      # ~3.4 GB VRAM total (experts stay in RAM)
    ;;
esac

MOE_CACHE="${MOE_CACHE:-$DEFAULT_MOE_CACHE}"

CMD=(
  "$LLAMA_SERVER"
  -m "$MODEL_FILE"
  --alias qwen4-35b-a3b
  --host "$HOST"
  --port "$PORT"
  --jinja
  -ngl 999
  -fa on
  -ctk q8_0
  -ctv q8_0
  -b 2048
  -ub 1024
  -c "$CTX"
  -np 1
  -t "$THREADS"
  -fit off
  -cmoe
  -ot per_layer_token_embd=CPU
)

if (( MOE_CACHE > 0 )); then
  CMD+=(--moe-cache-mib "$MOE_CACHE")
fi

if (( USE_MTP == 1 )); then
  CMD+=(--spec-type draft-mtp --spec-draft-n-max 2)
fi

if (( ${#EXTRA_ARGS[@]} > 0 )); then
  CMD+=("${EXTRA_ARGS[@]}")
fi

echo "Starting Qwen4-35B-A3B ($PRESET, ctx=$CTX, moe-cache=${MOE_CACHE}MiB, mtp=$USE_MTP) on http://${HOST}:${PORT}"
exec "${CMD[@]}"
