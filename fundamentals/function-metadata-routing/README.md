### function-metadata-routing

A router picks one of three tier handlers by reading function metadata from the engine at runtime — not from a hard-coded map.

**Why iii makes this different**
Each handler ships its `metadata={"tier": ...}` at registration, and the engine's built-in `engine::functions::list` returns that metadata to anyone who asks. Adding a new tier means registering a new function — the router sees it on the next request.

**What you need**
- iii engine (validated against the version in [`../../.engine-version`](../../.engine-version))
- Python 3.11+ with `iii-sdk` installed

**Run it**
```bash
# terminal 1
iii --use-default-config

# terminal 2
cd fundamentals/function-metadata-routing
python worker.py
```

**Invoke**

Fast tier:
```bash
curl -X POST http://localhost:3111/dispatch \
  -H "Content-Type: application/json" \
  -d '{"tier": "fast", "payload": {"job": 1}}'
```
```json
{"status_code": 200, "body": {"routed_to": "process::fast", "result": {"tier": "fast", "received": {"job": 1}}}, "headers": {}}
```

Batch tier:
```bash
curl -X POST http://localhost:3111/dispatch \
  -H "Content-Type: application/json" \
  -d '{"tier": "batch", "payload": {"job": 2}}'
```
```json
{"status_code": 200, "body": {"routed_to": "process::batch", "result": {"tier": "batch", "received": {"job": 2}}}, "headers": {}}
```

Unknown tier (HTTP 400):
```bash
curl -i -X POST http://localhost:3111/dispatch \
  -H "Content-Type: application/json" \
  -d '{"tier": "ninja", "payload": {}}'
```
```
HTTP/1.1 400 Bad Request
{"error": "unknown tier: ninja"}
```

**What to look at**
- `worker.py:60-72` — three handlers registered with `metadata={"tier": ...}`; the metadata is what makes them discoverable.
- `worker.py:36-46` (`dispatch`) — calls `engine::functions::list`, filters on `metadata.tier`, forwards by `function_id`.
- `worker.py:74-78` — only `router::dispatch` has an HTTP trigger; the tier handlers stay internal.

**Try next**
End of the fundamentals chain — see [iii.dev/docs](https://iii.dev/docs) for the next layer (state, queues, streams).
