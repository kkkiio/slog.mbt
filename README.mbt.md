# slog

`KKKIIO/slog` 是 MoonBit 的结构化日志库：级别 + 层级 category 过滤 + 可插拔 Handler，核心零 IO、全 target 可编译。

## Quick Start

```mbt check
///|
test {
  @slog.info("server started", category="app", attrs=({ "port": 8080 } : Json))
}
```

输出默认走 stderr 的 JSONL（一条一行），`attrs` 的对象条目被提升到顶层：

```json
{"timestamp":"2026-12-07T10:00:00Z","level":"INFO","message":"server started","category":"app","port":8080}
```

## Levels and categories

级别从简到繁：`Error Warn Info Debug Trace`（无 fatal——启动期配置错误应该直接崩溃，见 Go slog / Rust tracing 惯例）。`level <= effective` 才发射。

category 是调用点的点分标签，按最长前缀回落查表：`app.db.query` → `app.db` → `app` → 根级别。环境变量配置：

```sh
MOON_SLOG=debug
MOON_SLOG='warn,app.db=debug,app.db.query=trace'
```

`global()` root logger 启动时自动读 `MOON_SLOG`（解析失败回落 `Info`）。

## Loggers and handlers

顶层函数（`@slog.info(...)` 等）走 `global()`；需要独立输出目的地或测试隔离时构造实例：

```mbt check
///|
test {
  let logger = @slog.Logger(@slog.Stdout())
  logger.warn("degraded", category="app.db")
}
```

内置 handler：`Stderr`（默认）、`Stdout`、`Multi`（扇出），均可选 `format~` 为 `Jsonl` 或 `Text`。
实现 `@slog.Handler` trait 即可自定义 sink；logger 调用是 best-effort 的，handler 错误不会传播到应用代码。

## Guards for hot paths

`attrs` 是 eager 求值的。高频调用点（如每次连接借还）用 `is_level_enabled` 守卫：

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

## Targets

核心（`Entry`/`Level`/`Config`/过滤）无 IO，native / wasm / wasm-gc / js 全 target 编译。
`Stderr`/`Stdout` 基于编译器 intrinsic，全平台可用；注意 wasm-gc 上 stderr 会退化到 stdout。
wasm/wasm-gc 上 `@env` 的配置读取依赖宿主实现 `__moonbit_fs_unstable` import（moonrun/Node 胶水提供）；浏览器宿主下 `Config::from_env` 不可用，应程序化构造 `Config`。
