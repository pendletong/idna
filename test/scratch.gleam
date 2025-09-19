import punycode

pub fn main() {
  // let r =
  //   "\u{0644}\u{064A}\u{0647}\u{0645}\u{0627}\u{0628}\u{062A}\u{0643}\u{0644}\u{0645}\u{0648}\u{0634}\u{0639}\u{0631}\u{0628}\u{064A}\u{061F}"
  // { punycode.from_ascii("egbpdaj6bu4bxfgehfvwxn") == Ok(r) } |> echo
  punycode.to_ascii(
    "\u{043F}\u{043E}\u{0447}\u{0435}\u{043C}\u{0443}\u{0436}\u{0435}\u{043E}\u{043D}\u{0438}\u{043D}\u{0435}\u{0433}\u{043E}\u{0432}\u{043E}\u{0440}\u{044F}\u{0442}\u{043F}\u{043E}\u{0440}\u{0443}\u{0441}\u{0441}\u{043A}\u{0438}",
  )
  |> echo
  // "b1abfaaepdrnnbgefbaDotcwatmq2g4l"
}
