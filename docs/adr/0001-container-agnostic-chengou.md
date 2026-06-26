# Chengou stays container-agnostic; isolation is an external opt-in layer

To get host isolation while an orchestrator (Pi/opencode) develops Chengou by dogfooding,
we run Chengou **inside** a container alongside the orchestrator — but Chengou itself knows
nothing about containers. It stays a plain process that reads its ollama endpoint and
orchestrator choice from env/flags, so the identical code runs natively (host
`localhost:11434`) or in a container (host ollama via `host.docker.internal:11434`) with
no change. The container is supplied as an optional outer layer (a Dockerfile/recipe), not
a backend Chengou drives.

## Considered Options

- **A — Chengou launches the container** (a `docker run` backend behind a seam): rejected.
  It couples Chengou to a container runtime exactly where we require Docker to be optional,
  and it inflates the MVP into a container orchestrator.
- **B — Chengou stays plain; container is external** (chosen): satisfies "Docker must not
  be a requisite to build or run Chengou" by construction, keeps Chengou minimal, and the
  only obligation it imposes — externalize the ollama endpoint and orchestrator via
  env/flags — is desirable regardless.

## Consequences

- Chengou must never hard-depend on Docker/Podman; the native `pip`/`npx` path stays
  container-free.
- The ollama base URL and orchestrator selection must be configurable (env/flag), because
  the host and in-container values differ.
- The sandbox is delivered as an **optional `docker` + `docker-compose` development
  recipe** (Pi's "Plain Docker" pattern), checked in as dev-only tooling. It is a
  convenience for isolated dogfooding, never a requirement.
- Implementation note for that recipe (not a Chengou code concern): the containerized Pi
  reaches host ollama via `host.docker.internal:11434`, and ollama must listen on
  `0.0.0.0` (`OLLAMA_HOST=0.0.0.0`) for the container to connect.
