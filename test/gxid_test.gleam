import gleam/erlang/process
import gleam/list
import gleam/order
import gleam/set
import gleeunit
import gxid

// Reference vectors from https://github.com/rs/xid
const reference_string = "9m4e2mr0ui3e8a215n4g"

const reference_bits = <<
  0x4d, 0x88, 0xe1, 0x5b, 0x60, 0xf4, 0x86, 0xe4, 0x28, 0x41, 0x2d, 0xc9,
>>

pub fn main() {
  gleeunit.main()
}

pub fn parse_reference_test() {
  let assert Ok(xid) = gxid.parse(reference_string)

  assert gxid.time(xid) == 1_300_816_219
  assert gxid.machine_id(xid) == 0x60f486
  assert gxid.pid(xid) == 0xe428
  assert gxid.counter(xid) == 4_271_561
  assert gxid.string(xid) == reference_string
  assert gxid.to_bit_array(xid) == reference_bits
}

pub fn from_bit_array_reference_test() {
  assert gxid.from_bit_array(reference_bits) == gxid.parse(reference_string)

  let assert Ok(xid) =
    gxid.from_bit_array(<<0, 0, 0, 0, 0xaa, 0xbb, 0xcc, 0xdd, 0xee, 0, 0, 1>>)
  assert gxid.machine_id(xid) == 0xaabbcc
  assert gxid.pid(xid) == 0xddee
  assert gxid.counter(xid) == 1
}

pub fn parse_rejects_invalid_test() {
  assert gxid.parse("invalid") == Error(Nil)
  assert gxid.parse("") == Error(Nil)
  // Too long, uppercase, and outside the 0-9a-v alphabet.
  assert gxid.parse(reference_string <> "0") == Error(Nil)
  assert gxid.parse("9M4E2MR0UI3E8A215N4G") == Error(Nil)
  assert gxid.parse("9m4e2mr0ui3e8a215n4w") == Error(Nil)
  // Non-zero padding bits: not the canonical form of any id.
  assert gxid.parse("c6e52g2mrqcjl44hf179") == Error(Nil)
}

pub fn from_bit_array_rejects_invalid_test() {
  assert gxid.from_bit_array(<<1, 2, 3>>) == Error(Nil)
  assert gxid.from_bit_array(<<reference_bits:bits, 0>>) == Error(Nil)
}

pub fn new_round_trips_test() {
  let xid = gxid.new()

  assert gxid.parse(gxid.string(xid)) == Ok(xid)
  assert gxid.from_bit_array(gxid.to_bit_array(xid)) == Ok(xid)
}

pub fn new_uses_seconds_test() {
  let now = system_time_seconds()
  let time = gxid.time(gxid.new())

  assert time >= now - 1 && time <= now + 1
}

pub fn new_increments_counter_test() {
  let a = gxid.new()
  let b = gxid.new()

  assert gxid.counter(b) == { gxid.counter(a) + 1 } % 0x1000000
  assert gxid.machine_id(a) == gxid.machine_id(b)
  assert gxid.pid(a) == gxid.pid(b)
}

pub fn compare_follows_time_then_counter_test() {
  let assert Ok(early) = gxid.from_bit_array(<<1:32, 0xffffff:24, 0:16, 9:24>>)
  let assert Ok(late) = gxid.from_bit_array(<<2:32, 0:24, 0:16, 0:24>>)
  let assert Ok(later) = gxid.from_bit_array(<<2:32, 0:24, 0:16, 1:24>>)

  assert list.sort([later, early, late], gxid.compare) == [early, late, later]
  assert gxid.compare(early, early) == order.Eq
}

pub fn deprecated_actor_still_generates_test() {
  let assert Ok(channel) = gxid.start()
  let xid = gxid.generate(channel)

  assert gxid.parse(gxid.string(xid)) == Ok(xid)
}

pub fn new_does_not_collide_test() {
  let ids =
    list.map(list.repeat(Nil, 100_000), fn(_) { gxid.string(gxid.new()) })

  assert set.size(set.from_list(ids)) == 100_000
}

pub fn new_does_not_collide_across_processes_test() {
  let subject = process.new_subject()
  let workers = 50
  let per_worker = 1000

  list.each(list.repeat(Nil, workers), fn(_) {
    process.spawn(fn() {
      let ids =
        list.map(list.repeat(Nil, per_worker), fn(_) { gxid.string(gxid.new()) })
      process.send(subject, ids)
    })
  })

  let ids =
    list.flat_map(list.repeat(Nil, workers), fn(_) {
      let assert Ok(ids) = process.receive(subject, 5000)
      ids
    })

  assert set.size(set.from_list(ids)) == workers * per_worker
}

@external(erlang, "os", "system_time")
fn do_system_time(unit: SecondUnit) -> Int

type SecondUnit {
  Second
}

fn system_time_seconds() -> Int {
  do_system_time(Second)
}
