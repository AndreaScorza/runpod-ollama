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

Other commands: `./pod gpus`, `./pod status`, `./pod ssh`.

## Cost

- The pod bills from `up` until `down`. Closing the tunnel does not stop it.
- As a safety net, RunPod stops the pod after `MAX_HOURS` (4 by default). Still
  run `./pod down` afterwards to delete it.
- If `up` fails halfway, the pod may still be running. Run `./pod down`.

## Good to know

- Everything on the pod is lost at `down`. Keep your notes on your own machine.
- The pod is for inference only. Do not run scans or attacks from it.
- With `CLOUD=COMMUNITY` the pod runs on third-party hardware. Do not send it
  anything confidential.
