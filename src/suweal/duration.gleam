import gleam/dynamic/decode
import gleam/int
import gleam/json
import gleam/pair
import gleam/result
import gleam/string
import gleam/time/duration

pub type Duration {
  Duration(
    nanoseconds: Int,
    microseconds: Int,
    milliseconds: Int,
    seconds: Int,
    minutes: Int,
    hours: Int,
    days: Int,
    weeks: Int,
    years: Int,
  )
}

pub fn zero() -> Duration {
  Duration(
    nanoseconds: 0,
    microseconds: 0,
    milliseconds: 0,
    seconds: 0,
    minutes: 0,
    hours: 0,
    days: 0,
    weeks: 0,
    years: 0,
  )
}

pub fn nanoseconds(n: Int) -> Duration {
  Duration(
    nanoseconds: n,
    microseconds: 0,
    milliseconds: 0,
    seconds: 0,
    minutes: 0,
    hours: 0,
    days: 0,
    weeks: 0,
    years: 0,
  )
}

pub fn microseconds(n: Int) -> Duration {
  Duration(
    nanoseconds: 0,
    microseconds: n,
    milliseconds: 0,
    seconds: 0,
    minutes: 0,
    hours: 0,
    days: 0,
    weeks: 0,
    years: 0,
  )
}

pub fn milliseconds(n: Int) -> Duration {
  Duration(
    nanoseconds: 0,
    microseconds: 0,
    milliseconds: n,
    seconds: 0,
    minutes: 0,
    hours: 0,
    days: 0,
    weeks: 0,
    years: 0,
  )
}

pub fn seconds(n: Int) -> Duration {
  Duration(
    nanoseconds: 0,
    microseconds: 0,
    milliseconds: 0,
    seconds: n,
    minutes: 0,
    hours: 0,
    days: 0,
    weeks: 0,
    years: 0,
  )
}

pub fn minutes(n: Int) -> Duration {
  Duration(
    nanoseconds: 0,
    microseconds: 0,
    milliseconds: 0,
    seconds: 0,
    minutes: n,
    hours: 0,
    days: 0,
    weeks: 0,
    years: 0,
  )
}

pub fn hours(n: Int) -> Duration {
  Duration(
    nanoseconds: 0,
    microseconds: 0,
    milliseconds: 0,
    seconds: 0,
    minutes: 0,
    hours: n,
    days: 0,
    weeks: 0,
    years: 0,
  )
}

pub fn days(n: Int) -> Duration {
  Duration(
    nanoseconds: 0,
    microseconds: 0,
    milliseconds: 0,
    seconds: 0,
    minutes: 0,
    hours: 0,
    days: n,
    weeks: 0,
    years: 0,
  )
}

pub fn weeks(n: Int) -> Duration {
  Duration(
    nanoseconds: 0,
    microseconds: 0,
    milliseconds: 0,
    seconds: 0,
    minutes: 0,
    hours: 0,
    days: 0,
    weeks: n,
    years: 0,
  )
}

pub fn years(n: Int) -> Duration {
  Duration(
    nanoseconds: 0,
    microseconds: 0,
    milliseconds: 0,
    seconds: 0,
    minutes: 0,
    hours: 0,
    days: 0,
    weeks: 0,
    years: n,
  )
}

pub fn add(a: Duration, b: Duration) -> Duration {
  Duration(
    nanoseconds: a.nanoseconds + b.nanoseconds,
    microseconds: a.microseconds + b.microseconds,
    milliseconds: a.milliseconds + b.milliseconds,
    seconds: a.seconds + b.seconds,
    minutes: a.minutes + b.minutes,
    hours: a.hours + b.hours,
    days: a.days + b.days,
    weeks: a.weeks + b.weeks,
    years: a.years + b.years,
  )
}

fn split_to_unit_loop(
  str: String,
  buffer: String,
) -> Result(#(Int, String), String) {
  let try_parse = fn(buffer: String, unit: String, rest: String) {
    int.parse(buffer)
    |> result.replace_error("Failed to parse number")
    |> result.map(pair.new(_, unit <> rest))
  }

  case str {
    "0" <> rest -> split_to_unit_loop(rest, "0" <> buffer)
    "1" <> rest -> split_to_unit_loop(rest, "1" <> buffer)
    "2" <> rest -> split_to_unit_loop(rest, "2" <> buffer)
    "3" <> rest -> split_to_unit_loop(rest, "3" <> buffer)
    "4" <> rest -> split_to_unit_loop(rest, "4" <> buffer)
    "5" <> rest -> split_to_unit_loop(rest, "5" <> buffer)
    "6" <> rest -> split_to_unit_loop(rest, "6" <> buffer)
    "7" <> rest -> split_to_unit_loop(rest, "7" <> buffer)
    "8" <> rest -> split_to_unit_loop(rest, "8" <> buffer)
    "9" <> rest -> split_to_unit_loop(rest, "9" <> buffer)
    "sn" <> rest -> try_parse(buffer, "sn", rest)
    "sµ" <> rest | "su" <> rest -> try_parse(buffer, "su", rest)
    "sm" <> rest -> try_parse(buffer, "sm", rest)
    "s" <> rest -> try_parse(buffer, "s", rest)
    "m" <> rest -> try_parse(buffer, "m", rest)
    "h" <> rest -> try_parse(buffer, "h", rest)
    "d" <> rest -> try_parse(buffer, "d", rest)
    "w" <> rest -> try_parse(buffer, "w", rest)
    "y" <> rest -> try_parse(buffer, "y", rest)
    "" -> try_parse(buffer, "", "")
    _ -> Error("Unknown duration unit '" <> str <> "'")
  }
}

/// The input should be a (partial) reversed duration (e.g. 42d2)
fn split_to_unit(str: String) -> Result(#(Int, String), String) {
  split_to_unit_loop(str, "")
}

fn parse_duration_string_loop(
  reversed: String,
  duration: Duration,
) -> Result(Duration, String) {
  case reversed {
    "sn" <> rest -> {
      use #(number, rest) <- result.try(split_to_unit(rest))
      parse_duration_string_loop(rest, add(duration, nanoseconds(number)))
    }
    "su" <> rest | "sµ" <> rest -> {
      use #(number, rest) <- result.try(split_to_unit(rest))
      parse_duration_string_loop(rest, add(duration, microseconds(number)))
    }
    "sm" <> rest -> {
      use #(number, rest) <- result.try(split_to_unit(rest))
      parse_duration_string_loop(rest, add(duration, milliseconds(number)))
    }
    "s" <> rest -> {
      use #(number, rest) <- result.try(split_to_unit(rest))
      parse_duration_string_loop(rest, add(duration, seconds(number)))
    }
    "m" <> rest -> {
      use #(number, rest) <- result.try(split_to_unit(rest))
      parse_duration_string_loop(rest, add(duration, minutes(number)))
    }
    "h" <> rest -> {
      use #(number, rest) <- result.try(split_to_unit(rest))
      parse_duration_string_loop(rest, add(duration, hours(number)))
    }
    "d" <> rest -> {
      use #(number, rest) <- result.try(split_to_unit(rest))
      parse_duration_string_loop(rest, add(duration, days(number)))
    }
    "w" <> rest -> {
      use #(number, rest) <- result.try(split_to_unit(rest))
      parse_duration_string_loop(rest, add(duration, weeks(number)))
    }
    "y" <> rest -> {
      use #(number, rest) <- result.try(split_to_unit(rest))
      parse_duration_string_loop(rest, add(duration, years(number)))
    }
    "" -> Ok(duration)
    _ -> Error("Invalid duration string '" <> reversed <> "'")
  }
}

fn parse_duration_string(s: String) -> Result(Duration, String) {
  parse_duration_string_loop(string.reverse(s), zero())
}

pub fn decoder() -> decode.Decoder(Duration) {
  use value <- decode.then(decode.string)
  case parse_duration_string(value) {
    Ok(duration) -> decode.success(duration)
    Error(message) -> decode.failure(zero(), message)
  }
}

fn part_to_string(value: Int, suffix: String) -> String {
  case value {
    0 -> ""
    n -> int.to_string(n) <> suffix
  }
}

pub fn to_string(duration: Duration) -> String {
  let res =
    part_to_string(duration.years, "y")
    <> part_to_string(duration.weeks, "w")
    <> part_to_string(duration.days, "d")
    <> part_to_string(duration.hours, "h")
    <> part_to_string(duration.minutes, "m")
    <> part_to_string(duration.seconds, "s")
    <> part_to_string(duration.milliseconds, "ms")
    <> part_to_string(duration.microseconds, "us")
    <> part_to_string(duration.nanoseconds, "ns")

  case res {
    "" -> "0ns"
    _ -> res
  }
}

pub fn to_json(duration: Duration) -> json.Json {
  json.string(to_string(duration))
}
