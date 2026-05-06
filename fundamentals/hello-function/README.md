### hello-function

The smallest iii app: one worker, one function, one HTTP trigger.

**Why iii makes this different**
The function has no HTTP server, no router, no framework. The engine routes the request to the worker over a WebSocket because of one `register_trigger` call.

**What you need**
- iii engine (validated against v0.11.6 — see `.engine-version`)
- Python 3.11+ with `iii-sdk` installed

**Run it**
```bash
# terminal 1
iii --use-default-config

# terminal 2
cd fundamentals/hello-function
pip install iii-sdk==0.11.6
python worker.py
```

**Invoke**
```bash
curl -X POST http://localhost:3111/hello \
  -H "Content-Type: application/json" \
  -d '{"name": "world"}'
```

Expected output:
```json
{"message": "Hello, world!"}
```

**What to look at**
- `worker.py:6-9` — `register_worker` opens the WebSocket and blocks until the engine confirms registration.
- `worker.py:18-22` — `register_trigger` binds POST `/hello` to `hello::greet`; the path lives only as long as this worker.
- `worker.py:25` — `iii._thread.join()` parks main on the SDK's background event-loop thread so Ctrl-C reaches the user.

**Try next**
→ [hello-input](../hello-input/)
