# runpod-ollama

Rent a GPU on RunPod, run a model on it with Ollama, and use it from your own
machine as if it were local. Nothing is kept between sessions: the model is
downloaded each time and the pod is deleted when you finish.

```
your machine:11434  ── SSH tunnel ──>  pod:11434 (Ollama)
```

Ollama has no authentication, so its port is never opened to the internet. Only
SSH is, and only your key can log in.

## Setup (once)

You need `curl`, `jq` and `ssh` on Linux.

1. Push this repo to GitHub. The `build` workflow publishes the image to
   `ghcr.io/<you>/runpod-ollama`.
2. Make the image public, so RunPod can pull it: on GitHub, open the package,
   then **Package settings > Change visibility**. It contains no secrets.
3. Create an API key in the RunPod console, then:

   ```bash
   cp .env.example .env
   ```

   Fill in `RUNPOD_API_KEY` and `IMAGE`. `.env` is ignored by git.

## Each session

```bash
./pod up
./pod tunnel
./pod down
```

`up` creates the pod and downloads the model. `tunnel` stays open while you
work, so use a second terminal for everything else. `down` deletes the pod.

With the tunnel open:

```bash
curl http://localhost:11434/api/chat -d '{
  "model": "qwen3-coder:30b", "stream": false,
  "messages": [{"role": "user", "content": "Explain SSRF in two sentences."}]
}'
```

Tools that speak the OpenAI API can use `http://localhost:11434/v1`.

## Let the model use the pod

```bash
./pod agent
```

This installs [OpenCode](https://opencode.ai), Node, npm and Python on the pod and
opens OpenCode with your model. Ask for a task and the model runs commands, installs
packages and edits files by itself, as root and **without asking first**.

- Files go in `/root/work` on the pod. Copy them to and from your machine with:

  ```bash
  tar -cz my-project | ./pod ssh 'tar -C /root/work -xz'
  ./pod ssh 'tar -C /root/work -cz .' > work.tar.gz
  ```

- To leave it working, press `Ctrl+b` then `d`. `./pod agent` brings you back.
- Do not put passwords, API keys or private code on the pod while you use this.
  Packages the agent installs can read everything there.
- The Hugging Face key (`OLLAMA_KEY`) is removed from the pod first. Download any
  other gated models before you start the agent.
- RunPod puts a `RUNPOD_API_KEY` of its own on every pod, which the agent could read.
- The agent is told to test only targets on the pod. That is an instruction, not a
  block: the pod has normal internet access, and you are responsible for what it does.

## Other commands

`./pod gpus`, `./pod status`, `./pod ssh`.

## Gated Hugging Face models

Some models can only be downloaded by an account that accepted their terms.
Every pod can use the same key to sign in to that account:

1. Accept the terms on the model's page.
2. Create a key only for this, with no passphrase:

   ```bash
   ssh-keygen -t ed25519 -N "" -C runpod-ollama -f ~/.ssh/runpod-ollama-hf
   ```

3. Add the `.pub` file to https://huggingface.co/settings/keys.
4. Set `OLLAMA_KEY=~/.ssh/runpod-ollama-hf` in `.env`.

`./pod up` copies the private key to the pod over SSH. While the key is on your
Hugging Face account, anyone holding it can act as you there, so do not reuse
your normal SSH key, prefer `CLOUD=SECURE`, and remove it if you stop using it.

## Cost

- The pod bills from `up` until `down`. Closing the tunnel does not stop it.
- As a safety net, RunPod stops the pod after `MAX_HOURS` (4 by default). Still
  run `./pod down` afterwards to delete it.
- If `up` fails halfway, the pod may still be running. Run `./pod down`.

## Good to know

- Everything on the pod is lost at `down`. Keep your notes on your own machine.
- Do not scan or attack other systems from the pod. Run practice targets on the pod
  itself.
- With `CLOUD=COMMUNITY` the pod runs on third-party hardware. Do not send it
  anything confidential.
