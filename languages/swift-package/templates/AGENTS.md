# Repokit integration

This Swift package is configured by repokit. Re-run
`repokit` to update managed files while they are still
owned by repokit.

Do not manually edit `.github/workflows/*.yml`, `.swiftlint_base.yml`,
`Tests/.swiftlint.yml`, or `cog.toml`. Put repository-specific SwiftLint rules
in `.swiftlint.yml`, which inherits the managed base configuration.

The package version is its Git tag. Let the release workflow create tags from
conventional commits (`fix:` for patch, `feat:` for minor).
