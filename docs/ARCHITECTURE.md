# Architecture

`Trysac::FactoryBotLint` checks FactoryBot factories and returns a `Report`.

| Part | Role |
|---|---|
| `Config` | Immutable, validated options; every limit has a default. |
| `Runner` | Creates each factory (and each trait alone) inside a transaction that is always rolled back; builds the `Problem` list. |
| `Tracker` | Subscribes to FactoryBot's `factory_bot.run_factory` notifications to count records and draw the tree of names. |
| `TraitScanner`, `TraitUsage` | Prism visitor and aggregation over files under `spec_paths`, with file count and size limits. |
| `Problem`, `Report` | Immutable findings, sorted by factory, rule and text; JSON with fixed key order. |
| `RakeTask` | Defines `factory_bot:lint_plus`; prints the report and exits with 1 on errors. |

## Decisions

- Checks observe behaviour (creating records, a second create for uniqueness) instead of reading factory internals, so they follow FactoryBot's public API.
- Unused traits are matched by factory and trait name across all scanned files. A use with a parent or child factory also counts, because FactoryBot inherits traits.
- The clock is called exactly twice per factory, so tests can feed fixed readings.
- Active Record is provided by the host application and referenced at run time only; a missing one raises `EnvironmentError`.
