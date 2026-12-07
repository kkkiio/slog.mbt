///|
/// Severity ordered from most severe to most verbose.
///
/// An entry is emitted when its level is less than or equal to the effective
/// logger level, so `Error` sorts before `Trace`.
#derive(Eq, Compare, @debug.Debug)
pub(all) enum Level {
  /// A failure that needs human intervention.
  Error
  /// A degraded or unexpected condition that can heal itself.
  Warn
  /// General operational information.
  Info
  /// Detailed diagnostic information.
  Debug
  /// Very verbose diagnostic information.
  Trace
}

///|
pub impl Show for Level with fn to_string(self) -> String {
  match self {
    Error => "ERROR"
    Warn => "WARN"
    Info => "INFO"
    Debug => "DEBUG"
    Trace => "TRACE"
  }
}

///|
pub impl Show for Level with fn output(self, logger) -> Unit {
  logger.write_string(self.to_string())
}

///|
fn Level::from_string(s : StringView) -> Level? {
  match s.to_lower() {
    "error" => Some(Error)
    "warn" => Some(Warn)
    "info" => Some(Info)
    "debug" => Some(Debug)
    "trace" => Some(Trace)
    _ => None
  }
}

///|
pub extend Level with Show::{to_string, output}
