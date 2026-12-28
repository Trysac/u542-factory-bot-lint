# Observe factory behaviour in rolled-back transactions and read specs with Prism

Status: accepted (generated, pending human review)

## Context

The gem must report invalid factories, record cascades, slow factories, unused traits and static values in unique columns without changing factories and without leaving rows behind. FactoryBot internals change between versions, and text searches for trait names give false results in comments and strings.

## Decision

Each factory and each trait alone is created inside a savepoint transaction that is always rolled back. Cascades are counted from FactoryBot's run_factory notifications. Time is read from an injectable clock, called twice per factory. A static value in a unique column is detected by creating the factory twice and looking for a taken error on the factory's own model. Unused traits are found by walking the Prism syntax tree of files under spec/ and matching trait names; a non-literal trait argument turns findings into notes. Results are immutable and sorted so equal runs serialize to identical bytes.

## Consequences

The checks only use the public FactoryBot API and work on any Active Record model with SQLite as the tested engine. Each factory is created a few times, which costs time on large suites. Trait matching by name can hide an unused trait that shares a name with a used one. Active Record must be provided by the host application.
