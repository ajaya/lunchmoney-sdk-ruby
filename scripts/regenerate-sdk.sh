#!/usr/bin/env bash
set -euo pipefail

# Regenerate the SDK from the OpenAPI spec.
# Requires: openapi-generator (https://openapi-generator.tech), jq, ruby, rsync.
# Set OPENAPI_GENERATOR to use another command, such as the npm openapi-generator-cli.
#
# Usage:
#   ./scripts/regenerate-sdk.sh [path-to-spec]
#
# If no spec path is given, uses openapi/lunchmoney-v2.json

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SPEC_FILE="${1:-$REPO_ROOT/openapi/lunchmoney-v2.json}"
GEM_VERSION="$(sed -n "s/.*VERSION = '\([^']*\)'.*/\1/p" "$REPO_ROOT/lib/lunchmoney-sdk-ruby/version.rb")"

if [ ! -f "$SPEC_FILE" ]; then
  echo "ERROR: Spec file not found: $SPEC_FILE"
  exit 1
fi

echo "Regenerating SDK from: $SPEC_FILE"

# Strip "x-internal": true so the generator produces models for all schemas
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT
jq 'walk(if type == "object" then del(."x-internal") else . end)' "$SPEC_FILE" > "$WORK_DIR/stripped.json"

# Drop write-side string limits from response schemas: stored data can exceed them, and the
# generated setters would raise ArgumentError while parsing a list (see the script's header).
ruby "$SCRIPT_DIR/relax-response-constraints.rb" "$WORK_DIR/stripped.json" "$WORK_DIR/spec.json"

# Generate into a scratch directory and copy back only the generated code. Generating in place
# would overwrite hand-written files (configuration.rb, api_client.rb, gemspec, README, specs).
"${OPENAPI_GENERATOR:-openapi-generator}" generate \
  -i "$WORK_DIR/spec.json" \
  -g ruby \
  -o "$WORK_DIR/out" \
  --additional-properties=gemName=lunchmoney-sdk-ruby,moduleName=LunchMoney,gemVersion=$GEM_VERSION,library=httpx \
  --skip-validate-spec

GEN_LIB="$WORK_DIR/out/lib/lunchmoney-sdk-ruby"
rsync -a --delete "$GEN_LIB/models/" "$REPO_ROOT/lib/lunchmoney-sdk-ruby/models/"
rsync -a --delete "$GEN_LIB/api/" "$REPO_ROOT/lib/lunchmoney-sdk-ruby/api/"
rsync -a --exclude mcp.md "$WORK_DIR/out/docs/" "$REPO_ROOT/docs/"
cp "$WORK_DIR/out/.openapi-generator/VERSION" "$REPO_ROOT/.openapi-generator/VERSION"
if ! diff -q "$WORK_DIR/out/lib/lunchmoney-sdk-ruby.rb" "$REPO_ROOT/lib/lunchmoney-sdk-ruby.rb" >/dev/null; then
  echo "NOTE: lib/lunchmoney-sdk-ruby.rb differs from the generated one (new or removed models?)."
  echo "      Compare with: $WORK_DIR/out/lib/lunchmoney-sdk-ruby.rb (kept until this script exits)"
  diff "$WORK_DIR/out/lib/lunchmoney-sdk-ruby.rb" "$REPO_ROOT/lib/lunchmoney-sdk-ruby.rb" || true
fi

echo "SDK regenerated successfully."
echo "Review changes with: git diff"
