import gleam/list
import gleam/string
import punycode

pub fn to_ascii(domain: String) -> Result(String, Nil) {
  do_to_ascii(string.split(domain, ".") |> list.map(string.lowercase), "")
}

pub fn from_ascii(domain: String) -> Result(String, Nil) {
  do_from_ascii(string.split(domain, "."), "")
}

fn do_to_ascii(labels: List(String), acc: String) -> Result(String, Nil) {
  case labels, acc {
    [], acc -> Ok(acc)
    [label, ..labels], "" ->
      case label_to_ascii(label) {
        Ok(label) -> do_to_ascii(labels, label)
        Error(_) -> Error(Nil)
      }
    [label, ..labels], acc ->
      case label_to_ascii(label) {
        Ok(label) -> do_to_ascii(labels, acc <> "." <> label)
        Error(_) -> Error(Nil)
      }
  }
}

fn label_to_ascii(label: String) -> Result(String, Nil) {
  case is_ascii(label) {
    True -> Ok(label)
    False -> {
      case punycode.to_ascii(label) {
        Ok(label) -> Ok("xn--" <> label)
        Error(_) -> Error(Nil)
      }
    }
  }
}

fn is_ascii(label: String) -> Bool {
  case
    string.to_utf_codepoints(label)
    |> list.find(fn(c) { string.utf_codepoint_to_int(c) >= 128 })
  {
    Error(_) -> True
    Ok(_) -> False
  }
}

fn do_from_ascii(labels: List(String), acc: String) -> Result(String, Nil) {
  case labels, acc {
    [], acc -> Ok(acc)
    [label, ..labels], "" -> {
      case label_from_ascii(label) {
        Ok(label) -> do_from_ascii(labels, label)
        Error(_) -> Error(Nil)
      }
    }
    [label, ..labels], acc -> {
      case label_from_ascii(label) {
        Ok(label) -> do_from_ascii(labels, acc <> "." <> label)
        Error(_) -> Error(Nil)
      }
    }
  }
}

fn label_from_ascii(label: String) -> Result(String, Nil) {
  case label {
    "xn--" <> label -> punycode.from_ascii(label)
    label -> Ok(label)
  }
}
