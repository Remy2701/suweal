import gleam/dynamic/decode
import gleam/json
import gleam/option.{None, Some}
import suweal/wss/surreal_wss

pub fn surreal_wss_live_response_decoder_test() {
  let json =
    json.object([
      #(
        "result",
        json.object([
          #("action", json.string("UPDATE")),
          #("id", json.string("2cc0f188-f9bc-4012-868d-9028c64955da")),
          #("record", json.string("friend:out2eo8wmckhvffe2dfg")),
          #(
            "result",
            json.object([
              #("created_at", json.string("2026-12-30T08:30:59.065466998Z")),
              #("id", json.string("friend:out2eo8wmckhvffe2dfg")),
              #("in", json.string("user:h2i37ou3figvjpfgq3vm")),
              #("out", json.string("user:l0p1twh9taoco0cqukpa")),
              #("status", json.string("accepted")),
            ]),
          ),
          #("session", json.string("90a4c075-1be6-4ce0-bc16-0fe3864ec689")),
        ]),
      ),
    ])

  let assert Ok(result) =
    json
    |> json.to_string()
    |> json.parse(surreal_wss.surreal_wss_response_decoder(decode.success(Nil)))

  let assert surreal_wss.LiveResponse(
    action: "UPDATE",
    id: "2cc0f188-f9bc-4012-868d-9028c64955da",
    record: Some("friend:out2eo8wmckhvffe2dfg"),
    ..,
  ) = result
}

pub fn surreal_wss_killed_live_response_decoder_test() {
  let json =
    json.object([
      #(
        "result",
        json.object([
          #("action", json.string("KILLED")),
          #("id", json.string("2cc0f188-f9bc-4012-868d-9028c64955da")),
          #("record", json.null()),
          #("result", json.null()),
          #("session", json.null()),
        ]),
      ),
    ])

  let assert Ok(result) =
    json
    |> json.to_string()
    |> json.parse(surreal_wss.surreal_wss_response_decoder(decode.success(Nil)))

  let assert surreal_wss.LiveResponse(
    action: "KILLED",
    id: "2cc0f188-f9bc-4012-868d-9028c64955da",
    record: None,
    ..,
  ) = result
}

pub fn surreal_wss_query_response_decoder_test() {
  let json =
    json.object([
      #("id", json.int(1232)),
      #(
        "result",
        json.preprocessed_array([
          json.object([
            #("result", json.string("2cc0f188-f9bc-4012-868d-9028c64955da")),
            #("status", json.string("OK")),
            #("time", json.string("769.425µs")),
            #("type", json.string("live")),
          ]),
        ]),
      ),
    ])

  let assert Ok(result) =
    json
    |> json.to_string()
    |> json.parse(surreal_wss.surreal_wss_response_decoder(decode.success(Nil)))

  let assert surreal_wss.QueryResponse(id: 1232, ..) = result
}

pub fn surreal_wss_query_error_response_decoder_test() {
  let json =
    json.object([
      #("id", json.int(123)),
      #(
        "result",
        json.preprocessed_array([
          json.object([
            #(
              "details",
              json.object([#("kind", json.string("NamespaceEmpty"))]),
            ),
            #("kind", json.string("Validation")),
            #("result", json.string("Specify a namespace to use")),
            #("status", json.string("ERR")),
            #("time", json.string("83.099µs")),
            #("type", json.string("live")),
          ]),
        ]),
      ),
    ])

  let assert Ok(result) =
    json
    |> json.to_string()
    |> json.parse(surreal_wss.surreal_wss_response_decoder(decode.success(Nil)))

  let assert surreal_wss.QueryResponse(id: 123, ..) = result
}
