# slog

[![Coverage Status](https://coveralls.io/repos/github/kkkiio/slog.mbt/badge.svg?branch=main)](https://coveralls.io/github/kkkiio/slog.mbt?branch=main)

`KKKIIO/slog` is a structured logging library for MoonBit: leveled, category-filtered JSON or text logs that run on every backend — native, wasm, wasm-gc, and js.

## Quick Start

```mbt check
///|
test {
  @slog.info("server started", category="app", attrs=({ "port": 8080 } : Json))
}
```

```json
{"timestamp":"2026-12-07T10:00:00Z","level":"INFO","message":"server started","category":"app","port":8080}
```

Entries go to stderr as JSON lines by default. 

## Configuration

Category overrides fall back hierarchically (`app.db.query` -> `app.db` -> `app` -> root) and are configured without touching code:

```sh
MOON_SLOG='warn,app.db=debug,app.db.query=trace'
```

## Loggers and handlers

Top-level functions write through `global()`; construct instances for separate destinations or test isolation:

```mbt check
///|
test {
  let logger = @slog.Logger(@slog.Stdout())
  logger.warn("degraded", category="app.db")
}
```

Implement the `@slog.Handler` trait for custom sinks. Logging calls are best-effort and never raise into application code.

Guard expensive attribute construction at hot callsites:

```mbt check
///|
fn expensive_attrs() -> Json {
  ({ "plan": "nested loop" } : Json)
}

///|
test {
  if @slog.emitter(@slog.Debug, category="app.db") is Some(em) {
    em.log("query plan", attrs=expensive_attrs())
  }
}
```

## Features

- [x] Levels `Error Warn Info Debug Trace` with hierarchical category filtering
- [x] `MOON_SLOG` environment configuration
- [x] stderr / stdout handlers, JSONL and text formats
- [x] `Multi` fan-out handler
- [x] `Logger` instances + global root logger
- [x] Zero-cost disabled log sites via `Emitter`
- [x] Source location capture
- [x] All backends: native, wasm, wasm-gc, js
- [ ] File output handler
- [ ] File rotation
- [ ] Child loggers with pre-bound attributes (`logger.with_attrs(...)`)

## Caveats

- On wasm-gc, stderr output falls back to stdout (toolchain limitation).
- On wasm/wasm-gc, reading `MOON_SLOG` requires a host implementing the standard MoonBit FFI imports (`moonrun`, Node.js glue). In browser hosts, build `Config` programmatically instead of `Config::from_env`.
