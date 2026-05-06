### two-functions-one-trigger

One HTTP trigger fires function A; A invokes function B by name through the engine.

**Why iii makes this different**
B has no trigger — it is only reachable via `iii.trigger_async({"function_id": ...})`. Functions compose through the engine bus, not through direct Python calls, so B could live in any worker, in any language.

**What you need**
- iii engine (validated against v0.11.6 — see `.engine-version`)
- Python 3.11+ with `iii-sdk` installed

**Run it**
```bash
# terminal 1
iii --use-default-config

# terminal 2
cd fundamentals/two-functions-one-trigger
pip install iii-sdk==0.11.6
python worker.py
```

**Invoke**
```bash
curl -X POST http://localhost:3111/greet \
  -H "Content-Type: application/json" \
  -d '{"name": "jane"}'
```

Expected output:
```json
{"chain": ["greet::handle", "greet::format"], "result": {"greeting": "Hello, jane!"}}
```

**What to look at**
- `worker.py:12-14` (`format_greeting`) — registered as `greet::format`, no trigger; only reachable via the bus.
- `worker.py:23-26` — `iii.trigger_async` calls B by ID; the engine routes it back to this worker (or another one with the same function).
- `worker.py:35-39` — only `greet::handle` is bound to HTTP; `greet::format` stays internal.

**Try next**
→ [function-metadata-routing](../function-metadata-routing/)
