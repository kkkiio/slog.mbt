# slog

`KKKIIO/slog` is a structured logging library for MoonBit: leveled, category-filtered JSON or text logs that run on every backend — native, wasm, wasm-gc, and js.

## Quick Start

```mbt check
///|
test {
  @slog.info("server started", category="app", attrs=({ "port": 8080 } : Json))
}
```

By default entries go to stderr as JSON lines, with `attrs` object entries hoisted to the top level:

```json
{"timestamp":"2026-12-07T10:00:00Z","level":"INFO","message":"server started","category":"app","port":8080}
```

## Levels and categories

Levels, from most severe to most verbose: `Error Warn Info Debug Trace`. An entry is emitted when its level is at or above the effective level.

`category` is a dotted tag attached to each callsite. Overrides fall back hierarchically — `app.db.query` falls back to `app.db`, then `app`, then the root level — so you can quiet a noisy subsystem or light up a single one without touching code:

```sh
MOON_SLOG=debug
MOON_SLOG='warn,app.db=debug,app.db.query=trace'
```

The `global()` root logger reads `MOON_SLOG` at startup and falls back to `Info` on invalid input.

## Loggers and handlers

Top-level functions (`@slog.info(...)` etc.) write through `global()`. Construct your own instance when you need a separate destination or test isolation:

```mbt check
///|
test {
  let logger = @slog.Logger(@slog.Stdout())
  logger.warn("degraded", category="app.db")
}
```

Built-in handlers: `Stderr` (the default), `Stdout`, and `Multi` for fan-out — each with `format~` set to `Jsonl` or `Text`. Implement the `@slog.Handler` trait for custom sinks; logging calls are best-effort and never raise into your application code.

## Guarding hot paths

`attrs` is evaluated eagerly. Guard expensive attribute construction at high-frequency callsites with `is_level_enabled`:

```mbt check
///|
fn expensive_attrs() -> Json {
  ({ "plan": "nested loop" } : Json)
}

///|
test {
  if @slog.is_level_enabled(@slog.Debug, category="app.db") {
    @slog.debug("query plan", category="app.db", attrs=expensive_attrs())
  }
}
```

## Supported targets

All MoonBit backends: **native, wasm, wasm-gc, and js**. Two environment caveats:

- On wasm-gc, stderr output falls back to stdout (a toolchain limitation).
- On wasm/wasm-gc, reading `MOON_SLOG` requires a host that implements the standard MoonBit FFI imports (provided by `moonrun` and Node.js glue). In browser hosts, build `Config` programmatically instead of using `Config::from_env`.
