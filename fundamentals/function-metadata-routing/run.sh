#!/usr/bin/env bash
# Boots engine + worker, runs three dispatch cases, asserts, exits 0/1.
set -u

HERE="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$HERE/../.." && pwd)"
PYTHON="${PYTHON:-$REPO_ROOT/.venv/bin/python}"
[[ -x "$PYTHON" ]] || PYTHON="python3"

ENGINE_DIR="$(mktemp -d)"
ENGINE_LOG="$ENGINE_DIR/engine.log"
WORKER_LOG="$(mktemp)"

# Step 1: start the engine in its own dir so iii.db doesn't leak into the repo.
# `exec` makes the subshell *become* iii so $! is the iii PID directly.
( cd "$ENGINE_DIR" && exec iii --use-default-config ) > "$ENGINE_LOG" 2>&1 &
ENGINE_PID=$!

cleanup() {
  [[ -n "${WORKER_PID:-}" ]] && kill "$WORKER_PID" 2>/dev/null
  kill "$ENGINE_PID" 2>/dev/null
  # give them a moment, then force.
  sleep 1
  [[ -n "${WORKER_PID:-}" ]] && kill -9 "$WORKER_PID" 2>/dev/null
  kill -9 "$ENGINE_PID" 2>/dev/null
  wait 2>/dev/null
  rm -rf "$ENGINE_DIR" "$WORKER_LOG"
}
trap cleanup EXIT

# Step 2: wait for engine to come up.
sleep 2
if ! grep -q "Engine listening" "$ENGINE_LOG"; then
  echo "FAIL: engine did not start"
  cat "$ENGINE_LOG"
  exit 1
fi

# Step 3: start the worker.
"$PYTHON" "$HERE/worker.py" > "$WORKER_LOG" 2>&1 &
WORKER_PID=$!

# Step 4: wait for worker to register.
sleep 2
if ! grep -q "metadata-routing-worker ready" "$WORKER_LOG"; then
  echo "FAIL: worker did not start"
  cat "$WORKER_LOG"
  exit 1
fi

fail=0

call() {
  curl -s -w "\n%{http_code}" -X POST http://localhost:3111/dispatch \
    -H "Content-Type: application/json" -d "$1"
}

# Step 5: tier=fast -> 200 with "tier" and "fast"
RAW="$(call '{"tier":"fast","payload":{"job":1}}')"
BODY="$(echo "$RAW" | sed '$d')"
CODE="$(echo "$RAW" | tail -n 1)"
echo "fast: HTTP $CODE $BODY"
[[ "$CODE" == "200" ]] || fail=1
echo "$BODY" | grep -q '"tier"' || fail=1
echo "$BODY" | grep -q '"fast"' || fail=1

# Step 6: tier=batch -> 200 with "tier" and "batch"
RAW="$(call '{"tier":"batch","payload":{"job":2}}')"
BODY="$(echo "$RAW" | sed '$d')"
CODE="$(echo "$RAW" | tail -n 1)"
echo "batch: HTTP $CODE $BODY"
[[ "$CODE" == "200" ]] || fail=1
echo "$BODY" | grep -q '"tier"' || fail=1
echo "$BODY" | grep -q '"batch"' || fail=1

# Step 7: tier=unknown -> HTTP 400
RAW="$(call '{"tier":"unknown","payload":{}}')"
BODY="$(echo "$RAW" | sed '$d')"
CODE="$(echo "$RAW" | tail -n 1)"
echo "unknown: HTTP $CODE $BODY"
[[ "$CODE" == "400" ]] || fail=1

if [[ $fail -eq 0 ]]; then
  echo "PASS"
  exit 0
fi

echo "FAIL"
echo "--- engine log ---"
tail -40 "$ENGINE_LOG"
echo "--- worker log ---"
cat "$WORKER_LOG"
exit 1
