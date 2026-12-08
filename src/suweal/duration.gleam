import gleam/int
import gleam/json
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
