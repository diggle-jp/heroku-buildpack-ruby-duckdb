# Heroku Buildpack for Ruby DuckDB

This repository is both a classic Heroku buildpack and a Cloud Native Buildpack.
It installs the DuckDB C library before the official Ruby buildpack runs. Ruby
applications that use the [`duckdb`](https://rubygems.org/gems/duckdb) gem need
`duckdb.h` and `libduckdb.so` during `bundle install`, and `libduckdb.so` again
at runtime.

## Classic buildpack

Use this on Cedar-generation apps. Add this buildpack immediately before the
official Ruby buildpack:

```bash
heroku buildpacks:add <buildpack-git-url> --index 1
heroku buildpacks:add heroku/ruby --index 2
```

The buildpack writes the Bundler native extension flags for the next buildpack,
so you normally do not need to set `BUNDLE_BUILD__DUCKDB` yourself.

At runtime, the classic buildpack writes `.profile.d/duckdb.sh` so
`libduckdb.so` can be found under `$HOME/vendor/duckdb/lib`.

## Cloud Native Buildpack

Fir-generation apps, and Cedar apps on the `cnb` stack, cannot use the classic
buildpack. Point `project.toml` at a published `.cnb` package, before
`heroku/ruby`. Cedar apps that still use classic buildpacks keep the git URL
and do not need these packages.

Published packages are GitHub Release assets:

```text
https://github.com/diggle-jp/heroku-buildpack-ruby-duckdb/releases/download/v0.1.0/ruby-duckdb-linux-amd64.cnb
https://github.com/diggle-jp/heroku-buildpack-ruby-duckdb/releases/download/v0.1.0/ruby-duckdb-linux-arm64.cnb
```

```toml
[_]
schema-version = "0.2"

[[io.buildpacks.group]]
id = "diggle-jp/ruby-duckdb"
uri = "https://github.com/diggle-jp/heroku-buildpack-ruby-duckdb/releases/download/v0.1.0/ruby-duckdb-linux-amd64.cnb"

[[io.buildpacks.group]]
id = "heroku/ruby"

[[io.buildpacks.group]]
id = "heroku/procfile"
```

To publish a new package, use a clean checkout so the archive does not include
`.git`. With more than one target, `pack` writes one file per architecture,
such as `ruby-duckdb-linux-amd64.cnb`.

```bash
pack buildpack package ruby-duckdb.cnb --config ./package.toml --format file
```

Create a GitHub Release for a new tag, attach the `.cnb` files as assets, then
update each app's `project.toml` `uri` to the new tag and file name. Keep the
tag in `buildpack.toml` `version` aligned with the release tag without the
leading `v`.

The CNB stores the library in a launch layer. The lifecycle adds that layer's
`lib` directory to `LD_LIBRARY_PATH`, so the app does not use `.profile.d`.
During the build, the CNB sets `BUNDLE_BUILD__DUCKDB` for the Ruby buildpack.

CNB builds do not receive Heroku config vars unless the app enables build-time
config vars. The DuckDB version is read from `Gemfile.lock`.

## Version Selection

By default, the buildpack installs DuckDB `1.5.2`.

If `Gemfile.lock` contains the `duckdb` gem, the buildpack uses the first three
components of the gem version as the DuckDB version. For example, `duckdb`
`1.5.2.1` installs DuckDB `1.5.2`.

The classic buildpack can override the version with a Heroku config var:

```bash
heroku config:set DUCKDB_VERSION=1.5.2
```

The buildpack downloads the official DuckDB Linux C package from GitHub:

```text
https://github.com/duckdb/duckdb/releases/download/v$DUCKDB_VERSION/libduckdb-linux-$DUCKDB_ARCH.zip
```

`DUCKDB_ARCH` is auto-detected as `amd64` or `arm64` on the classic buildpack,
and can be overridden if needed. The CNB uses `CNB_TARGET_ARCH`.

Downloads time out after 300 seconds by default. Override this with
`DUCKDB_DOWNLOAD_TIMEOUT` if your build environment needs a different limit.

## Optional Checksum

For stricter supply-chain verification, set `DUCKDB_SHA256` to the expected
SHA-256 digest of the downloaded ZIP archive. On the classic buildpack this is a
config var. On a CNB it is available only when the build can see that variable.

```bash
heroku config:set DUCKDB_SHA256=<sha256>
```

## Tests

```bash
test/compile_test.bash
test/cnb_test.bash
```

The CNB test downloads the DuckDB archive for the version in its fixture
`Gemfile.lock`.
