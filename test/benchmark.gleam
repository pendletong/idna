import glidna/punycode
import glychee/benchmark
import glychee/configuration

@target(erlang)
pub fn main() {
  configuration.initialize()
  configuration.set_pair(configuration.Warmup, 2)
  configuration.set_pair(configuration.Parallel, 2)

  punycode_benchmark()
  // reg_name_benchmark()
  // ip_benchmark()
}

@target(erlang)
pub fn punycode_benchmark() {
  benchmark.run(
    [
      benchmark.Function("encode", fn(data: #(String, String)) {
        fn() {
          let _ = punycode.to_ascii(data.0)
          Nil
        }
      }),
      benchmark.Function("decode", fn(data: #(String, String)) {
        fn() {
          let _ = punycode.from_ascii(data.1)
          Nil
        }
      }),
    ],
    [
      benchmark.Data("simple", #("a", "a-")),
      benchmark.Data("no-ascii", #("😉", "n28h")),
      benchmark.Data("combo", #("MajiでKoiする5秒前", "MajiKoi5-783gue6qz075azm5e")),
    ],
  )
}
