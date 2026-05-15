# Heroku Buildpack for Ruby DuckDB

This is a classic Heroku buildpack that installs the DuckDB C library before
the official Ruby buildpack runs. It is intended for Ruby applications that use
the [`duckdb`](https://rubygems.org/gems/duckdb) gem, whose native extension
needs `duckdb.h` and `libduckdb.so` during `bundle install`.

## Usage

Add this buildpack immediately before the official Ruby buildpack:

```bash
heroku buildpacks:add <buildpack-git-url> --index 1
heroku buildpacks:add heroku/ruby --index 2
```

The buildpack writes the Bundler native extension flags for the next buildpack,
so you normally do not need to set `BUNDLE_BUILD__DUCKDB` yourself.

## Version Selection

By default, the buildpack installs DuckDB `1.5.2`.

If `Gemfile.lock` contains the `duckdb` gem, the buildpack uses the first three
components of the gem version as the DuckDB version. For example, `duckdb`
`1.5.2.1` installs DuckDB `1.5.2`.

You can override the version with a Heroku config var:

```bash
heroku config:set DUCKDB_VERSION=1.5.2
```

The buildpack downloads the official DuckDB Linux C package from GitHub:

```text
https://github.com/duckdb/duckdb/releases/download/v$DUCKDB_VERSION/libduckdb-linux-$DUCKDB_ARCH.zip
```

`DUCKDB_ARCH` is auto-detected as `amd64` or `arm64`, and can be overridden if
needed.

Downloads time out after 300 seconds by default. Override this with
`DUCKDB_DOWNLOAD_TIMEOUT` if your build environment needs a different limit.

## Optional Checksum

For stricter supply-chain verification, set `DUCKDB_SHA256` to the expected
SHA-256 digest of the downloaded ZIP archive:

```bash
heroku config:set DUCKDB_SHA256=<sha256>
```

## Runtime

At build time, the buildpack exports:

```bash
BUNDLE_BUILD__DUCKDB="--with-duckdb-include=... --with-duckdb-lib=..."
CPATH=...
LIBRARY_PATH=...
LD_LIBRARY_PATH=...
```

At runtime, it writes `.profile.d/duckdb.sh` so `libduckdb.so` can be found
under `$HOME/vendor/duckdb/lib`.

## Platform

This buildpack targets Heroku classic buildpacks on Cedar-generation apps. Heroku
Fir-generation apps use Cloud Native Buildpacks and would need a separate CNB
implementation.
