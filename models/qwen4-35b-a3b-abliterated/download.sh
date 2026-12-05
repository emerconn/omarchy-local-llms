#!/usr/bin/env bash
set -euo pipefail

# Download SC117/Qwen4-35B-A3B-abliterated-UD-GGUF (UD-Q4_K_M, ~35.2 GB) into ~/Models/
MODEL_DIR="${MODEL_DIR:-$HOME/Models/Qwen4-35B-A3B-abliterated-UD-Q4_K_M}"
TMP_DIR="$HOME/Models/Qwen4-35B-A3B-abliterated-GGUF-tmp"
mkdir -p "$MODEL_DIR"

echo "Downloading SC117/Qwen4-35B-A3B-abliterated-UD-GGUF (UD-Q4_K_M) to $MODEL_DIR ..."
hf download \
  SC117/Qwen4-35B-A3B-abliterated-UD-GGUF \
  --include "UD-Q4_K_M/*" "mmproj-BF16.gguf" \
  --local-dir "$TMP_DIR"

mv -f "$TMP_DIR/UD-Q4_K_M/"* "$MODEL_DIR/"
[[ -f "$TMP_DIR/mmproj-BF16.gguf" ]] && mv -f "$TMP_DIR/mmproj-BF16.gguf" "$MODEL_DIR/"
rm -rf "$TMP_DIR"

# Remove empty HF cache metadata stub if created by --local-dir
rm -rf "$HOME/.cache/huggingface/hub/models--SC117--Qwen4-35B-A3B-abliterated-UD-GGUF"

echo "Done:"
ls -lh "$MODEL_DIR"
