# Pi sandbox runs in a container and reaches host ollama via host.docker.internal

The optional Sandbox (ADR-0001) is delivered as `dev/pi-container/`: Pi's "Plain
Docker" pattern, with the repo bind-mounted at `/workspace` and Pi pointed at the
**host's** ollama through `http://host.docker.internal:11434/v1` (an
OpenAI-compatible provider in `~/.pi/agent/models.json`). We chose this over Pi's
heavier isolation options because it needs no extra daemon and no secrets — local
ollama authenticates with a dummy `apiKey: "ollama"`, so the container ships with
zero cloud keys.

## Considered Options

- **Plain Docker** (chosen): one container, repo bind-mounted, host ollama over
  `host.docker.internal`. Simplest local boundary; OCI-portable so Podman/nerdctl
  work too (no Docker-only Compose features), satisfying ADR-0001's portability aim.
- **Gondolin micro-VM / OpenShell** (rejected for now): stronger isolation but
  require an extra runtime/gateway (QEMU, an OpenShell gateway). Over-built for
  dev-only dogfooding; revisit if we need policy-controlled credential/network
  isolation.
- **Bake provider config into the image** (rejected): we bind-mount `models.json`
  and `settings.json` read-only from the recipe instead, so editing them takes
  effect on the next run with no rebuild, and a named volume keeps Pi's sessions
  container-local without exposing the host `~/.pi/agent`.

## Consequences

- **The host is responsible for two prerequisites**, not Chengou: a container
  runtime (Docker Desktop *or* colima — both verified; `host.docker.internal`
  reaches the macOS host under colima too), and ollama listening on `0.0.0.0`
  with a large context window (the agent's system prompt stalls a 4k `num_ctx`).
- **No secrets in the image.** Verified Pi answers a prompt with no cloud API key
  in the environment (pure local ollama).
- **The wall-time cost is agent behaviour, not overhead — and it is promptable.**
  Controlled comparison, repo mounted at `/workspace` both times, only the prompt
  changed: the 4b model took **~129s** on a trivial prompt normally, but **~20s**
  when the prompt told it not to read/scan/analyze the workspace. (A run with no
  `/workspace` mounted at all was **~14s**, ≈ raw ollama's ~16s.) So the minutes
  are Pi *choosing* to explore the project as an Orchestrator (a coding agent),
  not container/startup/inference overhead — and a prompt-level instruction
  suppresses it. This is the opposite of opencode, whose ~245s was overhead even
  on a trivial prompt (see `.private/Evidence/opencode_slow.md`).
- **An unconstrained interactive Pi will edit `/workspace`.** During testing Pi
  treated a stray argument as a task and rewrote `AGENTS.md`. The Sandbox contained
  it — edits stayed inside the worktree, never reaching `main` — which is exactly
  the isolation ADR-0001 calls for.
- Chengou's own code is untouched (ADR-0001 holds); this is dev-only tooling.
