import gleam/json
import gleam/option
import gleeunit/should
import pont/value
import suweal/duration
import suweal/surreal_ql

//-----------------------------------------------------------------------------------------------//
//                                            To JSON                                            //
//-----------------------------------------------------------------------------------------------//

pub fn surreal_ql_string_to_json_test() {
  "Hello world!"
  |> surreal_ql.String
  |> surreal_ql.to_json
  |> should.equal(json.string("Hello world!"))
}

pub fn surreal_ql_int_to_json_test() {
  42
  |> surreal_ql.Int
  |> surreal_ql.to_json
  |> should.equal(json.int(42))
}

pub fn surreal_ql_float_to_json_test() {
  42.0
  |> surreal_ql.Float
  |> surreal_ql.to_json
  |> should.equal(json.float(42.0))
}

pub fn surreal_ql_bool_to_json_test() {
  False
  |> surreal_ql.Bool
  |> surreal_ql.to_json
  |> should.equal(json.bool(False))
}

pub fn surreal_ql_datetime_to_json_test() {
  "2024-06-05T12:34:56Z"
  |> surreal_ql.Datetime
  |> surreal_ql.to_json
  |> should.equal(json.string("2024-06-05T12:34:56Z"))
}

pub fn surreal_ql_null_to_json_test() {
  surreal_ql.Null
  |> surreal_ql.to_json
  |> should.equal(json.string("NONE"))
}

pub fn surreal_ql_object_to_json_test() {
  surreal_ql.Object([
    #("key1", surreal_ql.String("value1")),
    #("key2", surreal_ql.Int(42)),
  ])
  |> surreal_ql.to_json
  |> should.equal(
    json.object([
      #("key1", json.string("value1")),
      #("key2", json.int(42)),
    ]),
  )
}

pub fn surreal_ql_raw_to_json_test() {
  "user:123"
  |> surreal_ql.Raw
  |> surreal_ql.to_json
  |> should.equal(json.string("user:123"))
}

pub fn surreal_ql_array_to_json_test() {
  surreal_ql.Array([
    surreal_ql.String("a"),
    surreal_ql.String("b"),
    surreal_ql.String("c"),
  ])
  |> surreal_ql.to_json
  |> should.equal(
    json.preprocessed_array([
      json.string("a"),
      json.string("b"),
      json.string("c"),
    ]),
  )
}

pub fn surreal_ql_bytes_to_json_test() {
  surreal_ql.Bytes(<<97, 98, 99>>)
  |> surreal_ql.to_json
  |> should.equal(json.string("616263"))
}

pub fn surreal_ql_zero_duration_to_json_test() {
  duration.Duration(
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
  |> surreal_ql.Duration()
  |> surreal_ql.to_json
  |> should.equal(json.string("0ns"))
}

pub fn surreal_ql_duration_to_json_test() {
  duration.Duration(
    nanoseconds: 1,
    microseconds: 2,
    milliseconds: 3,
    seconds: 4,
    minutes: 5,
    hours: 6,
    days: 7,
    weeks: 8,
    years: 9,
  )
  |> surreal_ql.Duration()
  |> surreal_ql.to_json
  |> should.equal(json.string("9y8w7d6h5m4s3ms2us1ns"))
}

//-----------------------------------------------------------------------------------------------//
//                                            To String                                            //
//-----------------------------------------------------------------------------------------------//

pub fn surreal_ql_string_to_string_test() {
  "Hello world!"
  |> surreal_ql.String
  |> surreal_ql.to_string
  |> should.equal("\"Hello world!\"")
}

pub fn surreal_ql_string_with_escape_to_string_test() {
  "\\Hello \"world\"!"
  |> surreal_ql.String
  |> surreal_ql.to_string
  |> should.equal("\"\\\\Hello \\\"world\\\"!\"")
}

pub fn surreal_ql_int_to_string_test() {
  42
  |> surreal_ql.Int
  |> surreal_ql.to_string
  |> should.equal("42")
}

pub fn surreal_ql_float_to_string_test() {
  42.0
  |> surreal_ql.Float
  |> surreal_ql.to_string
  |> should.equal("42.0")
}

pub fn surreal_ql_bool_to_string_test() {
  False
  |> surreal_ql.Bool
  |> surreal_ql.to_string
  |> should.equal("false")

  True
  |> surreal_ql.Bool
  |> surreal_ql.to_string
  |> should.equal("true")
}

pub fn surreal_ql_datetime_to_string_test() {
  "2024-06-05T12:34:56Z"
  |> surreal_ql.Datetime
  |> surreal_ql.to_string
  |> should.equal("d\"2024-06-05T12:34:56Z\"")
}

pub fn surreal_ql_null_to_string_test() {
  surreal_ql.Null
  |> surreal_ql.to_string
  |> should.equal("NONE")
}

pub fn surreal_ql_object_to_string_test() {
  surreal_ql.Object([
    #("key1", surreal_ql.String("value1")),
    #("key2", surreal_ql.Int(42)),
  ])
  |> surreal_ql.to_string
  |> should.equal("{key1: \"value1\", key2: 42}")
}

pub fn surreal_ql_raw_to_string_test() {
  "user:123"
  |> surreal_ql.Raw
  |> surreal_ql.to_string
  |> should.equal("user:123")
}

pub fn surreal_ql_array_to_string_test() {
  surreal_ql.Array([
    surreal_ql.String("a"),
    surreal_ql.String("b"),
    surreal_ql.String("c"),
  ])
  |> surreal_ql.to_string
  |> should.equal("[\"a\", \"b\", \"c\"]")
}

pub fn surreal_ql_bytes_to_string_test() {
  surreal_ql.Bytes(<<97, 98, 99>>)
  |> surreal_ql.to_string
  |> should.equal("b\"616263\"")
}

pub fn surreal_ql_zero_duration_to_string_test() {
  duration.Duration(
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
  |> surreal_ql.Duration()
  |> surreal_ql.to_string
  |> should.equal("0ns")
}

pub fn surreal_ql_duration_to_string_test() {
  duration.Duration(
    nanoseconds: 1,
    microseconds: 2,
    milliseconds: 3,
    seconds: 4,
    minutes: 5,
    hours: 6,
    days: 7,
    weeks: 8,
    years: 9,
  )
  |> surreal_ql.Duration()
  |> surreal_ql.to_string
  |> should.equal("9y8w7d6h5m4s3ms2us1ns")
}

//-----------------------------------------------------------------------------------------------//
//                                        From JSON Value                                        //
//-----------------------------------------------------------------------------------------------//

pub fn surreal_ql_null_from_value_test() {
  value.Null
  |> surreal_ql.from_value
  |> should.equal(surreal_ql.Null)
}

pub fn surreal_ql_string_from_json_test() {
  value.String("Hello world!")
  |> surreal_ql.from_value
  |> should.equal(surreal_ql.String("Hello world!"))
}

pub fn surreal_ql_int_from_json_test() {
  value.Integer(42)
  |> surreal_ql.from_value
  |> should.equal(surreal_ql.Int(42))
}

pub fn surreal_ql_float_from_json_test() {
  value.Float(42.0)
  |> surreal_ql.from_value
  |> should.equal(surreal_ql.Float(42.0))
}

pub fn surreal_ql_bool_from_json_test() {
  value.Boolean(False)
  |> surreal_ql.from_value
  |> should.equal(surreal_ql.Bool(False))
}

pub fn surreal_ql_array_from_json_test() {
  value.List([
    value.String("a"),
    value.String("b"),
    value.String("c"),
  ])
  |> surreal_ql.from_value
  |> should.equal(
    surreal_ql.Array([
      surreal_ql.String("a"),
      surreal_ql.String("b"),
      surreal_ql.String("c"),
    ]),
  )
}

pub fn surreal_ql_object_from_json_test() {
  value.Object([
    #("key1", value.String("value1")),
    #("key2", value.Integer(42)),
  ])
  |> surreal_ql.from_value
  |> should.equal(
    surreal_ql.Object([
      #("key1", surreal_ql.String("value1")),
      #("key2", surreal_ql.Int(42)),
    ]),
  )
}

pub fn surreal_ql_bytes_from_json_test() {
  value.BitArray(<<97, 98, 99>>)
  |> surreal_ql.from_value
  |> should.equal(surreal_ql.Bytes(<<97, 98, 99>>))
}

//-----------------------------------------------------------------------------------------------//
//                                           Behavior                                            //
//-----------------------------------------------------------------------------------------------//

pub fn verify_identity_array_test() {
  surreal_ql.array(["a", "b", "c"], surreal_ql.String)
  |> should.equal(
    surreal_ql.Array([
      surreal_ql.String("a"),
      surreal_ql.String("b"),
      surreal_ql.String("c"),
    ]),
  )
}

pub fn verify_identity_nullable_test() {
  surreal_ql.nullable(option.None, surreal_ql.String)
  |> should.equal(surreal_ql.Null)

  surreal_ql.nullable(option.Some("a"), surreal_ql.String)
  |> should.equal(surreal_ql.String("a"))
}
