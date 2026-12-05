#!/usr/bin/env bash
set -euo pipefail

# Install or update prebuilt CUDA 13.5 llama.cpp binaries from ggml-org/llama.cpp
# Usage: ./install-llama-cpp.sh [tag]   (default: latest b* release)

TAG="${1:-}"
INSTALL_DIR="${LLAMA_CPP_DIR:-$HOME/.local/opt/llama.cpp}"
CUDA_VER="${CUDA_VER:-13.5}"

if [[ -z "$TAG" ]]; then
  TAG="$(gh release list --repo ggml-org/llama.cpp --limit 10 --json tagName --jq '[.[] | select(.tagName | startswith("b"))][0].tagName')"
fi

echo "Installing ggml-org/llama.cpp $TAG (CUDA $CUDA_VER) into $INSTALL_DIR ..."
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

gh release download "$TAG" --repo ggml-org/llama.cpp --dir "$TMP_DIR" \
  --pattern "llama-${TAG}-bin-ubuntu-cuda-${CUDA_VER}-x64.tar.gz" \
  --pattern "cudart-llama-${TAG}-bin-ubuntu-cuda-${CUDA_VER}-x64.tar.gz"

rm -rf "$INSTALL_DIR"
mkdir -p "$INSTALL_DIR"

tar -xzf "$TMP_DIR/llama-${TAG}-bin-ubuntu-cuda-${CUDA_VER}-x64.tar.gz" -C "$INSTALL_DIR" --strip-components=1
tar -xzf "$TMP_DIR/cudart-llama-${TAG}-bin-ubuntu-cuda-${CUDA_VER}-x64.tar.gz" -C "$INSTALL_DIR" --strip-components=1

echo "$TAG" > "$INSTALL_DIR/.version"
echo "Installed:"
"$INSTALL_DIR/llama-server" --version
