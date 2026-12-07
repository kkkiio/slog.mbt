///|
/// A structured log record passed to handlers.
pub struct Entry {
  /// The severity of the record.
  level : Level
  /// The optional category tag carried by the logging callsite.
  category : String?
  /// The human-oriented message.
  message : String
  /// The timestamp captured when the record was created.
  timestamp : @time.ZonedDateTime
  /// The source location captured from the logging callsite, if available.
  source : SourceLoc?
  /// Structured attributes attached to the record.
  attrs : Map[String, Json]
}

///|
fn Entry::Entry(
  level~ : Level,
  message~ : String,
  category? : String,
  source? : SourceLoc,
  attrs~ : Map[String, Json],
  timestamp~ : Int64 = @env.now().reinterpret_as_int64(),
) -> Entry {
  let timestamp = try! @time.unix(
    timestamp / 1_000,
    nanosecond=(timestamp % 1_000).to_int() * 1_000_000,
  )
  Entry::{ level, category, message, timestamp, source, attrs, }
}

///|
pub impl ToJson for Entry with fn to_json(self : Entry) -> Json {
  let object : Map[String, Json] = {
    "timestamp": self.timestamp.to_string(),
    "level": self.level.to_string(),
    "message": self.message,
  }
  if self.category is Some(category) {
    object["category"] = Json::string(category)
  }
  if self.source is Some(source) {
    object["source"] = Json::string(source.to_string())
  }
  // Hoist structured attributes to the top level; on a name clash the
  // attribute wins.
  for key, value in self.attrs {
    object[key] = value
  }
  Json::object(object)
}

///|
pub impl Show for Entry with fn output(self, logger) -> Unit {
  logger.write_string("timestamp=\{self.timestamp} level=\{self.level}")
  if self.category is Some(category) {
    logger.write_string(" category=\{category}")
  }
  if self.source is Some(source) {
    logger.write_string(" source=\{source}")
  }
  logger.write_string(" message=\{self.message}")
  for key, value in self.attrs {
    logger.write_string(" \{key}=\{value.stringify()}")
  }
}

///|
pub extend Entry with Show::{to_string, output}

///|
pub extend Entry with ToJson::{to_json}
