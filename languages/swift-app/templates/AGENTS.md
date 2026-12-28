# Repokit integration

This Swift app is configured by repokit. Re-run `repokit`
to update managed files while they are still owned by repokit.

Do not manually edit `.github/workflows/*.yml`, the managed
`.swiftlint_base.yml`, test-target `.swiftlint.yml` files, or `cog.toml`.
Repository-specific SwiftLint rules belong in the app's `.swiftlint.yml`.

Do not manually change `MARKETING_VERSION` or create version tags. The release
workflow updates all targets and tags releases from conventional commits.
