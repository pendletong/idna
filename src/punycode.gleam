import gleam/int
import gleam/list
import gleam/order.{Eq, Gt, Lt}
import gleam/result
import gleam/string

const base = 36

const tmin = 1

const tmax = 26

const skew = 38

const damp = 700

const initial_bias = 72

const initial_n = 128

type EncodeState {
  EncodeState(n: Int, delta: Int, bias: Int, h: Int, b: Int, max_h: Int)
}

type DecodeState {
  DecodeState(n: Int, delta: Int, bias: Int, i: Int, k: Int, w: Int, max_h: Int)
}

const encode_default = EncodeState(initial_n, 0, initial_bias, 0, 0, 0)

const decode_default = DecodeState(initial_n, 0, initial_bias, 0, 0, 0, 0)

/// Encodes the passed unicode string to a valid punycode ascii string
///
/// ## Examples
///
/// ```gleam
/// to_ascii("münchen")
/// // -> Ok("mnchen-3ya")
///
/// to_ascii("😉")
/// // -> Ok("n28h")
/// ```
pub fn to_ascii(domain: String) -> Result(String, Nil) {
  let assert Ok(delimiter) = string.utf_codepoint(0x2d)

  let input = string.to_utf_codepoints(domain)
  let output =
    input
    |> list.filter(fn(c) { string.utf_codepoint_to_int(c) < 128 })
    |> list.reverse
  use output <- result.try(case output {
    [] ->
      do_encode(
        input,
        [],
        EncodeState(..encode_default, max_h: list.length(input)),
      )
    _ -> {
      let l = list.length(output)
      do_encode(
        input,
        [delimiter, ..output],
        EncodeState(..encode_default, h: l, b: l, max_h: list.length(input)),
      )
    }
  })
  list.reverse(output) |> string.from_utf_codepoints |> Ok
}

/// Takes a punycode encoding ascii string and returns the
/// decoded unicode string or Error if the punycode is badly formed
///
/// ## Examples
///
/// ```gleam
/// from_ascii("mnchen-3ya")
/// // -> Ok("münchen")
///
/// from_ascii("n28h")
/// // -> Ok("😉")
/// ```
pub fn from_ascii(domain: String) -> Result(String, Nil) {
  let assert Ok(delimiter) = string.utf_codepoint(45)
  let codepoints = string.to_utf_codepoints(domain)
  let #(head, tail) =
    do_split_delimiter(list.reverse(codepoints), delimiter, [])
  do_decode_loop(
    tail,
    head,
    DecodeState(..decode_default, max_h: list.length(head)),
  )
}

fn do_encode(
  input: List(UtfCodepoint),
  output: List(UtfCodepoint),
  state: EncodeState,
) {
  case input {
    [] -> Ok(output)
    _ if state.h >= state.max_h -> Ok(output)
    _ -> {
      let assert Ok(m) =
        list.filter(input, fn(c) { string.utf_codepoint_to_int(c) >= state.n })
        |> list.max(fn(c1, c2) {
          int.compare(
            string.utf_codepoint_to_int(c1),
            string.utf_codepoint_to_int(c2),
          )
          |> order.negate
        })

      let m = string.utf_codepoint_to_int(m)
      let delta = state.delta + { m - state.n } * { state.h + 1 }

      use #(output2, state2) <- result.try(do_encode_foreach(
        input,
        output,
        EncodeState(..state, delta:, n: m),
      ))
      do_encode(
        input,
        output2,
        EncodeState(..state2, delta: state2.delta + 1, n: state2.n + 1),
      )
    }
  }
}

fn do_encode_foreach(
  input: List(UtfCodepoint),
  output: List(UtfCodepoint),
  state: EncodeState,
) -> Result(#(List(UtfCodepoint), EncodeState), Nil) {
  case input {
    [] -> Ok(#(output, state))
    [c, ..tail] -> {
      case int.compare(string.utf_codepoint_to_int(c), state.n) {
        Lt ->
          do_encode_foreach(
            tail,
            output,
            EncodeState(..state, delta: state.delta + 1),
          )
        Eq -> {
          use #(output, q) <- result.try(do_encode_loop(
            output,
            base,
            state.delta,
            state.bias,
          ))
          use digit <- result.try(encode_digit(q))
          let bias = adapt(state.delta, state.h + 1, state.h == state.b)
          do_encode_foreach(
            tail,
            [digit, ..output],
            EncodeState(..state, delta: 0, h: state.h + 1, bias:),
          )
        }
        Gt -> do_encode_foreach(tail, output, state)
      }
    }
  }
}

fn do_encode_loop(
  output: List(UtfCodepoint),
  k: Int,
  q: Int,
  bias: Int,
) -> Result(#(List(UtfCodepoint), Int), Nil) {
  let t = case k <= bias {
    True -> tmin
    False -> {
      case k >= { bias + tmax } {
        True -> tmax
        False -> k - bias
      }
    }
  }
  case q < t {
    True -> Ok(#(output, q))
    False -> {
      let base_minus_t = base - t
      let q_minus_t = q - t
      let new_q = q_minus_t / base_minus_t
      let rem = q_minus_t % base_minus_t
      use digit <- result.try(encode_digit(t + rem))
      do_encode_loop([digit, ..output], k + base, new_q, bias)
    }
  }
}

fn encode_digit(i: Int) -> Result(UtfCodepoint, Nil) {
  case i < 26 {
    True -> {
      string.utf_codepoint(i + 97)
    }
    False -> {
      string.utf_codepoint(i + 22)
    }
  }
}

fn do_split_delimiter(input: List(UtfCodepoint), delimiter: UtfCodepoint, acc) {
  case input {
    [] -> #([], acc)
    [head, ..rest] if head == delimiter -> #(list.reverse(rest), acc)
    [head, ..rest] -> do_split_delimiter(rest, delimiter, [head, ..acc])
  }
}

//   case string.split_once(string.reverse(input), "-") {
//     Error(_) -> #("", input)
//     Ok(#(head, tail)) -> #(string.reverse(tail), string.reverse(head))
//   }
// }

fn do_decode_loop(
  input: List(UtfCodepoint),
  output: List(UtfCodepoint),
  state: DecodeState,
) -> Result(String, Nil) {
  case input {
    [] -> Ok(string.from_utf_codepoints(output))
    input -> {
      use #(input2, state2) <- result.try(do_decode_innerloop(
        input,
        DecodeState(..state, k: base, w: 1),
      ))
      let x = 1 + state.max_h
      let i3 = state2.i % x
      let n2 = state.n + { state2.i / x }
      use n2c <- result.try(string.utf_codepoint(n2))
      let #(head, tail) = output |> list.split(i3)
      do_decode_loop(
        input2,
        list.append(head, [n2c, ..tail]),
        DecodeState(
          ..state,
          n: n2,
          i: i3 + 1,
          bias: adapt(state2.i - state.i, x, state.i == 0),
          max_h: x,
        ),
      )
    }
  }
}

fn do_decode_innerloop(
  input: List(UtfCodepoint),
  state: DecodeState,
) -> Result(#(List(UtfCodepoint), DecodeState), Nil) {
  case input {
    [c, ..rest] -> {
      let d = decode_digit(string.utf_codepoint_to_int(c))
      let i2 = state.i + d * state.w
      let t = threshold(state.k, state.bias)
      case d < t {
        True -> Ok(#(rest, DecodeState(..state, i: i2)))
        False -> {
          do_decode_innerloop(
            rest,
            DecodeState(
              ..state,
              i: i2,
              k: state.k + base,
              w: state.w * { base - t },
            ),
          )
        }
      }
    }
    [] -> Error(Nil)
  }
}

fn threshold(k: Int, bias: Int) -> Int {
  case k <= { bias + tmin } {
    True -> tmin
    False -> {
      case k >= { bias + tmax } {
        True -> tmax
        False -> k - bias
      }
    }
  }
}

fn decode_digit(n: Int) -> Int {
  case n >= 48 && n <= 57 {
    True -> n - 22
    False -> n - 97
  }
}

fn adapt(delta: Int, num_points: Int, initial: Bool) -> Int {
  let delta = case initial {
    True -> delta / damp
    False -> int.bitwise_shift_right(delta, 1)
  }

  let delta = delta + { delta / num_points }
  let k = 0
  let #(delta, k) = adapt_loop(delta, k)
  k + { { { base - tmin + 1 } * delta } / { delta + skew } }
}

fn adapt_loop(delta: Int, k: Int) -> #(Int, Int) {
  case delta > int.bitwise_shift_right({ base - tmin } * tmax, 1) {
    True -> {
      adapt_loop(delta / { base - tmin }, k + base)
    }
    False -> #(delta, k)
  }
}
