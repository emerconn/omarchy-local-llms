#!/usr/bin/env bash
set -euo pipefail

# Launch Pi against local Qwen4-35B-A3B llama-server, auto-starting on open
# and auto-stopping when the last pi-local session exits.
#
# Usage:
#   pi-local [--128k|--12k|--low-vram] [--base] [--mtp] [pi args...]

SCRIPT_PATH="$(readlink -f "${BASH_SOURCE[0]}")"
REPO_DIR="$(cd "$(dirname "$SCRIPT_PATH")/.." && pwd)"
MODEL_NAME="qwen4-35b-a3b-abliterated"

HOST="${HOST:-127.0.0.1}"
PORT="${PORT:-8080}"
HEALTH_URL="http://${HOST}:${PORT}/health"

STATE_DIR="${XDG_RUNTIME_DIR:-/tmp}/pi-local"
SESSIONS_DIR="$STATE_DIR/sessions"
PID_FILE="$STATE_DIR/server.pid"
LOG_FILE="$STATE_DIR/server.log"
LOCK_FILE="$STATE_DIR/lock"

PRESET="128k"
RUN_FLAGS=()
PI_ARGS=()

while (($# > 0)); do
  case "$1" in
    --128k)     PRESET="128k"; shift ;;
    --12k)      PRESET="12k"; shift ;;
    --low-vram) PRESET="low-vram"; shift ;;
    --base)     MODEL_NAME="qwen4-35b-a3b"; shift ;;
    --mtp)      RUN_FLAGS+=(--mtp); shift ;;
    --)         shift; PI_ARGS+=("$@"); break ;;
    *)          PI_ARGS+=("$1"); shift ;;
  esac
done

RUNNER="$REPO_DIR/models/$MODEL_NAME/run.sh"

mkdir -p "$SESSIONS_DIR"

prune_dead_sessions() {
  local f pid
  for f in "$SESSIONS_DIR"/*; do
    [[ -e "$f" ]] || continue
    pid="${f##*/}"
    if ! kill -0 "$pid" 2>/dev/null; then
      rm -f "$f"
    fi
  done
}

server_healthy() {
  curl -sf "$HEALTH_URL" 2>/dev/null | grep -q ok
}

cleanup() {
  (
    flock -x 9
    rm -f "$SESSIONS_DIR/$$"
    prune_dead_sessions

    local remaining=0
    local f
    for f in "$SESSIONS_DIR"/*; do
      [[ -e "$f" ]] && remaining=$((remaining + 1))
    done

    if (( remaining == 0 )) && [[ -f "$PID_FILE" ]]; then
      local spid
      spid="$(cat "$PID_FILE" 2>/dev/null || true)"
      if [[ -n "$spid" ]] && kill -0 "$spid" 2>/dev/null; then
        echo "Stopping local llama-server (pid $spid)..." >&2
        kill "$spid" 2>/dev/null || true
        for _ in $(seq 1 25); do
          kill -0 "$spid" 2>/dev/null || break
          sleep 0.2
        done
        if kill -0 "$spid" 2>/dev/null; then
          kill -9 "$spid" 2>/dev/null || true
        fi
        echo "Stopped local llama-server (VRAM/RAM freed)." >&2
      fi
      rm -f "$PID_FILE"
    fi
  ) 9>"$LOCK_FILE"
}

trap cleanup EXIT INT TERM

# Register session and start server if needed
(
  flock -x 9
  prune_dead_sessions
  touch "$SESSIONS_DIR/$$"

  if server_healthy; then
    echo "Using already-running llama-server at http://${HOST}:${PORT}" >&2
  else
    echo "Starting $MODEL_NAME ($PRESET) in background (log: $LOG_FILE)..." >&2
    HOST="$HOST" PORT="$PORT" setsid "$RUNNER" "$PRESET" "${RUN_FLAGS[@]}" >"$LOG_FILE" 2>&1 </dev/null 9>&- &
    spid=$!
    echo "$spid" > "$PID_FILE"

    ready=0
    for i in $(seq 1 120); do
      if ! kill -0 "$spid" 2>/dev/null; then
        echo "llama-server exited unexpectedly. Recent log:" >&2
        tail -n 25 "$LOG_FILE" >&2 || true
        rm -f "$PID_FILE"
        exit 1
      fi
      if server_healthy; then
        echo "Model ready after ${i}s." >&2
        ready=1
        break
      fi
      sleep 1
    done

    if (( ready == 0 )); then
      echo "Timed out waiting for llama-server. Check $LOG_FILE" >&2
      exit 1
    fi
  fi
) 9>"$LOCK_FILE"

pi "${PI_ARGS[@]}"
