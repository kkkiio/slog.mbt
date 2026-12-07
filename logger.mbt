///|
/// A structured logger that emits entries through a `Handler`.
///
/// Logger calls are best-effort: errors raised by the handler are ignored.
struct Logger {
  mut handler : &Handler
  mut level : Level
  mut config : Config?
}

///|
/// Create a logger that writes to `handler`.
///
/// The default level is `Info`. When `config` is provided, its root level is
/// used as the logger level and category-specific overrides are consulted for
/// each entry.
pub fn[H : Handler] Logger::Logger(
  handler : H,
  level~ : Level = Info,
  config? : Config,
) -> Logger {
  let level = if config is Some(config) { config.level } else { level }
  Logger::{ handler, level, config, }
}

///|
/// Check whether an entry at `level` with `category` would be emitted.
///
/// Use it to guard expensive attribute construction at high-frequency
/// callsites.
pub fn Logger::is_level_enabled(
  self : Logger,
  level : Level,
  category? : String,
) -> Bool {
  let effective = if self.config is Some(config) &&
    category is Some(category) &&
    config.get_category_level(category) is Some(level) {
    level
  } else {
    self.level
  }
  level <= effective
}

///|
/// Replace the handler used by this logger.
pub fn[H : Handler] Logger::set_handler(self : Logger, handler : H) -> Unit {
  self.handler = handler
}

///|
/// Install a configuration object and reset the logger's root level from it.
pub fn Logger::set_config(self : Logger, config : Config) -> Unit {
  self.config = Some(config)
  self.level = config.level
}

///|
/// Set the logger's root level.
///
/// Category-specific overrides from an installed `Config` still take
/// precedence for matching categories.
pub fn Logger::set_level(self : Logger, level : Level) -> Unit {
  self.level = level
}

///|
fn attrs_of(attrs : Json?) -> Map[String, Json] {
  let map = Map([])
  guard attrs is Some(attrs) else { return map }
  if attrs is Object(object) {
    for key, value in object {
      map[key] = value
    }
  } else {
    map["attrs"] = attrs
  }
  map
}

///|
fn Logger::emit(
  self : Logger,
  level : Level,
  message : String,
  category? : String,
  attrs? : Json,
  source? : SourceLoc,
) -> Unit {
  if self.is_level_enabled(level, category?) {
    let entry = Entry::Entry(
      level~,
      message~,
      category?,
      source?,
      attrs=attrs_of(attrs),
    )
    self.handler.handle(entry) catch {
      _ => ()
    }
  }
}

///|
/// Emit an entry at `level` if it is enabled.
///
/// `attrs` should be a JSON object (`({ "k": v } : Json)`); its entries are
/// hoisted to the top level of the output. A non-object value is stored under
/// the `"attrs"` key.
#callsite(autofill(loc))
pub fn Logger::log(
  self : Logger,
  level : Level,
  message : String,
  category? : String,
  attrs? : Json,
  loc~ : SourceLoc,
) -> Unit {
  self.emit(level, message, category?, attrs?, source=loc)
}

///|
/// Emit an `Error` entry if it is enabled.
#callsite(autofill(loc))
pub fn Logger::error(
  self : Logger,
  message : String,
  category? : String,
  attrs? : Json,
  loc~ : SourceLoc,
) -> Unit {
  self.emit(Error, message, category?, attrs?, source=loc)
}

///|
/// Emit a `Warn` entry if it is enabled.
#callsite(autofill(loc))
pub fn Logger::warn(
  self : Logger,
  message : String,
  category? : String,
  attrs? : Json,
  loc~ : SourceLoc,
) -> Unit {
  self.emit(Warn, message, category?, attrs?, source=loc)
}

///|
/// Emit an `Info` entry if it is enabled.
#callsite(autofill(loc))
pub fn Logger::info(
  self : Logger,
  message : String,
  category? : String,
  attrs? : Json,
  loc~ : SourceLoc,
) -> Unit {
  self.emit(Info, message, category?, attrs?, source=loc)
}

///|
/// Emit a `Debug` entry if it is enabled.
#callsite(autofill(loc))
pub fn Logger::debug(
  self : Logger,
  message : String,
  category? : String,
  attrs? : Json,
  loc~ : SourceLoc,
) -> Unit {
  self.emit(Debug, message, category?, attrs?, source=loc)
}

///|
/// Emit a `Trace` entry if it is enabled.
#callsite(autofill(loc))
pub fn Logger::trace(
  self : Logger,
  message : String,
  category? : String,
  attrs? : Json,
  loc~ : SourceLoc,
) -> Unit {
  self.emit(Trace, message, category?, attrs?, source=loc)
}

///|
fn default_config() -> Config {
  Config::from_env(env="MOON_SLOG") catch {
    _ => Config()
  }
}

///|
let global_logger : Logger = Logger(Stderr(), config=default_config())

///|
/// Return the process-wide root logger used by top-level logging helpers.
///
/// The returned logger can be configured with `set_handler`, `set_config`,
/// and `set_level`.
pub fn global() -> Logger {
  global_logger
}

///|
/// Check whether an entry at `level` with `category` would be emitted by the
/// global logger.
pub fn is_level_enabled(level : Level, category? : String) -> Bool {
  global_logger.is_level_enabled(level, category?)
}

///|
/// Emit an entry at `level` with the global logger if it is enabled.
#callsite(autofill(loc))
pub fn log(
  level : Level,
  message : String,
  category? : String,
  attrs? : Json,
  loc~ : SourceLoc,
) -> Unit {
  global_logger.emit(level, message, category?, attrs?, source=loc)
}

///|
/// Emit an `Error` entry with the global logger if it is enabled.
#callsite(autofill(loc))
pub fn error(
  message : String,
  category? : String,
  attrs? : Json,
  loc~ : SourceLoc,
) -> Unit {
  global_logger.emit(Error, message, category?, attrs?, source=loc)
}

///|
/// Emit a `Warn` entry with the global logger if it is enabled.
#callsite(autofill(loc))
pub fn warn(
  message : String,
  category? : String,
  attrs? : Json,
  loc~ : SourceLoc,
) -> Unit {
  global_logger.emit(Warn, message, category?, attrs?, source=loc)
}

///|
/// Emit an `Info` entry with the global logger if it is enabled.
#callsite(autofill(loc))
pub fn info(
  message : String,
  category? : String,
  attrs? : Json,
  loc~ : SourceLoc,
) -> Unit {
  global_logger.emit(Info, message, category?, attrs?, source=loc)
}

///|
/// Emit a `Debug` entry with the global logger if it is enabled.
#callsite(autofill(loc))
pub fn debug(
  message : String,
  category? : String,
  attrs? : Json,
  loc~ : SourceLoc,
) -> Unit {
  global_logger.emit(Debug, message, category?, attrs?, source=loc)
}

///|
/// Emit a `Trace` entry with the global logger if it is enabled.
#callsite(autofill(loc))
pub fn trace(
  message : String,
  category? : String,
  attrs? : Json,
  loc~ : SourceLoc,
) -> Unit {
  global_logger.emit(Trace, message, category?, attrs?, source=loc)
}

///|
/// A level-and-category-bound emitter returned by `Logger::emitter` when the
/// log site is enabled.
///
/// The captured source location is where `emitter` was called, so emitters
/// are meant to be used near their creation site rather than stored or
/// passed across functions.
pub struct Emitter {
  logger : Logger
  level : Level
  category : String?
  source : SourceLoc?
}

///|
/// Emit the entry without re-checking the level: the enabled check already
/// happened when the emitter was created.
pub fn Emitter::log(self : Emitter, message : String, attrs? : Json) -> Unit {
  self.logger.emit(
    self.level,
    message,
    category?=self.category,
    attrs?,
    source?=self.source,
  )
}

///|
/// Return an emitter for `level` and `category` if the log site is enabled,
/// or `None` when it is disabled.
///
/// Use it to guard expensive attribute construction at high-frequency
/// callsites without repeating the level and category at the emit call:
///
/// ```mbt check
/// test {
///   if @slog.emitter(@slog.Debug, category="app.db") is Some(em) {
///     em.log("query plan", attrs=({ "plan": "nested loop" } : Json))
///   }
/// }
/// ```
#callsite(autofill(loc))
pub fn Logger::emitter(
  self : Logger,
  level : Level,
  category? : String,
  loc~ : SourceLoc,
) -> Emitter? {
  if self.is_level_enabled(level, category?) {
    Some(Emitter::{ logger: self, level, category, source: Some(loc), })
  } else {
    None
  }
}

///|
/// Return an emitter for `level` and `category` with the global logger if
/// the log site is enabled.
#callsite(autofill(loc))
pub fn emitter(level : Level, category? : String, loc~ : SourceLoc) -> Emitter? {
  global_logger.emitter(level, category?, loc~)
}
