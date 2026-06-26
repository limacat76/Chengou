# Pi sandbox — optional dev tooling

Run the **Pi** coding agent inside a container that bind-mounts this repo and
talks to your **host's** ollama. This lets an orchestrator edit Chengou while
isolated from the rest of the host (the **Sandbox** in `CONTEXT.md`).

> **This is opt-in dev tooling, not a runtime dependency.** Chengou itself is
> container-agnostic and needs no container to build or run (see
> `docs/adr/0001-container-agnostic-chengou.md`). Nothing here touches Chengou's
> own code.

## Two prerequisites

1. **A container runtime** — a running Docker daemon (Docker Desktop or
   `colima start`) or Podman. The bare `docker` CLI is not enough; `docker info`
   must succeed.
2. **Host ollama listening on `0.0.0.0`** — by default ollama binds loopback
   only, so the container gets connection-refused. Set it and restart:

   ```bash
   launchctl setenv OLLAMA_HOST 0.0.0.0     # macOS (Homebrew launchd ollama)
   brew services restart ollama
   curl localhost:11434/v1/models           # confirm it still answers
   ```

   (Or, if you run ollama by hand: `OLLAMA_HOST=0.0.0.0 ollama serve`.)
   Also make sure ollama's context window is large — a 4k `num_ctx` stalls on
   the agent's big system prompt; use a generous value (e.g. 131k).

## Run it

From this directory:

```bash
docker compose build
docker compose run --rm pi          # interactive Pi, editing this repo at /workspace
```

One-shot (non-interactive):

```bash
docker compose run --rm pi -p "Summarize README.md" --model qwen3.5:4b
```

`--model` is optional — `settings.json` defaults to `qwen3.5:9b`. Use
`qwen3.5:4b` for speed.

## Smoke test

`./smoke-test.sh` runs the full 6-step plan (runtime up → image builds →
container reaches host ollama → mount write-through → Pi answers a throwaway
prompt → same with no cloud key). Select the model with `--model` (default
`qwen3.5:4b`):

```bash
./smoke-test.sh                      # fast (4b)
./smoke-test.sh --model qwen3.5:9b
```

## How Pi is wired to ollama

- `models.json` — registers an OpenAI-compatible `ollama` provider at
  `http://host.docker.internal:11434/v1` (the host, from inside the container).
  `apiKey` is the dummy `"ollama"` (ollama ignores it) — **no cloud secret is
  needed** for pure-local inference. `compat.supportsDeveloperRole: false` sends
  the system prompt as a `system` message (safer for ollama).
- `settings.json` — sets `defaultProvider`/`defaultModel` so `pi` picks ollama
  without a flag.
- Both files are bind-mounted read-only into `/root/.pi/agent`, so editing them
  here takes effect on the next `run` with no rebuild.

**Keep `contextWindow` ≤ ollama's served window.** Each model's `contextWindow`
in `models.json` (currently `131072`) must not exceed what the host ollama
actually serves — i.e. `OLLAMA_CONTEXT_LENGTH` / the `CONTEXT` column in
`ollama ps` (also `131072` here). `contextWindow` is only what *Pi* believes, and
it sizes its prompts to `contextWindow − maxTokens`; if that exceeds ollama's
`num_ctx`, ollama silently truncates the oldest tokens (your system prompt) and
the agent degrades. If you raise `OLLAMA_CONTEXT_LENGTH`, bump `contextWindow` to
match — not above. `maxTokens` (`32768`) is the per-turn output reserve.

To use a different host model, add it to the `models` array in `models.json`
(the `id` must match the ollama model name exactly, e.g. `granite4.1:8b`).

## Files

| File | Purpose |
|------|---------|
| `Dockerfile` | `node:24-bookworm-slim` + Pi + `git`/`ripgrep`/`curl`. |
| `docker-compose.yml` | Service `pi`; bind-mounts repo at `/workspace`; `host.docker.internal` wiring; named volume for `/root/.pi/agent`. |
| `models.json` | Pi → host-ollama provider config. |
| `settings.json` | Default provider/model. |
| `smoke-test.sh` | Automated 6-step test plan. |

## Networking notes

- **macOS / Docker Desktop:** `host.docker.internal` resolves automatically.
- **Linux:** the `extra_hosts: ["host.docker.internal:host-gateway"]` in the
  compose file provides it (harmless on macOS).
- The recipe avoids Docker-only Compose features, so Podman/nerdctl can run it
  too (OCI-portable, per ADR-0001).
