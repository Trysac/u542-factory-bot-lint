# factory-bot-lint

Checks FactoryBot factories for invalid records, unneeded database writes, slow factories, unused traits and cascades of associations.

A test suite gets slow because of factories: one that creates twelve rows to test a name, others that no longer pass validation. This gem builds each factory in a transaction, measures it and says what to change. It never changes a factory.

Tested with Active Record on SQLite only.

## Installation

The package is not published yet; install it from the repository:

```ruby
gem "u542-factory-bot-lint", git: "https://github.com/Trysac/u542-factory-bot-lint"
```

Active Record is not a dependency of the gem: your application provides it. A missing Active Record raises `Trysac::FactoryBotLint::EnvironmentError`.

## Usage

```ruby
require "active_record"; require "sqlite3"
require "factory_bot"; require "trysac/factory_bot_lint"
ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define { create_table(:users) { |t| t.string :email } }
class User < ActiveRecord::Base; validates :email, presence: true; end
FactoryBot.define { factory(:user) { email { nil } } }
report = Trysac::FactoryBotLint.run
puts report
exit(1) unless report.ok?
```

This prints `invalid user: Email can't be blank` and exits with 1.

## Rules

| Rule | Message | Meaning |
|---|---|---|
| `invalid` | `invalid user: Email can't be blank`, `invalid user+admin: ...` | The factory, or one of its traits used alone, does not create a valid record. Checking goes on with the other factories. |
| `cascade` | `cascade comment: 4 records` | One create writes more than `max_records` (default 10) records; the tree of factory names is shown. |
| `slow` | `slow invoice: 300 ms` | One create takes longer than `slow_ms` (default 100). `cascade` and `slow` measure the factory without its traits. The clock is replaceable with `clock:`, a callable returning seconds. |
| `unused_trait` | `unused trait user.archived app path spec/factories/users.rb:7` | No Ruby file under `spec_paths` uses the trait. Found from the syntax tree (Prism), not from a text search. A dynamic use such as `create(:user, trait_name)` turns the finding into a note starting with `possible`. A trait counts as used when a file uses it with its own factory (also through an alias or an `association`), or with a parent or child of that factory. |
| `sequence` | `use a sequence: user.email` | A static value in a column with a uniqueness validation: the second record fails. Uniqueness enforced only by a database index is not reported. |

Every record is rolled back, also when a factory raises. Notes do not fail a run; errors do.

`Report#to_json` is ordered by factory and rule; with a fixed clock two runs give identical bytes.

## Rake task

```ruby
# Rakefile
require "trysac/factory_bot_lint"
Trysac::FactoryBotLint::RakeTask.new(max_records: 5)
```

`rake factory_bot:lint_plus` prints the report and ends with code 1 when there are problems.

## Public API

- `Trysac::FactoryBotLint.run(**options)` returns a `Report`.
- `Report` exposes `ok?`, the list of `Problem` values and `to_json`.
- `Problem` is an immutable finding with a rule and a message.
- `Config` holds the validated options.
- `Trysac::FactoryBotLint::RakeTask` defines the `factory_bot:lint_plus` task.

Options: `max_records`, `slow_ms`, `clock`, `spec_paths` (default `["spec"]`), `only` (factory names), `root`, `rules`, `max_file_bytes` and `max_files`.

Errors: invalid options raise `Trysac::FactoryBotLint::ConfigError`; oversized scans raise `LimitError`; a missing Active Record raises `EnvironmentError`. All errors inherit `Trysac::FactoryBotLint::Error` and carry a stable `code`.

## Out of scope

The gem does not change factories, does not support other factory libraries, and does not judge which build strategy a spec should use.

## How to verify

```sh
bundle install
bundle exec rspec
ruby scripts/check.rb
```

The specs use the real FactoryBot and Active Record with in-memory SQLite, with eight fixture factories (four correct, four wrong); no network is used.

See [docs/SECURITY.md](docs/SECURITY.md) for the threat model and limits.

## License

MIT.
