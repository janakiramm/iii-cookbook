"""hello-function: one worker, one function, one HTTP trigger."""

from iii import ApiRequest, ApiResponse, InitOptions, register_worker

iii = register_worker(
    address="ws://localhost:49134",
    options=InitOptions(worker_name="hello-function"),
)


async def handler(data) -> ApiResponse:
    req = ApiRequest(**data)
    body = req.body if isinstance(req.body, dict) else {}
    name = body.get("name", "world")
    return ApiResponse(status_code=200, body={"message": f"Hello, {name}!"})


iii.register_function("hello::greet", handler)
iii.register_trigger({
    "type": "http",
    "function_id": "hello::greet",
    "config": {"api_path": "/hello", "http_method": "POST"},
})

print("hello-function ready - POST http://localhost:3111/hello", flush=True)
iii._thread.join()
