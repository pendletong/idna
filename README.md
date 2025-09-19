# idna

IDNA (RFC3490) and punycode (RFC3492) implementation for Gleam

[![Package Version](https://img.shields.io/hexpm/v/idna)](https://hex.pm/packages/idna)
[![Hex Docs](https://img.shields.io/badge/hex-docs-ffaff3)](https://hexdocs.pm/idna/)

```sh
gleam add idna@1
```
```gleam
import idna

pub fn main() -> Nil {
  idna.to_ascii("www.münchen.com")
  // -> Ok("www.xn--mnchen-3ya.com")
}
```

Further documentation can be found at <https://hexdocs.pm/idna>.

## Development

```sh
gleam run   # Run the project
gleam test  # Run the tests
```
