import collie
import gleam/dict
import gleam/erlang/process
import gleam/json
import gleam/option.{type Option, None, Some}
import gleeunit/should
import suweal
import suweal/wss/surreal_wss

/// Collie's `Next` type is opaque and thus does not expose its internal 
/// structure. This type mirrors Collie's `Next` type but exposes its internal 
/// structure for testing purposes.
type Next(state, message) {
  Continue(state: state, selector: Option(process.Selector(message)))
  NormalStop
  AbnormalStop(reason: String)
}

/// Unsafely casts Collie's opaque `Next` type to the testable `Next` type.
/// This should only be used in tests.
@external(erlang, "gleam_stdlib", "identity")
fn unsafe_cast(value: collie.Next(state, message)) -> Next(state, message)

pub fn verify_collie_next_cast_test() {
  collie.continue(1)
  |> unsafe_cast()
  |> should.equal(Continue(state: 1, selector: None))

  collie.stop()
  |> unsafe_cast()
  |> should.equal(NormalStop)

  collie.stop_abnormal("Stopped")
  |> unsafe_cast()
  |> should.equal(AbnormalStop(reason: "Stopped"))
}

pub fn surreal_wss_query_test() {
  let state =
    surreal_wss.surreal_wss_state(suweal.Connection(
      "endpoint",
      "namespace",
      "database",
      "auth",
    ))

  let subject = process.new_subject()
  let text_frame_received = process.new_subject()
  let send_text_frame = fn(text: String) {
    process.send(text_frame_received, text)
    Ok(Nil)
  }

  let state =
    surreal_wss.handle_message(
      send_text_frame: send_text_frame,
      state: state,
      message: collie.User(surreal_wss.Query(subject, "SELECT * FROM table")),
    )
    |> unsafe_cast()

  let assert Continue(state: state, ..) = state
  assert state.receivers == dict.from_list([#(1, subject)])
  assert state.last_id == 1

  let assert Ok(received_text) = process.receive(text_frame_received, 1000)
  assert received_text
    == json.to_string(
      json.object([
        #("id", json.int(1)),
        #("method", json.string("query")),
        #(
          "params",
          json.preprocessed_array([json.string("SELECT * FROM table")]),
        ),
      ]),
    )

  let state =
    surreal_wss.handle_message(
      send_text_frame: send_text_frame,
      state: state,
      message: collie.Text(
        json.object([
          #("id", json.int(1)),
          #(
            "result",
            json.preprocessed_array([
              json.object([
                #("status", json.string("OK")),
                #("time", json.string("700µs")),
                #("type", json.string("query")),
                #("result", json.null()),
              ]),
            ]),
          ),
        ])
        |> json.to_string(),
      ),
    )
    |> unsafe_cast()

  let assert Continue(state: state, ..) = state
  assert state.receivers == dict.new()
  assert state.last_id == 1

  let assert Ok(received) = process.receive(subject, 1000)
  let assert surreal_wss.QueryResponse(
    id: 1,
    result: [
      suweal.SurrealResponse(time: "700µs", type_: Some("query"), result: None),
    ],
  ) = received
}

pub fn surreal_wss_live_query_test() {
  let state =
    surreal_wss.surreal_wss_state(suweal.Connection(
      "endpoint",
      "namespace",
      "database",
      "auth",
    ))

  let subject = process.new_subject()
  let text_frame_received = process.new_subject()
  let send_text_frame = fn(text: String) {
    process.send(text_frame_received, text)
    Ok(Nil)
  }

  let state =
    surreal_wss.handle_message(
      send_text_frame: send_text_frame,
      state: state,
      message: collie.User(surreal_wss.Query(
        subject,
        "LIVE SELECT * FROM table",
      )),
    )
    |> unsafe_cast()

  let assert Continue(state: state, ..) = state
  assert state.receivers == dict.from_list([#(1, subject)])
  assert state.last_id == 1

  let assert Ok(received_text) = process.receive(text_frame_received, 1000)
  assert received_text
    == json.to_string(
      json.object([
        #("id", json.int(1)),
        #("method", json.string("query")),
        #(
          "params",
          json.preprocessed_array([json.string("LIVE SELECT * FROM table")]),
        ),
      ]),
    )

  let uuid = "2cc0f188-f9bc-4012-868d-9028c64955da"

  let state =
    surreal_wss.handle_message(
      send_text_frame: send_text_frame,
      state: state,
      message: collie.Text(
        json.object([
          #("id", json.int(1)),
          #(
            "result",
            json.preprocessed_array([
              json.object([
                #("status", json.string("OK")),
                #("time", json.string("700µs")),
                #("type", json.string("live")),
                #("result", json.string(uuid)),
              ]),
            ]),
          ),
        ])
        |> json.to_string(),
      ),
    )
    |> unsafe_cast()

  let assert Continue(state: state, ..) = state
  assert state.receivers == dict.new()
  assert state.live_receivers == dict.from_list([#(uuid, subject)])
  assert state.last_id == 1

  // Expect no response
  let assert Error(_) = process.receive(subject, 100)

  let state =
    surreal_wss.handle_message(
      send_text_frame: send_text_frame,
      state: state,
      message: collie.Text(
        json.object([
          #(
            "result",
            json.object([
              #("action", json.string("UPDATE")),
              #("id", json.string(uuid)),
              #("record", json.string("table:id123")),
              #("result", json.null()),
              #("session", json.string("session123")),
            ]),
          ),
        ])
        |> json.to_string(),
      ),
    )
    |> unsafe_cast()

  let assert Continue(state: state, ..) = state
  assert state.receivers == dict.new()
  assert state.live_receivers == dict.from_list([#(uuid, subject)])
  assert state.last_id == 1

  let assert Ok(response) = process.receive(subject, 1000)
  let assert surreal_wss.LiveResponse(
    session: Some("session123"),
    action: "UPDATE",
    id: received_uuid,
    record: Some("table:id123"),
    result: None,
  ) = response
  assert received_uuid == uuid

  let state =
    surreal_wss.handle_message(
      send_text_frame: send_text_frame,
      state: state,
      message: collie.Text(
        json.object([
          #(
            "result",
            json.object([
              #("action", json.string("KILLED")),
              #("id", json.string(uuid)),
              #("record", json.null()),
              #("result", json.null()),
              #("session", json.null()),
            ]),
          ),
        ])
        |> json.to_string(),
      ),
    )
    |> unsafe_cast()

  let assert Continue(state: state, ..) = state
  assert state.receivers == dict.new()
  assert state.live_receivers == dict.new()
  assert state.last_id == 1

  let assert Ok(response) = process.receive(subject, 1000)
  let assert surreal_wss.LiveResponse(
    session: None,
    action: "KILLED",
    id: received_uuid,
    record: None,
    result: None,
  ) = response
  assert received_uuid == uuid
}
