#!/usr/bin/env bash
# Chengou Pi-sandbox smoke test — the 6-step plan from the prototype brief,
# automated. Run from this directory:  ./smoke-test.sh  [model]
#
# Default model is qwen3.5:4b (fast). Pass qwen3.5:9b for the heavier one.
# Requires: a running container runtime (Docker daemon / Podman) + host ollama
# on 0.0.0.0:11434. See README.md for prerequisites.
set -u

MODEL="qwen3.5:4b"
while [ $# -gt 0 ]; do
  case "$1" in
    --model)   MODEL="${2:?--model requires a value}"; shift 2 ;;
    --model=*) MODEL="${1#*=}"; shift ;;
    -h|--help) echo "usage: $(basename "$0") [--model <name>]   (default: qwen3.5:4b)"; exit 0 ;;
    *) echo "unknown argument: $1" >&2
       echo "usage: $(basename "$0") [--model <name>]" >&2; exit 2 ;;
  esac
done
PROMPT="Tell me something about the game wipeout from Psygnosis"
cd "$(dirname "$0")"

# Resolve a compose command (plugin form or standalone) and a timeout wrapper.
if docker compose version >/dev/null 2>&1; then COMPOSE="docker compose"
elif command -v docker-compose >/dev/null 2>&1; then COMPOSE="docker-compose"
else echo "FAIL: no 'docker compose' or 'docker-compose' found"; exit 1; fi

if command -v timeout >/dev/null 2>&1; then TIMEOUT="timeout"
elif command -v gtimeout >/dev/null 2>&1; then TIMEOUT="gtimeout"   # macOS via coreutils
else TIMEOUT=""; fi
# Guard the model runs (steps 5-6): a hung Pi/ollama should fail, not block forever.
# If neither timeout nor gtimeout is on the host, TIMED is empty and the runs are
# simply unwrapped (best-effort) rather than failing the whole script.
PI_TIMEOUT="${PI_TIMEOUT:-600}"
TIMED="${TIMEOUT:+$TIMEOUT $PI_TIMEOUT}"

pass() { echo "  PASS: $*"; }
fail() { echo "  FAIL: $*"; exit 1; }

echo "== Step 1: pre-flight =="
docker info >/dev/null 2>&1 || fail "no container runtime reachable (start Docker/Podman)"
pass "container runtime up"
curl -fsS localhost:11434/v1/models >/dev/null 2>&1 || fail "host ollama not answering on localhost:11434"
pass "host ollama up"

echo "== Step 2: image builds =="
$COMPOSE build || fail "compose build failed"
$COMPOSE run --rm --entrypoint pi pi --version && pass "pi runs in container" || fail "pi --version failed"

echo "== Step 3: container -> host ollama reachability =="
$COMPOSE run --rm --entrypoint curl pi -fsS http://host.docker.internal:11434/v1/models >/dev/null \
  && pass "container reached host ollama via host.docker.internal" \
  || fail "container CANNOT reach host ollama — check OLLAMA_HOST=0.0.0.0 / extra_hosts"

echo "== Step 4: mount write-through (both directions) =="
MARK="smoke-$$-$(date +%s)"
$COMPOSE run --rm --entrypoint bash pi -c "echo from-container > /workspace/.$MARK" || fail "container write failed"
[ -f "../../.$MARK" ] && pass "container->host write-through" || fail "file did not appear on host"
echo from-host > "../../.$MARK"
GOT=$($COMPOSE run --rm --entrypoint cat pi "/workspace/.$MARK" | tr -d '\r\n')
[ "$GOT" = "from-host" ] && pass "host->container write-through" || fail "host edit not visible in container"
rm -f "../../.$MARK"

echo "== Step 5: Pi -> ollama smoke ($MODEL) =="
START=$(date +%s)
echo "  prompt: $PROMPT"
$TIMED $COMPOSE run --rm --entrypoint pi pi -p "$PROMPT" --model "$MODEL" \
  || fail "pi -p run failed (or exceeded ${PI_TIMEOUT}s)"
echo "  wall-time: $(( $(date +%s) - START ))s (compare vs opencode's ~245-324s baseline)"
pass "Pi answered via host ollama"

echo "== Step 6: no-secret check (no cloud key in env) =="
START=$(date +%s)
$TIMED env -u ANTHROPIC_API_KEY -u OPENAI_API_KEY \
  $COMPOSE run --rm --entrypoint pi pi -p "$PROMPT" --model "$MODEL" \
  && pass "Pi answered with NO cloud API key (pure local ollama)" \
  || fail "Pi needs a cloud key even for local-only (or exceeded ${PI_TIMEOUT}s)"
echo "  wall-time: $(( $(date +%s) - START ))s"

echo
echo "ALL STEPS PASSED."
