import glidna

pub fn main() {
  let _ = glidna.to_ascii("Bücher.example") |> echo
  let _ = glidna.from_ascii("xn--bcher-kva.example") |> echo
}
