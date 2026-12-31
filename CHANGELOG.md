# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Fixed

- Remove the gemspec's `source_code_uri`, which duplicated `homepage_uri` and made `gem build` warn.

## [2.9.1] - 2026-12-30

### Added

- SECURITY.md (private vulnerability reporting), CONTRIBUTING.md, issue and pull request templates,
  and Dependabot for Bundler and GitHub Actions.
- Releases publish through RubyGems trusted publishing (OIDC) when a `v*` tag is pushed.

### Fixed

- Response models no longer reject stored data longer than the API's write limits. A single
  transaction whose `original_name` was over 140 characters made `get_all_transactions` raise
  `ArgumentError` for the whole batch. `scripts/relax-response-constraints.rb` now removes
  string length and pattern limits from every schema a response can contain, before generation.
  Write-only request models keep their limits. This fix was previously hand-applied in 6cd2adb and
  lost on the next regeneration; it is now part of `scripts/regenerate-sdk.sh`.

### Changed

- `scripts/regenerate-sdk.sh` generates into a temporary directory and copies back only models,
  APIs and docs, so regeneration no longer overwrites hand-written files. The API monitor workflow
  uses it instead of running the generator in place.
- Models and APIs regenerated with openapi-generator 7.28.0 (`require 'cgi/escape'` for Ruby 4.0).
- Ruby 4.0.10 for development and CI; dependencies updated, including `mcp` 1.15.
- The optional MCP server's HTTP mode runs on Puma 8 instead of WEBrick and rackup. Under WEBrick,
  a request rejected before its body was read (a foreign `Origin`) could get a TCP reset instead of 403.

### Added

- Optional `lunchmoney-mcp` executable with 16 read-only tools, structured responses, stdio and local Streamable HTTP transports.
- MCP 2026-07-28 and 2025-11-25 compatibility tests using the official Ruby SDK 1.10.0 and a local HTTP fixture API.

### Changed

- Use Ruby 4.0.9 and Bundler 4.0.24 for development and releases, while retaining Ruby 3.4 compatibility.
- Update HTTPX to 1.9.1 and lock development dependencies for reproducible builds.
- Update checkout and release actions and test Ruby 4.0.9 in CI.

## [2.9.0] - 2026-03-11

### Added

- Initial release tracking Lunch Money API spec v2.9.0
- Full API coverage: budgets, categories, manual accounts, Plaid accounts, recurring items, summary, tags, transactions (CRUD, bulk, files, groups, splits)
- Bearer token and cookie-based authentication support
