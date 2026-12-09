import gleam/dynamic
import gleam/dynamic/decode
import gleeunit/should
import suweal/duration

pub fn test_decode_duration_string_test() {
  dynamic.string("2d24h8s121ms")
  |> decode.run(duration.decoder())
  |> should.be_ok()
  |> should.equal(duration.Duration(
    nanoseconds: 0,
    microseconds: 0,
    milliseconds: 121,
    seconds: 8,
    minutes: 0,
    hours: 24,
    days: 2,
    weeks: 0,
    years: 0,
  ))
}

pub fn test_decode_full_duration_string_test() {
  dynamic.string("1y2w3d4h5m6s7ms8us9ns")
  |> decode.run(duration.decoder())
  |> should.be_ok()
  |> should.equal(duration.Duration(
    nanoseconds: 9,
    microseconds: 8,
    milliseconds: 7,
    seconds: 6,
    minutes: 5,
    hours: 4,
    days: 3,
    weeks: 2,
    years: 1,
  ))
}
