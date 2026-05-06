#!/usr/bin/env bash
# Boots engine + worker, exercises GET (query param) and POST (JSON body), exits 0/1.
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
  grep -q "hello-input ready" "$WORKER_LOG" && break
  sleep 0.2
done
if ! grep -q "hello-input ready" "$WORKER_LOG"; then
  echo "FAIL: worker did not start"
  cat "$WORKER_LOG"
  exit 1
fi

fail=0

GET_RESP="$(curl -s 'http://localhost:3111/hello?name=jane')"
echo "GET: $GET_RESP"
echo "$GET_RESP" | grep -q '"Hello, jane!"' || fail=1
echo "$GET_RESP" | grep -q '"via":"query"' || fail=1

POST_RESP="$(curl -s -X POST http://localhost:3111/hello \
  -H "Content-Type: application/json" \
  -d '{"name":"alex"}')"
echo "POST: $POST_RESP"
echo "$POST_RESP" | grep -q '"Hello, alex!"' || fail=1
echo "$POST_RESP" | grep -q '"via":"body"' || fail=1

if [[ $fail -eq 0 ]]; then
  echo "PASS"
  exit 0
fi

echo "FAIL"
echo "--- engine log ---"
tail -20 "$ENGINE_LOG"
echo "--- worker log ---"
cat "$WORKER_LOG"
exit 1
