"""two-functions-one-trigger: HTTP fires function A, A calls B over the engine bus."""

from iii import ApiRequest, ApiResponse, InitOptions, register_worker

iii = register_worker(
    address="ws://localhost:49134",
    options=InitOptions(worker_name="two-functions-one-trigger"),
)


# B: pure logic, no HTTP trigger. Reachable only via iii.trigger_async.
async def format_greeting(data: dict) -> dict:
    name = data.get("name", "world")
    return {"greeting": f"Hello, {name}!"}


# A: HTTP-triggered. Calls B through the engine, not by direct function call.
async def handle_request(data) -> ApiResponse:
    req = ApiRequest(**data)
    body = req.body if isinstance(req.body, dict) else {}
    name = body.get("name", "world")

    result = await iii.trigger_async({
        "function_id": "greet::format",
        "payload": {"name": name},
    })

    return ApiResponse(
        status_code=200,
        body={"chain": ["greet::handle", "greet::format"], "result": result},
    )


iii.register_function("greet::format", format_greeting)
iii.register_function("greet::handle", handle_request)
iii.register_trigger({
    "type": "http",
    "function_id": "greet::handle",
    "config": {"api_path": "/greet", "http_method": "POST"},
})

print("two-functions-one-trigger ready - POST http://localhost:3111/greet", flush=True)
iii._thread.join()
