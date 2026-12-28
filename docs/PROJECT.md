# Project record

## Objective

Checks FactoryBot factories for invalid records, unneeded database writes, slow factories, unused traits and cascades of associations. Each factory is built inside a transaction, measured, and reported with a suggested change. The gem never changes a factory.

## Scope

- In scope: the public API documented in [README.md](../README.md): `FactoryBotLint.run`, `Report`, `Problem`, `Config` and the Rake task `factory_bot:lint_plus`.
- In scope: the rules `invalid`, `cascade`, `slow`, `unused_trait` and `sequence`.
- Out of scope: changing factories, other factory libraries, and choosing build strategies in specs.

## Timeline

| Date | Event                                                 |
| ---- | ----------------------------------------------------- |
| 2026 | Repository created from the factory utility template. |

## Effort metrics

Values are filled in by the factory from measurements.

| Metric                  | Value               |
| ----------------------- | ------------------- |
| Tokens (input / output) | 720400 / 115486     |
| Hours (human)           | pending measurement |
| Cost (USD)              | 0.8870              |
