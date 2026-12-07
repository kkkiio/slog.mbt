# slog AGENTS.md

`KKKIIO/slog` — MoonBit 结构化日志库（KKKIIO/moondark 的日志后端，可独立使用）。

## Structure

单包模块：根包 `KKKIIO/slog`，所有实现 `.mbt` 在仓库根目录。

- `level.mbt` — `Level`：`Error Warn Info Debug Trace`（无 fatal，启动错误应直接崩溃）
- `entry.mbt` — `Entry`：level/category/message/timestamp/source/attrs；JSON 输出时 attrs 提升到顶层
- `config.mbt` — `Config`：根 level + category 点分前缀回落；`MOON_SLOG` env 解析
- `logger.mbt` — `Logger` 实例 + `global()` root logger + 顶层 emit 函数；`is_level_enabled` 守卫谓词
- `handler.mbt` — `Handler` trait、`Stderr`（默认）/`Stdout`/`Multi`、Text/Jsonl 格式

## Conventions

- emit API 是 **eager** 的：`@slog.info("msg", category~, attrs=({ ... } : Json))`；高频调用点用 `is_level_enabled` 守卫
- 核心零 IO，全 target 编译（native/wasm/wasm-gc/js）；IO 只存在于 Handler 实现
- `README.mbt.md` 是可执行文档，`README.md` 是指向它的符号链接，只编辑前者

## Verify

```bash
moon check --target all --deny-warn
moon test --target native
moon fmt
```
