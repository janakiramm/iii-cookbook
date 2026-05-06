"""function-metadata-routing: router picks a tier handler by reading function metadata."""

from iii import ApiRequest, ApiResponse, InitOptions, register_worker

iii = register_worker(
    address="ws://localhost:49134",
    options=InitOptions(worker_name="metadata-routing-worker"),
)


# Three tier handlers. Each carries metadata declaring the tier it serves.
# None of them has an HTTP trigger — they are reachable only via the bus.
async def process_fast(data: dict) -> dict:
    return {"tier": "fast", "received": data}


async def process_standard(data: dict) -> dict:
    return {"tier": "standard", "received": data}


async def process_batch(data: dict) -> dict:
    return {"tier": "batch", "received": data}


# Router: introspect the engine's function registry, find a function whose
# metadata.tier matches the requested tier, forward the payload by ID.
# No static routing table — adding a new tier means registering a new function.
async def dispatch(data) -> dict:
    req = ApiRequest(**data)
    body = req.body if isinstance(req.body, dict) else {}
    tier = body.get("tier")
    payload = body.get("payload", {})

    if not tier:
        return ApiResponse(statusCode=400, body={"error": "missing 'tier'"}).model_dump()

    catalog = await iii.trigger_async({
        "function_id": "engine::functions::list",
        "payload": {},
    })
    match = next(
        (f for f in catalog["functions"]
         if (f.get("metadata") or {}).get("tier") == tier),
        None,
    )
    if match is None:
        return ApiResponse(
            statusCode=400, body={"error": f"unknown tier: {tier}"}
        ).model_dump()

    result = await iii.trigger_async({
        "function_id": match["function_id"],
        "payload": payload,
    })
    return ApiResponse(
        statusCode=200,
        body={"routed_to": match["function_id"], "result": result},
    ).model_dump()


iii.register_function(
    "process::fast", process_fast,
    description="Fast tier processor",
    metadata={"tier": "fast"},
)
iii.register_function(
    "process::standard", process_standard,
    description="Standard tier processor",
    metadata={"tier": "standard"},
)
iii.register_function(
    "process::batch", process_batch,
    description="Batch tier processor",
    metadata={"tier": "batch"},
)
iii.register_function("router::dispatch", dispatch)

iii.register_trigger({
    "type": "http",
    "function_id": "router::dispatch",
    "config": {"api_path": "dispatch", "http_method": "POST"},
})

print("metadata-routing-worker ready - POST http://localhost:3111/dispatch", flush=True)
iii._thread.join()
