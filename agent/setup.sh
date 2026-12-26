#!/usr/bin/env bash
# Runs on the pod, started by `./pod agent`. Installs OpenCode and developer tools,
# and points OpenCode at the model Ollama already has. Safe to run again.
# Usage: setup.sh MODEL CONTEXT_TOKENS
set -euo pipefail

MODEL=$1
CONTEXT=$2

OPENCODE_VERSION=2.6.7
OPENCODE_SHA256=528ca8f31e1260ac12e3a1898227637fec5254fd0286f0b56dbe740b8ba87217
NODE_VERSION=26.15.1
NODE_SHA256=382e7f8a496c242fcfa2063d23d7904cb5b0629a6cb059e26548f047511e41ae

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
log() { echo "[agent] $*"; }

# fetch URL SHA256 FILE
fetch() {
  curl -fsSL --retry 3 -o "$3" "$1"
  echo "$2  $3" | sha256sum -c --quiet -
}

ollama show "$MODEL" >/dev/null 2>&1 ||
  { log "ERROR: $MODEL is not on the pod. Download it first: ollama pull $MODEL"; exit 1; }

if [[ ! -e /root/.agent-tools ]]; then
  log "installing tools (about a minute, first time only)"
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq
  apt-get install -y -qq --no-install-recommends \
    build-essential ca-certificates curl git jq less procps python3 python3-pip \
    python3-venv ripgrep tmux unzip xz-utils >/dev/null

  tmp=$(mktemp -d)
  fetch "https://nodejs.org/dist/v$NODE_VERSION/node-v$NODE_VERSION-linux-x64.tar.xz" \
    "$NODE_SHA256" "$tmp/node.tar.xz"
  tar -xJf "$tmp/node.tar.xz" -C /usr/local --strip-components=1 --no-same-owner \
    --exclude='*.md' --exclude='*/LICENSE'
  fetch "https://github.com/anomalyco/opencode/releases/download/v$OPENCODE_VERSION/opencode-linux-x64.tar.gz" \
    "$OPENCODE_SHA256" "$tmp/opencode.tar.gz"
  mkdir "$tmp/opencode"
  tar -xzf "$tmp/opencode.tar.gz" -C "$tmp/opencode" --no-same-owner
  install -m 755 "$(find "$tmp/opencode" -type f -name opencode | head -1)" /usr/local/bin/opencode
  rm -rf "$tmp"
  touch /root/.agent-tools
fi

# The agent can read everything on this machine. Swap the key that signs in to
# Hugging Face for a fresh one that opens nothing (Ollama still needs a key).
if [[ ! -e /root/.agent-key ]]; then
  rm -f /root/.ollama/id_ed25519 /root/.ollama/id_ed25519.pub
  ssh-keygen -q -t ed25519 -N '' -C ollama -f /root/.ollama/id_ed25519
  touch /root/.agent-key
fi

# Same weights, longer memory: agents fill the context quickly.
printf 'FROM %s\nPARAMETER num_ctx %s\n' "$MODEL" "$CONTEXT" > /root/.agent-modelfile
ollama create agent -f /root/.agent-modelfile >/dev/null 2>&1

mkdir -p /root/work /root/.config/opencode
cp "$here/AGENTS.md" /root/.config/opencode/AGENTS.md
# Full control: every action is allowed without asking. Only the model on this pod
# may be used, so nothing is sent to another AI provider.
jq -n --argjson context "$CONTEXT" '{
  "$schema": "https://opencode.ai/config.json",
  model: "ollama/agent",
  permissions: [{action: "*", resource: "*", effect: "allow"}],
  policies: [
    {action: "provider.use", resource: "*", effect: "deny"},
    {action: "provider.use", resource: "ollama", effect: "allow"}
  ],
  share: "disabled",
  update: "disable",
  providers: {ollama: {
    settings: {baseURL: "http://127.0.0.1:11434/v1"},
    models: {agent: {
      name: "agent",
      capabilities: {tools: true, input: ["text"], output: ["text"]},
      limit: {context: $context, output: 8192}
    }}
  }}
}' > /root/.config/opencode/opencode.json

log "ready: OpenCode $OPENCODE_VERSION, Node $(node --version), npm $(npm --version)"
