### hello-input

Same `/hello` route, two methods: GET reads a query param, POST reads a JSON body.

**Why iii makes this different**
The engine routes by `(method, path)`, so two functions can share `/hello` without conflicting. Each handler receives a parsed `ApiRequest` — no manual HTTP parsing.

**What you need**
- iii engine (validated against v0.11.6 — see `.engine-version`)
- Python 3.11+ with `iii-sdk` installed

**Run it**
```bash
# terminal 1
iii --use-default-config

# terminal 2
cd fundamentals/hello-input
pip install iii-sdk==0.11.6
python worker.py
```

**Invoke**
```bash
curl 'http://localhost:3111/hello?name=jane'

curl -X POST http://localhost:3111/hello \
  -H "Content-Type: application/json" \
  -d '{"name": "jane"}'
```

Expected output:
```json
{"message": "Hello, jane!", "via": "query"}
{"message": "Hello, jane!", "via": "body"}
```

**What to look at**
- `worker.py:13-19` (`hello_get`) — reads `req.query_params["name"]`; same path, GET method.
- `worker.py:22-29` (`hello_post`) — reads `req.body["name"]`; same path, POST method.
- `worker.py:32-44` — two `register_trigger` calls share `/hello`; the engine routes by method.

**Try next**
→ [two-functions-one-trigger](../two-functions-one-trigger/)
