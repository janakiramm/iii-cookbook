#!/usr/bin/env bash
# Boots engine + worker, invokes once, asserts the chain hops both functions, exits 0/1.
set -u

HERE="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$HERE/../.." && pwd)"
PYTHON="${PYTHON:-$REPO_ROOT/.venv/bin/python}"
[[ -x "$PYTHON" ]] || PYTHON="python3"

ENGINE_DIR="$(mktemp -d)"
ENGINE_LOG="$ENGINE_DIR/engine.log"
WORKER_LOG="$(mktemp)"

( cd "$ENGINE_DIR" && exec iii --use-default-config ) > "$ENGINE_LOG" 2>&1 &
ENGINE_PID=$!

cleanup() {
  [[ -n "${WORKER_PID:-}" ]] && kill "$WORKER_PID" 2>/dev/null
  kill "$ENGINE_PID" 2>/dev/null
  sleep 1
  [[ -n "${WORKER_PID:-}" ]] && kill -9 "$WORKER_PID" 2>/dev/null
  kill -9 "$ENGINE_PID" 2>/dev/null
  wait 2>/dev/null
  rm -rf "$ENGINE_DIR" "$WORKER_LOG"
}
trap cleanup EXIT

sleep 2
if ! grep -q "Engine listening" "$ENGINE_LOG"; then
  echo "FAIL: engine did not start"
  cat "$ENGINE_LOG"
  exit 1
fi

"$PYTHON" "$HERE/worker.py" > "$WORKER_LOG" 2>&1 &
WORKER_PID=$!

for _ in $(seq 1 50); do
  grep -q "two-functions-one-trigger ready" "$WORKER_LOG" && break
  sleep 0.2
done
if ! grep -q "two-functions-one-trigger ready" "$WORKER_LOG"; then
  echo "FAIL: worker did not start"
  cat "$WORKER_LOG"
  exit 1
fi

RESPONSE="$(curl -s -X POST http://localhost:3111/greet \
  -H "Content-Type: application/json" \
  -d '{"name":"jane"}')"

echo "response: $RESPONSE"
if echo "$RESPONSE" | grep -q '"Hello, jane!"' \
  && echo "$RESPONSE" | grep -q '"greet::format"'; then
  echo "PASS"
  exit 0
fi

echo "FAIL"
echo "--- engine log ---"
tail -20 "$ENGINE_LOG"
echo "--- worker log ---"
cat "$WORKER_LOG"
exit 1
