#!/usr/bin/env bash
# Container entrypoint: start sshd, start Ollama, download $MODEL.
set -euo pipefail

log() { echo "[start] $*"; }

if [[ -z "${PUBLIC_KEY:-}" ]]; then
  log "ERROR: PUBLIC_KEY is empty, so nobody could log in."
  exit 1
fi

install -d -m 700 /root/.ssh
printf '%s\n' "$PUBLIC_KEY" > /root/.ssh/authorized_keys
chmod 600 /root/.ssh/authorized_keys

ssh-keygen -A
mkdir -p /run/sshd
/usr/sbin/sshd
log "sshd is running"

if command -v nvidia-smi >/dev/null && nvidia-smi -L; then
  log "GPU found"
else
  log "WARNING: no GPU found, Ollama will run on the CPU"
fi

ollama serve &
ollama_pid=$!
trap 'kill "$ollama_pid" 2>/dev/null' TERM INT

until curl -fsS -o /dev/null http://127.0.0.1:11434/api/version 2>/dev/null; do
  kill -0 "$ollama_pid" 2>/dev/null || { log "ERROR: Ollama did not start"; exit 1; }
  sleep 1
done
log "Ollama is running"

if [[ -n "${MODEL:-}" ]]; then
  log "downloading $MODEL"
  if ollama pull "$MODEL" >/tmp/pull.log 2>&1; then
    log "$MODEL is ready"
  else
    log "WARNING: could not download $MODEL (see /tmp/pull.log)"
  fi
fi

wait "$ollama_pid"
