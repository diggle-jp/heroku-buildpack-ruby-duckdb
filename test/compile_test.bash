#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

build_dir="$tmp_dir/build"
cache_dir="$tmp_dir/cache"
env_dir="$tmp_dir/env"
zip_src_dir="$tmp_dir/zip-src"

mkdir -p "$build_dir" "$cache_dir" "$env_dir" "$zip_src_dir"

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

touch "$zip_src_dir/libduckdb.so"
touch "$zip_src_dir/duckdb.h"
touch "$zip_src_dir/duckdb.hpp"

(cd "$zip_src_dir" && zip -q "$cache_dir/libduckdb-linux-amd64-1.5.2.zip" libduckdb.so duckdb.h duckdb.hpp)

"$repo_dir/bin/detect" "$build_dir" >/dev/null
DUCKDB_ARCH=amd64 "$repo_dir/bin/compile" "$build_dir" "$cache_dir" "$env_dir" >/dev/null

test -f "$build_dir/vendor/duckdb/lib/libduckdb.so"
test -f "$build_dir/vendor/duckdb/include/duckdb.h"
test -f "$build_dir/vendor/duckdb/include/duckdb.hpp"
test -f "$build_dir/.profile.d/duckdb.sh"

grep -q "BUNDLE_BUILD__DUCKDB" "$repo_dir/export"
grep -q -- "--with-duckdb-include=$build_dir/vendor/duckdb/include" "$repo_dir/export"
grep -q -- "--with-duckdb-lib=$build_dir/vendor/duckdb/lib" "$repo_dir/export"

echo "ok"
