#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

build_dir="$tmp_dir/build"
platform_dir="$tmp_dir/platform"
plan_path="$tmp_dir/plan.toml"
layers_dir="$tmp_dir/layers"
empty_dir="$tmp_dir/empty"

mkdir -p "$build_dir" "$platform_dir" "$layers_dir" "$empty_dir"

cat > "$build_dir/Gemfile" <<'EOF'
source "https://rubygems.org"
gem "duckdb"
EOF

cat > "$build_dir/Gemfile.lock" <<'EOF'
GEM
  remote: https://rubygems.org/
  specs:
    duckdb (1.5.2.1)

PLATFORMS
  ruby

DEPENDENCIES
  duckdb
EOF

touch "$plan_path"

"$repo_dir/bin/detect" "$build_dir" >/dev/null

(
  cd "$build_dir"
  CNB_BUILDPACK_DIR="$repo_dir" CNB_BUILD_PLAN_PATH="$plan_path" \
    "$repo_dir/bin/detect" "$platform_dir" "$plan_path" >/dev/null
)

set +e
(
  cd "$empty_dir"
  CNB_BUILDPACK_DIR="$repo_dir" CNB_BUILD_PLAN_PATH="$plan_path" \
    "$repo_dir/bin/detect" "$platform_dir" "$plan_path" >/dev/null 2>&1
)
detect_status=$?
set -e
[[ "$detect_status" -eq 100 ]]

(
  cd "$build_dir"
  CNB_LAYERS_DIR="$layers_dir" CNB_TARGET_ARCH=amd64 "$repo_dir/bin/build" >/dev/null
)

test -f "$layers_dir/duckdb/lib/libduckdb.so"
test -f "$layers_dir/duckdb/include/duckdb.h"
test -f "$layers_dir/duckdb.toml"
grep -q 'launch = true' "$layers_dir/duckdb.toml"
grep -q -- "--with-duckdb-include=$layers_dir/duckdb/include" "$layers_dir/duckdb/env.build/BUNDLE_BUILD__DUCKDB"
grep -q -- "--with-duckdb-lib=$layers_dir/duckdb/lib" "$layers_dir/duckdb/env.build/BUNDLE_BUILD__DUCKDB"
grep -q '1.5.2 amd64' "$layers_dir/duckdb/stamp"

(
  cd "$build_dir"
  CNB_LAYERS_DIR="$layers_dir" CNB_TARGET_ARCH=amd64 "$repo_dir/bin/build" >/dev/null
)

echo "ok"
