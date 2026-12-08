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
