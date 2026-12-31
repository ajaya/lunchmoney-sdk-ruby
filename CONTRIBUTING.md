# Contributing

Thanks for helping improve `lunchmoney-sdk-ruby`, the Ruby SDK for the Lunch Money API v2.

## Setup

1. Install the Ruby version in `.ruby-version` or `mise.toml` (`mise install` does it).
2. `bundle install`
3. `bundle exec rspec`. Tests make no real HTTP requests, so no API token is needed.

## Pull requests

- Open an issue first for anything larger than a small fix, so we can agree on the approach.
- Add or update tests for every behaviour change, and keep the suite green.
- Add a line to `CHANGELOG.md` under **Unreleased**.
- Write commit subjects in the imperative, describing the effect (`Fix ...`, `Add ...`).

By contributing you agree that your work is released under the [MIT License](LICENSE).
