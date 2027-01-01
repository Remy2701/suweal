import collie
import gleam/dict
import gleam/dynamic
import gleam/dynamic/decode
import gleam/erlang/process
import gleam/function
import gleam/http/request
import gleam/io
import gleam/json
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/otp/actor
import gleam/pair
import gleam/result
import gleam/string
import suweal
import suweal/surreal_ql

// –––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //
//                                 Connection                                 //
// –––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //

/// A WebSocket connection to a SurrealDB instance.
pub type SurrealWssConnection {
  SurrealWssConnection(
    subject: process.Subject(SurrealWssMessage),
    connection: suweal.Connection,
  )
}

/// Returns a new connection with the specified namespace.
pub fn with_namespace(
  connection: SurrealWssConnection,
  namespace: String,
) -> SurrealWssConnection {
  SurrealWssConnection(
    ..connection,
    connection: suweal.with_namespace(connection.connection, namespace),
  )
}

/// Returns a new connection with the specified database.
pub fn with_database(
  connection: SurrealWssConnection,
  database: String,
) -> SurrealWssConnection {
  SurrealWssConnection(
    ..connection,
    connection: suweal.with_database(connection.connection, database),
  )
}

// –––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //
//                                   Errors                                   //
// –––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //

/// Represents errors that can occur when interacting with a SurrealDB WebSocket 
/// connection.
pub type SurrealWssError {
  InvalidUrl
  FailedToConnect
}

// –––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //
//                               Subject Alias                                //
// –––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //

/// The type alias for the receiver subject used in SurrealDB WebSocket 
/// messages.
pub type ReceiverSubject =
  process.Subject(SurrealWssResponse(dynamic.Dynamic))

// –––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //
//                                Instruction                                 //
// –––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //

type WssInstruction {
  WssInstruction(id: Int, method: String, params: List(json.Json))
}

fn instruction_to_json(instruction: WssInstruction) -> json.Json {
  json.object([
    #("id", json.int(instruction.id)),
    #("method", json.string(instruction.method)),
    #("params", json.preprocessed_array(instruction.params)),
  ])
}

// –––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //
//                               Actor Message                                //
// –––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //

/// The (user) message that can be sent over a SurrealDB WebSocket connection.
pub type SurrealWssMessage {
  Query(receiver: ReceiverSubject, query: String)
  Signup(
    receiver: ReceiverSubject,
    collection: String,
    fields: List(#(String, surreal_ql.SurrealQL)),
  )
  Signin(
    receiver: ReceiverSubject,
    collection: String,
    fields: List(#(String, surreal_ql.SurrealQL)),
  )
  Use(receiver: ReceiverSubject, namespace: String, database: String)
  Kill(receiver: ReceiverSubject, uuid: String)
}

fn surreal_wss_message_to_instruction(
  message: SurrealWssMessage,
  id id: Int,
  connection connection: suweal.Connection,
) -> WssInstruction {
  WssInstruction(
    id: id,
    method: case message {
      Query(..) -> "query"
      Signup(..) -> "signup"
      Signin(..) -> "signin"
      Use(..) -> "use"
      Kill(..) -> "kill"
    },
    params: case message {
      Query(query:, receiver: _) -> [json.string(query)]
      Signup(collection:, fields:, receiver: _)
      | Signin(collection:, fields:, receiver: _) -> [
        case collection {
          "" -> {
            fields
            |> list.map(pair.map_second(_, surreal_ql.to_json))
            |> json.object
          }
          _ -> {
            json.object([
              #("NS", json.string(connection.namespace)),
              #("DB", json.string(connection.database)),
              #("AC", json.string(collection)),
              ..list.map(fields, pair.map_second(_, surreal_ql.to_json))
            ])
          }
        },
      ]
      Use(namespace:, database:, receiver: _) -> [
        json.string(namespace),
        json.string(database),
      ]
      Kill(uuid:, receiver: _) -> [json.string(uuid)]
    },
  )
}

// –––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //
//                                Actor State                                 //
// –––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //

/// The internal state of a SurrealDB WebSocket connection.
@internal
pub type SurrealWssState {
  SurrealWssState(
    connection: suweal.Connection,
    receivers: dict.Dict(Int, ReceiverSubject),
    live_receivers: dict.Dict(String, ReceiverSubject),
    last_id: Int,
    pending_use: Option(#(String, String)),
  )
}

@internal
pub fn surreal_wss_state(connection: suweal.Connection) {
  SurrealWssState(
    connection: connection,
    receivers: dict.new(),
    live_receivers: dict.new(),
    pending_use: None,
    last_id: 0,
  )
}

fn increment_id(state: SurrealWssState) -> SurrealWssState {
  SurrealWssState(..state, last_id: state.last_id + 1)
}

fn add_receiver(
  state: SurrealWssState,
  id: Int,
  receiver: ReceiverSubject,
) -> SurrealWssState {
  SurrealWssState(
    ..state,
    receivers: dict.insert(state.receivers, id, receiver),
  )
}

fn remove_receiver(state: SurrealWssState, id: Int) -> SurrealWssState {
  SurrealWssState(..state, receivers: dict.drop(state.receivers, [id]))
}

fn add_live_receiver(
  state: SurrealWssState,
  key: String,
  receiver: ReceiverSubject,
) -> SurrealWssState {
  SurrealWssState(
    ..state,
    live_receivers: dict.insert(state.live_receivers, key, receiver),
  )
}

fn remove_live_receiver(
  state: SurrealWssState,
  key: String,
) -> SurrealWssState {
  SurrealWssState(
    ..state,
    live_receivers: dict.drop(state.live_receivers, [key]),
  )
}

fn set_pending_use(
  state: SurrealWssState,
  namespace: String,
  database: String,
) -> SurrealWssState {
  SurrealWssState(..state, pending_use: Some(#(namespace, database)))
}

fn apply_pending_use(state: SurrealWssState) -> SurrealWssState {
  case state.pending_use {
    Some(#(namespace, database)) -> {
      SurrealWssState(
        ..state,
        pending_use: None,
        connection: state.connection
          |> suweal.with_namespace(namespace)
          |> suweal.with_database(database),
      )
    }
    None -> state
  }
}

// –––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //
//                                  Response                                  //
// –––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––––– //

pub type SurrealWssResponse(a) {
  AuthResponse(id: Int, result: String)
  ErrorResponse(id: Int, error: SurrealWssResponseError)
  QueryResponse(id: Int, result: List(suweal.SurrealResponse(a)))
  LiveResponse(
    session: option.Option(String),
    action: String,
    id: String,
    record: option.Option(String),
    result: option.Option(a),
  )
  UseResponse(id: Int)
}

fn surreal_wss_response_id(
  response: SurrealWssResponse(a),
) -> option.Option(Int) {
  case response {
    AuthResponse(id, _) -> Some(id)
    ErrorResponse(id, _) -> Some(id)
    QueryResponse(id, _) -> Some(id)
    LiveResponse(..) -> None
    UseResponse(id) -> Some(id)
  }
}

pub type SurrealWssResponseError {
  SurrealWssResponseError(
    cause: Option(String),
    code: Int,
    kind: String,
    message: String,
  )
}

fn collie_socket_reason_to_surreal_wss_response_error(
  error: collie.SocketReason,
) -> SurrealWssResponseError {
  SurrealWssResponseError(
    cause: Some(case error {
      collie.Closed -> "Connection closed"
      collie.Timeout -> "Timeout"
      collie.Badarg -> "Bad argument"
      collie.Terminated -> "Terminated"
      collie.Eaddrinuse -> "Address in use"
      collie.Eaddrnotavail -> "Address not available"
      collie.Eafnosupport -> "Address family not supported"
      collie.Ealready -> "Operation already in progress"
      collie.Econnaborted -> "Connection aborted"
      collie.Econnrefused -> "Connection refused"
      collie.Econnreset -> "Connection reset"
      collie.Edestaddrreq -> "Destination address required"
      collie.Ehostdown -> "Host down"
      collie.Ehostunreach -> "Host unreachable"
      collie.Einprogress -> "Operation in progress"
      collie.Eisconn -> "Socket is connected"
      collie.Emsgsize -> "Message too long"
      collie.Enetdown -> "Network is down"
      collie.Enetunreach -> "Network unreachable"
      collie.Enopkg -> "No package available"
      collie.Enoprotoopt -> "Protocol not available"
      collie.Enotconn -> "Socket is not connected"
      collie.Enotty -> "Not a typewriter"
      collie.Enotsock -> "Not a socket"
      collie.Eproto -> "Protocol error"
      collie.Eprotonosupport -> "Protocol not supported"
      collie.Eprototype -> "Protocol wrong type for socket"
      collie.Esocktnosupport -> "Socket type not supported"
      collie.Etimedout -> "Operation timed out"
      collie.Ewouldblock -> "Operation would block"
      collie.Exbadport -> "Bad port"
      collie.Exbadseq -> "Bad sequence"
    }),
    code: 0,
    kind: "SendError",
    message: "Failed to send message",
  )
}

fn surreal_wss_response_error_decoder() -> decode.Decoder(
  SurrealWssResponseError,
) {
  use cause <- decode.field("cause", decode.optional(decode.string))
  use code <- decode.field("code", decode.int)
  use kind <- decode.field("kind", decode.string)
  use message <- decode.field("message", decode.string)

  decode.success(SurrealWssResponseError(cause, code, kind, message))
}

fn surreal_wss_live_response_decoder(
  decoder: decode.Decoder(a),
) -> decode.Decoder(SurrealWssResponse(a)) {
  use result <- decode.field("result", {
    use action <- decode.field("action", decode.string)
    use id <- decode.field("id", decode.string)
    use record <- decode.field("record", decode.optional(decode.string))
    use result <- decode.field("result", decode.optional(decoder))
    use session <- decode.field("session", decode.optional(decode.string))

    decode.success(LiveResponse(session, action, id, record, result))
  })

  decode.success(result)
}

@internal
pub fn surreal_wss_response_decoder(
  decoder: decode.Decoder(a),
) -> decode.Decoder(SurrealWssResponse(a)) {
  use id <- decode.optional_field("id", None, decode.optional(decode.int))

  case id {
    Some(id) -> {
      use result <- decode.optional_field(
        "result",
        None,
        decode.one_of(
          decode.list(suweal.surreal_response_decoder(decoder))
            |> decode.map(QueryResponse(id, _))
            |> decode.map(Some),
          [
            decode.string
              |> decode.map(AuthResponse(id, _))
              |> decode.map(Some),
            decode.success(UseResponse(id)) |> decode.map(Some),
          ],
        ),
      )

      use error <- decode.optional_field(
        "error",
        None,
        surreal_wss_response_error_decoder()
          |> decode.map(ErrorResponse(id, _))
          |> decode.map(Some),
      )

      case result, error {
        Some(result), _ -> decode.success(result)
        None, Some(error) -> decode.success(error)
        None, None ->
          decode.failure(
            QueryResponse(0, []),
            "Missing both result and error fields",
          )
      }
    }
    None -> {
      surreal_wss_live_response_decoder(decoder)
    }
  }
}

pub fn send(
  connection: SurrealWssConnection,
  message: SurrealWssMessage,
) -> Nil {
  process.send(connection.subject, message)
}

pub fn send_query(
  connection: SurrealWssConnection,
  query: String,
  receiver: process.Subject(SurrealWssResponse(dynamic.Dynamic)),
) -> Nil {
  send(connection, Query(receiver, query))
}

pub fn send_signup(
  connection: SurrealWssConnection,
  collection: String,
  fields: List(#(String, surreal_ql.SurrealQL)),
  receiver: process.Subject(SurrealWssResponse(dynamic.Dynamic)),
) -> Nil {
  send(connection, Signup(receiver, collection, fields))
}

pub fn send_signin(
  connection connection: SurrealWssConnection,
  collection collection: String,
  fields fields: List(#(String, surreal_ql.SurrealQL)),
  receiver receiver: process.Subject(SurrealWssResponse(dynamic.Dynamic)),
) -> Nil {
  send(connection, Signin(receiver, collection, fields))
}

pub fn send_root_signin(
  connection connection: SurrealWssConnection,
  username username: String,
  password password: String,
  receiver receiver: process.Subject(SurrealWssResponse(dynamic.Dynamic)),
) -> Nil {
  send_signin(
    connection:,
    collection: "",
    fields: [
      #("user", surreal_ql.String(username)),
      #("pass", surreal_ql.String(password)),
    ],
    receiver:,
  )
}

pub type SurrealWssConnectionBuilder {
  SurrealWssConnectionBuilder(
    connection: suweal.Connection,
    name: Option(process.Name(collie.WebsocketMessage(SurrealWssMessage))),
    on_close: fn(collie.DisconnectReason) -> Nil,
  )
}

pub fn new(connection: suweal.Connection) {
  SurrealWssConnectionBuilder(connection, None, fn(_) { Nil })
}

pub fn named(
  builder: SurrealWssConnectionBuilder,
  name: process.Name(collie.WebsocketMessage(SurrealWssMessage)),
) -> SurrealWssConnectionBuilder {
  SurrealWssConnectionBuilder(..builder, name: Some(name))
}

pub fn on_close(
  builder: SurrealWssConnectionBuilder,
  on_close: fn(collie.DisconnectReason) -> Nil,
) -> SurrealWssConnectionBuilder {
  SurrealWssConnectionBuilder(..builder, on_close: on_close)
}

pub fn start(
  builder: SurrealWssConnectionBuilder,
) -> Result(SurrealWssConnection, SurrealWssError) {
  use req <- result.try(
    request.to(builder.connection.endpoint <> "/rpc")
    |> result.replace_error(InvalidUrl),
  )
  let req =
    req
    |> request.prepend_header("Authorization", builder.connection.authorization)
    |> request.prepend_header("Surreal-DB", builder.connection.database)
    |> request.prepend_header("Surreal-NS", builder.connection.namespace)
    |> request.prepend_header("Sec-WebSocket-Protocol", "json")

  let collie =
    req
    |> collie.new(surreal_wss_state(builder.connection))
    |> collie.on_message(fn(connection, state, message) {
      handle_message(
        send_text_frame: collie.send_text_frame(connection, _),
        state:,
        message:,
      )
    })
    |> collie.on_close(fn(_, reason) { builder.on_close(reason) })

  let collie = case builder.name {
    Some(name) -> collie.named(collie, name)
    None -> collie
  }

  use client <- result.try(
    collie
    |> collie.start()
    |> result.replace_error(FailedToConnect),
  )

  use forwarder <- result.try(
    actor.new_with_initialiser(100, fn(self) {
      client.data |> actor.initialised() |> actor.returning(self) |> Ok
    })
    |> actor.on_message(fn(state, message) {
      process.send(state, collie.to_user_message(message))
      actor.continue(state)
    })
    |> actor.start()
    |> result.replace_error(FailedToConnect),
  )

  let credentials = suweal.decode_credentials(builder.connection)
  case credentials {
    Ok(#(username, password)) -> {
      let receiver = process.new_subject()
      SurrealWssConnection(forwarder.data, builder.connection)
      |> send_root_signin(username:, password:, receiver:)

      let _ = process.receive(receiver, 5000)
      Nil
    }
    Error(err) -> {
      io.println(
        "[Warning] Failed to decode credentials: " <> string.inspect(err),
      )
    }
  }

  Ok(SurrealWssConnection(forwarder.data, builder.connection))
}

fn handle_text_response(
  state: SurrealWssState,
  data: String,
) -> collie.Next(SurrealWssState, a) {
  case json.parse(data, surreal_wss_response_decoder(decode.dynamic)) {
    Ok(QueryResponse(
      id:,
      result: [
        suweal.SurrealResponse(
          type_: Some("live"),
          result: option.Some(value),
          ..,
        ),
      ],
    )) -> {
      let receiver = dict.get(state.receivers, id)
      let session = decode.run(value, decode.string)

      state
      |> remove_receiver(id)
      |> case session, receiver {
        Ok(session), Ok(receiver) -> add_live_receiver(_, session, receiver)
        _, _ -> function.identity
      }
      |> collie.continue()
    }
    Ok(LiveResponse(session:, action: "KILLED", id:, record:, result:)) -> {
      let _ =
        dict.get(state.live_receivers, id)
        |> result.map(fn(receiver) {
          process.send(
            receiver,
            LiveResponse(session:, action: "KILLED", id:, record:, result:),
          )
        })

      state
      |> remove_live_receiver(id)
      |> collie.continue()
    }
    Ok(LiveResponse(session:, action:, id:, record:, result:)) -> {
      let _ =
        dict.get(state.live_receivers, id)
        |> result.map(fn(receiver) {
          process.send(
            receiver,
            LiveResponse(session:, action:, id:, record:, result:),
          )
        })

      state
      |> collie.continue()
    }
    Ok(response) -> {
      let _ =
        surreal_wss_response_id(response)
        |> option.to_result(Nil)
        |> result.try(dict.get(state.receivers, _))
        |> result.map(process.send(_, response))

      state
      |> case surreal_wss_response_id(response) {
        Some(id) -> remove_receiver(_, id)
        None -> function.identity
      }
      |> apply_pending_use()
      |> collie.continue()
    }
    Error(_) -> {
      // Failed to parse JSON response, the response can't be forwarded to 
      // any receiver as no id can be extracted.
      // TODO: Attempt to parse ID only and send a corresponding error response 
      // to the receiver if possible.
      collie.continue(state)
    }
  }
}

fn handle_binary_response(
  state: SurrealWssState,
  _data: BitArray,
) -> collie.Next(SurrealWssState, a) {
  collie.continue(state)
}

fn handle_user_message(
  state: SurrealWssState,
  send_text_frame: fn(String) -> Result(Nil, collie.SocketReason),
  message: SurrealWssMessage,
) {
  let error =
    message
    |> surreal_wss_message_to_instruction(
      id: state.last_id + 1,
      connection: state.connection,
    )
    |> instruction_to_json()
    |> json.to_string()
    |> send_text_frame()

  case error {
    Ok(_) -> {
      state
      |> increment_id()
      |> add_receiver(state.last_id + 1, message.receiver)
      |> case message {
        Use(namespace:, database:, receiver: _) -> {
          set_pending_use(_, namespace, database)
        }
        _ -> function.identity
      }
      |> collie.continue
    }
    Error(error) -> {
      process.send(
        message.receiver,
        ErrorResponse(
          id: state.last_id + 1,
          error: collie_socket_reason_to_surreal_wss_response_error(error),
        ),
      )
      state
      |> increment_id()
      |> collie.continue
    }
  }
}

@internal
pub fn handle_message(
  send_text_frame send_text_frame: fn(String) ->
    Result(Nil, collie.SocketReason),
  state state: SurrealWssState,
  message message: collie.Message(SurrealWssMessage),
) -> collie.Next(SurrealWssState, SurrealWssMessage) {
  case message {
    collie.Text(data) -> handle_text_response(state, data)
    collie.Binary(data) -> handle_binary_response(state, data)
    collie.User(message) -> handle_user_message(state, send_text_frame, message)
  }
}
