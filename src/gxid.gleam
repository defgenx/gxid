import gleam/bit_array
import gleam/erlang/process.{type Subject}
import gleam/order.{type Order}
import gleam/otp/actor
import gleam/result
import gleam/string

const actor_timeout = 1000

/// A globally unique, sortable 12-byte identifier
///
/// This is an opaque type to ensure its RO nature
pub opaque type XID {
  XID(time: Int, machine_id: Int, pid: Int, counter: Int, string: String)
}

/// Generates a new XID
///
/// Safe to call from any number of processes at once: no process needs to be
/// started first.
///
/// ### Usage
/// ```gleam
/// import gxid.{type XID}
///
/// let xid: XID = gxid.new()
/// ```
pub fn new() -> XID {
  let #(time, machine_id, pid, counter) = next()
  let bits = <<time:32, machine_id:24, pid:16, counter:24>>
  XID(time, machine_id, pid, counter, encode(bits))
}

/// Parses an XID from its 20-character string representation
///
/// ### Usage
/// ```gleam
/// import gxid
///
/// let assert Ok(xid) = gxid.parse("9m4e2mr0ui3e8a215n4g")
/// ```
pub fn parse(str_xid: String) -> Result(XID, Nil) {
  str_xid
  |> decode
  |> result.try(from_bit_array)
}

/// Builds an XID from its 12-byte binary representation
pub fn from_bit_array(bit_xid: BitArray) -> Result(XID, Nil) {
  case bit_xid {
    <<time:32, machine_id:24, pid:16, counter:24>> ->
      Ok(XID(time, machine_id, pid, counter, encode(bit_xid)))
    _ -> Error(Nil)
  }
}

/// Returns the 12-byte binary representation of an XID
pub fn to_bit_array(xid: XID) -> BitArray {
  <<xid.time:32, xid.machine_id:24, xid.pid:16, xid.counter:24>>
}

/// Returns xid string representation from XID type
pub fn string(xid: XID) -> String {
  xid.string
}

/// Returns the creation time, in seconds since the Unix epoch
pub fn time(xid: XID) -> Int {
  xid.time
}

/// Returns machine id from XID type
pub fn machine_id(xid: XID) -> Int {
  xid.machine_id
}

/// Returns PID from XID type
pub fn pid(xid: XID) -> Int {
  xid.pid
}

/// Returns the counter from XID type
pub fn counter(xid: XID) -> Int {
  xid.counter
}

/// Returns the counter from XID type
@deprecated("Use gxid.counter")
pub fn random_number(xid: XID) -> Int {
  xid.counter
}

/// Orders two XIDs by creation time, then machine, process and counter
pub fn compare(a: XID, b: XID) -> Order {
  string.compare(a.string, b.string)
}

/// Message handled by the generator started with `start`
pub opaque type Message {
  Generate(Subject(XID))
}

/// Starts a process generating XIDs
@deprecated("Use gxid.new, which needs no process")
pub fn start() -> Result(Subject(Message), actor.StartError) {
  actor.new(Nil)
  |> actor.on_message(fn(state, msg) {
    case msg {
      Generate(reply) -> {
        process.send(reply, new())
        actor.continue(state)
      }
    }
  })
  |> actor.start
  |> result.map(fn(started) { started.data })
}

/// Generates an XID through a process started with `start`
@deprecated("Use gxid.new, which needs no process")
pub fn generate(channel: Subject(Message)) -> XID {
  actor.call(channel, actor_timeout, Generate)
}

/// Builds an XID from its 12-byte binary representation
@deprecated("Use gxid.from_bit_array, which does not crash on invalid input")
pub fn to_xid(bit_xid: BitArray) -> XID {
  let assert Ok(xid) = from_bit_array(bit_xid)
  xid
}

// The string form is base32hex (0-9a-v) of the 96 bits padded with 4 zero bits.
fn encode(bit_xid: BitArray) -> String {
  let assert Ok(xid) =
    do_encode(<<bit_xid:bits, 0:4>>, <<>>)
    |> bit_array.to_string
  xid
}

fn do_encode(bits: BitArray, acc: BitArray) -> BitArray {
  case bits {
    <<value:5, rest:bits>> -> {
      let char = case value < 10 {
        True -> value + 48
        False -> value + 87
      }
      do_encode(rest, <<acc:bits, char>>)
    }
    _ -> acc
  }
}

// Non-zero padding bits are rejected, so every XID has a single string form.
fn decode(xid: String) -> Result(BitArray, Nil) {
  use bits <- result.try(do_decode(<<xid:utf8>>, <<>>))
  case bits {
    <<id:bits-size(96), 0:4>> -> Ok(id)
    _ -> Error(Nil)
  }
}

fn do_decode(input: BitArray, acc: BitArray) -> Result(BitArray, Nil) {
  case input {
    <<>> -> Ok(acc)
    <<char, rest:bytes>> if char >= 48 && char <= 57 -> {
      let value = char - 48
      do_decode(rest, <<acc:bits, value:5>>)
    }
    <<char, rest:bytes>> if char >= 97 && char <= 118 -> {
      let value = char - 87
      do_decode(rest, <<acc:bits, value:5>>)
    }
    _ -> Error(Nil)
  }
}

@external(erlang, "gxid_ffi", "next")
fn next() -> #(Int, Int, Int, Int)
