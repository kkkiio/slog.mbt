///|
/// A sink that receives structured log entries.
///
/// Direct handler calls may raise errors. Logger methods catch and ignore
/// those errors so logging failures do not interrupt application code.
pub(open) trait Handler {
  /// Write or otherwise process one log entry.
  fn handle(Self, Entry) -> Unit raise
}

///|
/// Output format used by built-in handlers.
pub(all) enum Format {
  /// Human-readable key-value text.
  Text
  /// One JSON object per line.
  Jsonl
}

///|
/// A handler that writes log entries to standard output.
struct Stdout {
  format : Format
}

///|
/// Create a standard-output handler.
///
/// The default format is `Jsonl`.
pub fn Stdout::Stdout(format~ : Format = Jsonl) -> Stdout {
  Stdout::{ format, }
}

///|
pub impl Handler for Stdout with fn handle(self : Stdout, entry : Entry) -> Unit {
  match self.format {
    Text => println(entry.to_string())
    Jsonl => println(entry.to_json().stringify())
  }
}

///|
/// A handler that writes log entries to standard error.
///
/// On the wasm-gc backend stderr falls back to stdout.
struct Stderr {
  format : Format
}

///|
/// Create a standard-error handler.
///
/// The default format is `Jsonl`.
pub fn Stderr::Stderr(format~ : Format = Jsonl) -> Stderr {
  Stderr::{ format, }
}

///|
pub impl Handler for Stderr with fn handle(self : Stderr, entry : Entry) -> Unit {
  match self.format {
    Text => eprintln(entry.to_string())
    Jsonl => eprintln(entry.to_json().stringify())
  }
}

///|
/// Error raised by `Multi` when one or more child handlers fail.
pub(all) suberror MultiError {
  /// The errors collected from failing child handlers.
  MultiError(Array[Error])
}

///|
/// A handler that fans out each entry to multiple child handlers.
///
/// Every child handler is attempted. If any fail, `MultiError` is raised
/// after all handlers have been called.
pub(all) struct Multi(Array[&Handler])

///|
pub impl Handler for Multi with fn handle(self : Multi, entry : Entry) -> Unit {
  let errors = []
  for handler in self.0 {
    handler.handle(entry) catch {
      error => errors.push(error)
    }
  }
  if !errors.is_empty() {
    raise MultiError(errors)
  }
}

///|
pub extend Stdout with Handler::{handle}

///|
pub extend Stderr with Handler::{handle}

///|
pub extend Multi with Handler::{handle}
