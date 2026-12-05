# omarchy-local-llms

Reproducible local LLM setups and `llama-server` presets on Omarchy Linux.

## Hardware

- **OS:** Omarchy Linux (Arch + Hyprland)
- **GPU:** NVIDIA GeForce RTX 5070 Ti (16 GB VRAM, ~14.2 GB free with desktop)
- **CPU:** AMD Ryzen 9 5950X (16 cores / 32 threads)
- **RAM:** 31 GiB (+ 39 GiB swap)

## Prerequisites

Install CUDA-accelerated `llama.cpp` from Arch `extra` (kept updated via `omarchy update`):

```bash
omarchy pkg add llama-cpp ggml-cuda
```

Verify CUDA device detection:

```bash
llama-server --list-devices
```

## Model Storage

Model weights are stored outside Git in `~/Models/` (all `*.gguf` files are gitignored).

## Models

### Qwen4-35B-A3B (`unsloth/Qwen4-35B-A3B-GGUF`, `UD-Q4_K_XL`)

Mixture-of-Experts model (35B total / ~3B active per token) with a 10.7 GB per-layer token embedding table.
By keeping experts (`-cmoe`) and `per_layer_token_embd` in system RAM while caching hot experts in GPU VRAM (`--moe-cache-mib`), it runs at high speed on a 16 GB GPU without starving Hyprland.

#### 1. Download (~37 GB)

```bash
./models/qwen4-35b-a3b/download.sh
```

#### 2. Run

```bash
# Default: 12k context, 9 GiB GPU expert cache (~12.4 GB VRAM total)
./models/qwen4-35b-a3b/run.sh 12k

# 128k context, 6 GiB GPU expert cache (~12.4 GB VRAM total)
./models/qwen4-35b-a3b/run.sh 128k

# Minimal VRAM: 12k context, no GPU expert cache (~3.4 GB VRAM total)
./models/qwen4-35b-a3b/run.sh low-vram

# Optional: enable built-in multi-token prediction draft head
./models/qwen4-35b-a3b/run.sh 12k --mtp
```

Open the built-in Web UI at `http://127.0.0.1:8080` or point any OpenAI-compatible client at `http://127.0.0.1:8080/v1`.

#### 3. Optional: systemd user service

```bash
mkdir -p ~/.config/systemd/user
ln -sf ~/workspace/gh/emerconn/omarchy-local-llms/systemd/llama-server@.service \
  ~/.config/systemd/user/llama-server@.service
systemctl --user daemon-reload

# Start / stop on demand (frees VRAM & RAM when stopped)
systemctl --user start llama-server@qwen4-35b-a3b
systemctl --user stop llama-server@qwen4-35b-a3b
```

## Benchmarks

| Model | Preset | VRAM | RAM | Prompt (tok/s) | Gen (tok/s) | Notes |
|---|---|---|---|---|---|---|
| Qwen4-35B-A3B `UD-Q4_K_XL` | `12k` | _pending_ | _pending_ | _pending_ | _pending_ | — |
