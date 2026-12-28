# Testing

## Running

```sh
bundle exec rspec        # specs
ruby scripts/check.rb    # the check script that runs the suite and the gates
```

## What the specs cover

- Invalid factories and single traits used alone, with the message of the failing validation, and the check going on with the other factories.
- Cascade counting of records, the `max_records` limit and the tree of factory names.
- Timing with an injected clock: a slow factory is reported with its duration against `slow_ms`.
- Rollback: the row count is zero after a check, also when a factory raises.
- Unused traits from the Prism syntax tree, and the `possible` note for dynamic uses.
- Uniqueness conflicts caused by static values (`use a sequence`).
- The Rake task `factory_bot:lint_plus`, started as a separate process.
- `Report#to_json` ordering and identical output for identical inputs with a fixed clock.
- Real FactoryBot and Active Record with in-memory SQLite, using eight fixture factories (four correct, four wrong).

No network is used and no specs depend on the wall clock or on run order.

## Layout

Specs live in `spec/`, and their names follow the library files they cover. Fixtures go in `spec/fixtures/`, read with `File.join(__dir__, "fixtures", ...)` relative to the spec.
