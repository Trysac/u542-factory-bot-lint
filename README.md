# factory-bot-lint

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![CI](https://github.com/Trysac/u542-factory-bot-lint/actions/workflows/ci.yml/badge.svg)](https://github.com/Trysac/u542-factory-bot-lint/actions/workflows/ci.yml)

Checks FactoryBot factories: invalid ones, unneeded database writes, slow factories, unused traits and cascades of associations

## Problem

Describe in two or three sentences the concrete problem this utility solves, who hits it, and what
they do today without it. Replace this paragraph when the first real feature lands.

## Install

```ruby
# Gemfile
gem "u542-factory-bot-lint"
```

Until it is published on RubyGems, point the Gemfile at a release tag:
`gem "u542-factory-bot-lint", git: "https://github.com/Trysac/u542-factory-bot-lint", tag: "v0.1.0"`. Requires Ruby 4.0 or newer. No
dependencies outside the Ruby standard library.

## Usage

```ruby
require "trysac/factory_bot_lint"

# normalize trims surrounding whitespace and lower-cases the text.
Trysac::FactoryBotLint::Text.normalize("  Hello World ") # => "hello world"

# Blank input is rejected explicitly instead of returning an empty string.
Trysac::FactoryBotLint::Text.normalize("   ") # raises Trysac::FactoryBotLint::BlankInputError ("input is blank")
```

## Documentation

- [Architecture](docs/ARCHITECTURE.md) and [decisions](docs/decisions/)
- [Testing](docs/TESTING.md) and [security](docs/SECURITY.md)
- [Project record](docs/PROJECT.md) and [stack](docs/STACK.md)
- [Changelog](CHANGELOG.md) and [contributing guide](CONTRIBUTING.md)

## How to verify

Run `make ci` from the repository root. It runs the same gate as the factory and CI, and it must pass before a pull request.

## License

[MIT](LICENSE) (c) 2026 Miguel Gomez
