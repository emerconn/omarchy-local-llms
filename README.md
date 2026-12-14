# omarchy-local-llms

Reproducible local LLM setups and `llama-server` presets on Omarchy Linux.

## Hardware

- **OS:** Omarchy Linux (Arch + Hyprland)
- **GPU:** NVIDIA GeForce RTX 5070 Ti (16 GB VRAM, ~14.2 GB free with desktop)
- **CPU:** AMD Ryzen 9 5950X (16 cores / 32 threads)
- **RAM:** 31 GiB (+ 39 GiB swap)

## Prerequisites

1. **Hugging Face CLI** (for fast Xet model downloads):

```bash
uv tool install huggingface_hub
```

2. **`llama.cpp` with CUDA 13.5 (`b12969+` required for Qwen4):**

Arch's `extra/llama-cpp` (`b12359`) does not yet include the `qwen4` pre-tokenizer. Install or update the latest official CUDA 13.5 prebuilt `llama.cpp` release into `~/.local/opt/llama.cpp/`:

```bash
./scripts/install-llama-cpp.sh
```

Verify CUDA device detection:

```bash
~/.local/opt/llama.cpp/llama-server --list-devices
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

# 128k context, q8_0 KV + 7.5 GiB GPU expert cache + -b 2048 -ub 1024 (~13.9 GB VRAM incl. desktop, ~2.4 GiB free)
./models/qwen4-35b-a3b/run.sh 128k

# Minimal VRAM: 12k context, no GPU expert cache (~3.4 GB VRAM total)
./models/qwen4-35b-a3b/run.sh low-vram

# Optional: enable built-in multi-token prediction draft head
./models/qwen4-35b-a3b/run.sh 12k --mtp
```

Open the built-in Web UI at `http://127.0.0.1:8080` or point any OpenAI-compatible client at `http://127.0.0.1:8080/v1`.

#### 3. Use with Pi (`pi-coding-agent`)

Symlink the tracked `pi/models.json` and the `pi-local` auto-start/auto-stop wrapper:

```bash
ln -sfn ~/workspace/gh/emerconn/omarchy-local-llms/pi/models.json ~/.pi/agent/models.json
ln -sfn ~/workspace/gh/emerconn/omarchy-local-llms/scripts/pi-local.sh ~/.local/bin/pi-local
pi --list-models
```

Then run **`pi-local`** in any project directory — it prompts you to pick a model (1/2/3) if none is running yet, starts `llama-server` (`128k` context by default), reuses the server if you open multiple `pi-local` terminals, and stops `llama-server` to free VRAM/RAM when the last session closes:

```bash
# Interactive model picker (128k context preset)
pi-local

# Skip the prompt with a model flag
pi-local --swift
pi-local --base
pi-local --abliterated

# Override preset or enable MTP draft head
pi-local --12k
pi-local --low-vram
pi-local --mtp
```

*(You can still run `./models/qwen4-35b-a3b/run.sh` manually and connect with plain `pi`. Note: Qwen4's chat template supports thinking levels `off`, `low`, `high`, and `xhigh` — not `medium` — so set `"defaultThinkingLevel": "high"` in `~/.pi/agent/settings.json`.)*

#### 4. Optional: systemd user service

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

| Model | Preset | Build | VRAM (incl. desktop) | RAM RSS | Gen (tok/s) | Notes |
|---|---|---|---|---|---|---|
| Qwen4-35B-A3B `UD-Q4_K_XL` | `12k` (`9 GiB` MoE cache) | `b13002` CUDA 13.5 | 13.5 GiB / 16 GiB | 21.2 GB | 14.8 (cold 1st turn) | Loads in 11s; speeds up once GPU expert cache warms |
| Qwen4-35B-A3B `UD-Q4_K_XL` | `128k` (FP16 KV, `7.5 GiB` cache) | `b13002` CUDA 13.5 | 14.5 GiB / 16 GiB | 25 GiB cached | 76.0 (warm) | 79 tok/s prompt |
| Qwen4-35B-A3B `UD-Q4_K_XL` | `128k` (`q8_0` KV, `8 GiB` cache, MTP) | `b13002` CUDA 13.5 | 14.3 GiB / 16 GiB | 25 GiB cached | 73.8 (warm) | 36 tok/s prompt; MTP hurts when experts are CPU-offloaded |
| Qwen4-35B-A3B `UD-Q4_K_XL` | `128k` (`q8_0` KV, `9 GiB` cache, `-t 16`) | `b13002` CUDA 13.5 | 14.6 GiB / 16 GiB | 25 GiB cached | 93.1 (warm) | 94 tok/s prompt |
| Qwen4-35B-A3B `UD-Q4_K_XL` | `128k` (`q8_0` KV, `9 GiB` cache, `-t 24`) | `b13002` CUDA 13.5 | 14.6 GiB / 16 GiB | 25 GiB cached | **100.4** (short) | 100 tok/s short prompt; 931 tok/s on 5.8k prompt |
| Qwen4-35B-A3B `UD-Q4_K_XL` | `128k` (`q8_0` KV, `8.5 GiB` cache, `-t 24`, `-b 2048 -ub 1024`) | `b13002` CUDA 13.5 | 14.6 GiB / 16 GiB | 25 GiB cached | **89.4** (5.8k prompt) | **1,507 tok/s prefill (+61%, 3.9s for 5.8k tok); ~1.4 GiB free VRAM (current default)** |
