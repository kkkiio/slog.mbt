///|
priv struct MemoryHandler {
  entries : Array[@slog.Entry]
}

///|
impl @slog.Handler for MemoryHandler with fn handle(self, entry) {
  self.entries.push(entry)
}

///|
fn memory_logger(level~ : @slog.Level = Info) -> (@slog.Logger, MemoryHandler) {
  let handler = MemoryHandler::{ entries: [], }
  (@slog.Logger(handler, level~), handler)
}

///|
test "emits entry with message, category and hoisted attrs" {
  let (logger, handler) = memory_logger()
  logger.info(
    "user login",
    category="app.auth",
    attrs=({ "user.id": 42 } : Json),
  )
  assert_eq(handler.entries.length(), 1)
  let entry = handler.entries[0]
  assert_eq(entry.level, @slog.Info)
  assert_eq(entry.message, "user login")
  assert_eq(entry.category, Some("app.auth"))
  assert_eq(entry.attrs.get("user.id"), Some(Json::number(42)))
  let json = entry.to_json()
  guard json is Object(object) else { fail("expected object") }
  assert_true(object.contains("timestamp"))
  assert_eq(object.get("level"), Some(Json::string("INFO")))
  assert_eq(object.get("message"), Some(Json::string("user login")))
  assert_eq(object.get("category"), Some(Json::string("app.auth")))
  // attrs are hoisted to the top level
  assert_eq(object.get("user.id"), Some(Json::number(42)))
}

///|
test "entries below the effective level are dropped" {
  let (logger, handler) = memory_logger()
  logger.debug("debug detail")
  logger.trace("trace detail")
  assert_eq(handler.entries.length(), 0)
  logger.info("significant")
  logger.warn("degraded")
  logger.error("broken")
  assert_eq(handler.entries.length(), 3)
}

///|
test "is_level_enabled reflects root level" {
  let (logger, _) = memory_logger()
  assert_true(logger.is_level_enabled(@slog.Info))
  assert_true(logger.is_level_enabled(@slog.Error))
  assert_false(logger.is_level_enabled(@slog.Debug))
  assert_false(logger.is_level_enabled(@slog.Trace))
}

///|
test "set_level changes the effective level" {
  let (logger, handler) = memory_logger()
  logger.debug("dropped")
  logger.set_level(@slog.Debug)
  logger.debug("kept")
  assert_eq(handler.entries.length(), 1)
  assert_eq(handler.entries[0].message, "kept")
}

///|
test "category overrides fall back hierarchically" {
  let config = @slog.Config(level=@slog.Warn)
  try! config.set_category_level("app.db", @slog.Debug)
  let handler = MemoryHandler::{ entries: [], }
  let logger = @slog.Logger(handler, config~)
  logger.info("unrelated", category="app.http")
  logger.debug("query plan", category="app.db")
  logger.info("cache hit", category="app.db.cache")
  assert_eq(handler.entries.length(), 2)
  assert_true(logger.is_level_enabled(@slog.Debug, category="app.db.pool"))
  assert_false(logger.is_level_enabled(@slog.Trace, category="app.db.pool"))
  assert_false(logger.is_level_enabled(@slog.Info, category="app.http"))
  assert_false(logger.is_level_enabled(@slog.Info))
}

///|
test "config parses env-style directives" {
  @env.set_env_var("MOON_SLOG_TEST", "warn,app.db=debug,app.db.query=trace")
  let config = try! @slog.Config::from_env(env="MOON_SLOG_TEST")
  let handler = MemoryHandler::{ entries: [], }
  let logger = @slog.Logger(handler, config~)
  logger.info("dropped")
  logger.debug("kept", category="app.db")
  logger.trace("kept too", category="app.db.query")
  logger.trace("dropped", category="app.db.pool")
  assert_eq(handler.entries.length(), 2)
  assert_eq(handler.entries[0].message, "kept")
  assert_eq(handler.entries[1].message, "kept too")
}

///|
test "invalid env directives raise ConfigError" {
  @env.set_env_var("MOON_SLOG_BAD", "notalevel")
  let result = Ok(@slog.Config::from_env(env="MOON_SLOG_BAD")) catch {
    e => Err(e)
  }
  assert_true(result is Err(@slog.InvalidLevel(_)))
}

///|
test "invalid category raises ConfigError" {
  let config = @slog.Config()
  assert_true(has_invalid_category(config, ".app"))
  assert_true(has_invalid_category(config, "app..db"))
  assert_true(has_invalid_category(config, "app."))
  assert_false(has_invalid_category(config, "app.db"))
}

///|
fn has_invalid_category(config : @slog.Config, name : String) -> Bool {
  try {
    config.set_category_level(name, @slog.Debug)
    false
  } catch {
    @slog.InvalidCategory(_) => true
    _ => false
  }
}

///|
test "non-object attrs are stored under the attrs key" {
  let (logger, handler) = memory_logger()
  logger.info("odd", attrs=Json::number(7))
  assert_eq(handler.entries[0].attrs.get("attrs"), Some(Json::number(7)))
}

///|
test "handler errors do not reach the caller" {
  let logger = @slog.Logger(FailingHandler::{ })
  logger.info("best effort")
}

///|
priv struct FailingHandler {}

///|
impl @slog.Handler for FailingHandler with fn handle(_self, _entry) {
  fail("sink is on fire")
}

///|
test "multi fans out to all children" {
  let a = MemoryHandler::{ entries: [], }
  let b = MemoryHandler::{ entries: [], }
  let handlers : Array[&@slog.Handler] = [a, b]
  let logger = @slog.Logger(@slog.Multi(handlers))
  logger.info("broadcast")
  assert_eq(a.entries.length(), 1)
  assert_eq(b.entries.length(), 1)
}

///|
test "source location is captured" {
  let (logger, handler) = memory_logger()
  logger.info("located")
  assert_true(handler.entries[0].source is Some(_))
}

///|
test "global logger routes through the installed handler" {
  let handler = MemoryHandler::{ entries: [], }
  @slog.global().set_handler(handler)
  @slog.global().set_level(@slog.Trace)
  @slog.info("via global", category="test")
  assert_eq(handler.entries.length(), 1)
  assert_eq(handler.entries[0].message, "via global")
}

///|
test "text format contains level message and attrs" {
  let (logger, handler) = memory_logger()
  logger.warn("slow query", category="app.db", attrs=({ "ms": 900 } : Json))
  let text = handler.entries[0].to_string()
  assert_true(text.contains("level=WARN"))
  assert_true(text.contains("category=app.db"))
  assert_true(text.contains("message=slow query"))
  assert_true(text.contains("ms=900"))
}

///|
test "emitter is None when the level is disabled" {
  let (logger, _) = memory_logger()
  assert_true(logger.emitter(@slog.Debug) is None)
  assert_true(logger.emitter(@slog.Info) is Some(_))
}

///|
test "emitter emits with bound level category and attrs" {
  let (logger, handler) = memory_logger(level=Debug)
  guard logger.emitter(@slog.Debug, category="app.db") is Some(em) else {
    fail("expected emitter")
  }
  em.log("query plan", attrs=({ "ms": 3 } : Json))
  em.log("query plan again")
  assert_eq(handler.entries.length(), 2)
  let entry = handler.entries[0]
  assert_eq(entry.level, @slog.Debug)
  assert_eq(entry.category, Some("app.db"))
  assert_eq(entry.message, "query plan")
  assert_eq(entry.attrs.get("ms"), Some(Json::number(3)))
  assert_true(entry.source is Some(_))
}

///|
test "emitter respects category overrides" {
  let config = @slog.Config(level=@slog.Warn)
  try! config.set_category_level("app.db", @slog.Debug)
  let handler = MemoryHandler::{ entries: [], }
  let logger = @slog.Logger(handler, config~)
  assert_true(logger.emitter(@slog.Debug, category="app.db.pool") is Some(_))
  assert_true(logger.emitter(@slog.Info, category="app.http") is None)
}
