# Chengou

A minimal, unix-philosophy Ralph-loop implementation: an agent that drives a coding
agent to work through a backlog of small tasks ("robots build robots"). The project's
two founding requirements come from the pains of an earlier tool: **plain,
copy-pasteable stdout** and **a real persistent log**.

## Language

**Implementation loop**:
The AFK ("night shift") activity Chengou automates: repeatedly pick one small task off
the backlog, implement it, and commit, until the backlog is drained. Chengou's entire
scope is this loop — not the human "day shift" planning that fills the backlog.
_Avoid_: night shift (a gloss only), agent loop.

**Iteration**:
One pass through the implementation loop — one task picked, worked, committed. In Phase 1
Chengou performs a single iteration with no surrounding loop yet.
_Avoid_: run, cycle, tick.

**Orchestrator**:
The coding-agent CLI that Chengou drives to do the actual editing and inference
(currently **opencode** or **Pi**). Chengou is a thin driver around an orchestrator;
it does not call the model directly.
_Avoid_: agent, coding agent, model, provider.

**Backlog**:
The curated list of small, well-scoped tasks the implementation loop pulls from. Produced
by human "day shift" planning, which is out of Chengou's scope.
_Avoid_: queue, todo, PRD (PRD is one possible serialization of the backlog).

**Sandbox**:
The optional container in which Chengou + an orchestrator run isolated from the host, so
the orchestrator can edit the project under development but cannot affect the rest of the
host. Strictly opt-in: Chengou itself is container-agnostic and needs no container to run.
_Avoid_: jail, vm, docker (Docker is one runtime; the concept is runtime-agnostic).
