#!/usr/bin/env bash
set -euo pipefail

# Fetch ukisai/Swift-Qwen4-35B-A3B-GGUF (Q4_K_XL + mmproj-BF16.gguf, ~35 GiB) into ~/Models/
# Pulls from the local NAS via scp by default; pass --hf to download from Hugging Face instead.
#
# Usage:
#   ./download.sh [--nas|--hf]

MODEL_DIR="${MODEL_DIR:-$HOME/Models/Swift-Qwen4-35B-A3B-Q4_K_XL}"
NAS_HOST="${NAS_HOST:-claude@172.21.0.20}"
NAS_MODEL_PATH="${NAS_MODEL_PATH:-/models/ukisai/Swift-Qwen4-35B-A3B-GGUF}"
SOURCE="nas"

case "${1:-}" in
  ""|--nas) SOURCE="nas" ;;
  --hf)     SOURCE="hf" ;;
  *)
    echo "Usage: $0 [--nas|--hf]" >&2
    exit 1
    ;;
esac

mkdir -p "$MODEL_DIR"

if [[ "$SOURCE" == "nas" ]]; then
  echo "Pulling Swift-Qwen4-35B-A3B (Q4_K_XL + mmproj-BF16.gguf) from $NAS_HOST:$NAS_MODEL_PATH to $MODEL_DIR ..."
  scp \
    "$NAS_HOST:$NAS_MODEL_PATH/Q4_K_XL/Swift-Qwen4-35B-A3B-Q4_K_XL-00001-of-00002.gguf" \
    "$NAS_HOST:$NAS_MODEL_PATH/Q4_K_XL/Swift-Qwen4-35B-A3B-Q4_K_XL-00002-of-00002.gguf" \
    "$NAS_HOST:$NAS_MODEL_PATH/mmproj-BF16.gguf" \
    "$MODEL_DIR/"
else
  TMP_DIR="$HOME/Models/Swift-Qwen4-35B-A3B-GGUF-tmp"
  echo "Downloading ukisai/Swift-Qwen4-35B-A3B-GGUF (Q4_K_XL + mmproj-BF16.gguf) to $MODEL_DIR ..."
  hf download \
    ukisai/Swift-Qwen4-35B-A3B-GGUF \
    --include "Q4_K_XL/*" "mmproj-BF16.gguf" \
    --local-dir "$TMP_DIR"

  mv -f "$TMP_DIR/Q4_K_XL/"* "$MODEL_DIR/"
  [[ -f "$TMP_DIR/mmproj-BF16.gguf" ]] && mv -f "$TMP_DIR/mmproj-BF16.gguf" "$MODEL_DIR/"
  rm -rf "$TMP_DIR"
  rm -rf "$HOME/.cache/huggingface/hub/models--ukisai--Swift-Qwen4-35B-A3B-GGUF"
fi

echo "Done:"
ls -lh "$MODEL_DIR"
