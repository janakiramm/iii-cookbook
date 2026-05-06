"""hello-input: read query params from GET and JSON body from POST."""

import threading

from iii import ApiRequest, ApiResponse, InitOptions, register_worker

iii = register_worker(
    address="ws://localhost:49134",
    options=InitOptions(worker_name="hello-input"),
)


def hello_get(data) -> ApiResponse:
    req = ApiRequest(**data)
    name = req.query_params.get("name", "world")
    return ApiResponse(
        status_code=200,
        body={"message": f"Hello, {name}!", "via": "query"},
    )


def hello_post(data) -> ApiResponse:
    req = ApiRequest(**data)
    body = req.body if isinstance(req.body, dict) else {}
    name = body.get("name", "world")
    return ApiResponse(
        status_code=200,
        body={"message": f"Hello, {name}!", "via": "body"},
    )


iii.register_function("hello::get", hello_get)
iii.register_trigger({
    "type": "http",
    "function_id": "hello::get",
    "config": {"api_path": "/hello", "http_method": "GET"},
})

iii.register_function("hello::post", hello_post)
iii.register_trigger({
    "type": "http",
    "function_id": "hello::post",
    "config": {"api_path": "/hello", "http_method": "POST"},
})

print("hello-input ready", flush=True)
print("  GET  http://localhost:3111/hello?name=jane", flush=True)
print('  POST http://localhost:3111/hello  {"name":"jane"}', flush=True)
try:
    threading.Event().wait()
except KeyboardInterrupt:
    iii.shutdown()
