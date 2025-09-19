import idna

pub fn main() {
  let _ = idna.to_ascii("Bücher.example") |> echo
  let _ = idna.from_ascii("xn--bcher-kva.example") |> echo
}
