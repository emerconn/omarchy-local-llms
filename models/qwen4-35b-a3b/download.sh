#!/usr/bin/env bash
set -euo pipefail

# Download Unsloth Qwen4-35B-A3B UD-Q4_K_XL (~37 GB split GGUF) into ~/Models/
MODEL_DIR="${MODEL_DIR:-$HOME/Models/Qwen4-35B-A3B-UD-Q4_K_XL}"
mkdir -p "$MODEL_DIR"

echo "Downloading unsloth/Qwen4-35B-A3B-GGUF (UD-Q4_K_XL) to $MODEL_DIR ..."
uvx --from huggingface_hub hf download \
  unsloth/Qwen4-35B-A3B-GGUF \
  --include "UD-Q4_K_XL/*" \
  --local-dir "$HOME/Models/Qwen4-35B-A3B-GGUF-tmp"

# Flatten UD-Q4_K_XL/ into $MODEL_DIR so paths stay predictable
mv -f "$HOME/Models/Qwen4-35B-A3B-GGUF-tmp/UD-Q4_K_XL/"* "$MODEL_DIR/"
rm -rf "$HOME/Models/Qwen4-35B-A3B-GGUF-tmp"

echo "Done:"
ls -lh "$MODEL_DIR"
