# iii-cookbook

Runnable, self-contained samples for the [iii engine](https://iii.dev/docs).

## Prerequisites

```bash
curl -fsSL https://install.iii.dev/iii/main/install.sh | sh
python3 -m venv .venv && source .venv/bin/activate
pip install iii-sdk==0.11.6
```

## Samples

| Domain        | Basic                                                                                              | Intermediate                                                                                       | Advanced |
|---------------|----------------------------------------------------------------------------------------------------|----------------------------------------------------------------------------------------------------|----------|
| Fundamentals  | [hello-function](fundamentals/hello-function/), [hello-input](fundamentals/hello-input/)           | [two-functions-one-trigger](fundamentals/two-functions-one-trigger/), [function-metadata-routing](fundamentals/function-metadata-routing/) | —        |
| Agents        | —                                                                      | —                                                                                                  | —        |
| IoT           | —                                                                      | —                                                                                                  | —        |
| Edge          | —                                                                      | —                                                                                                  | —        |
| Backend APIs  | —                                                                      | —                                                                                                  | —        |
| Data          | —                                                                      | —                                                                                                  | —        |

## How to run any sample

```bash
iii --use-default-config              # terminal 1: start the engine
cd <sample-dir> && ./run.sh           # terminal 2: starts worker, invokes, asserts, exits
```

## Dependencies

| Sample                       | Beyond `iii-sdk` |
|------------------------------|------------------|
| hello-function               | —                |
| hello-input                  | —                |
| two-functions-one-trigger    | —                |
| function-metadata-routing    | —                |

Engine version pinned in [`.engine-version`](.engine-version). See [iii.dev/docs](https://iii.dev/docs) for concepts.
