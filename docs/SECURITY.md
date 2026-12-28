# Security notes

## Threat model

The gem `u542-factory-bot-lint` is a library with no network access. It runs the factories of the host application inside rolled-back transactions and reads Ruby files under `spec_paths` to find trait uses.

Defended:

- Scanned files are parsed with Prism and are never evaluated.
- Scans are bounded: `max_file_bytes` and `max_files` raise `LimitError` when exceeded.
- Options are validated; invalid values raise `ConfigError` with a stable `code`.
- Every record created during a check is rolled back, also when a factory raises.
- No network use and no shell commands are built from data.

Not defended:

- Factories and the models they create are arbitrary Ruby code from the host application and run with its privileges. Only run the gem on factories you trust.
- Rollback covers database writes only. Side effects outside the database (files, mail, external API calls in callbacks) are not undone.
- Dynamic trait names cannot be resolved statically; such uses are reported as notes, not as proof of use.
- The gem does not check the integrity of its dependencies; the host application controls them through its lock file.

## Reporting

Report a vulnerability privately to the repository maintainer rather than in a public issue.
