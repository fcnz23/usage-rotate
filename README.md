# usage-rotate

Monthly rotation for token usage logs. The entry point is `bin/usage-rotate`; it reads a YAML-compatible JSON config, compresses matching logs into monthly archives, and prunes archives older than the retention window. The implementation is plain bash and uses `gzip` and `find` only.

## Quick start

```sh
git clone https://github.com/fcnz23/usage-rotate.git
cd usage-rotate
bin/usage-rotate --log-dir var/log/usage --archive-dir var/archive/usage --month 2024-06
```

The default config lives at `config/usage-rotate.yml`. Because the file is also valid JSON, it can be inspected with `python3 -m json.tool config/usage-rotate.yml`.

## Flags

| Flag | Default | Meaning |
| --- | --- | --- |
| `--config PATH` | `config/usage-rotate.yml` | Configuration file. |
| `--log-dir PATH` | config `log_dir` | Source directory. |
| `--archive-dir PATH` | config `archive_dir` | Destination directory. |
| `--pattern GLOB` | config `pattern` | Source filename pattern. |
| `--month YYYY-MM` | current UTC month | Archive label and filename prefix. |
| `--keep N` | config `retention_months` | Archive retention in months. |
| `--gzip-level N` | config `gzip_level` | Compression level 1..9. |
| `--dry-run` | off | Print planned work without changes. |
| `--verbose` | off | Log each archive operation. |

Configuration keys mirror the flags: `log_dir`, `archive_dir`, `pattern`, `retention_months`, and `gzip_level`.

## Example

Input tree:

```
var/log/usage/usage-2024-05.log
var/log/usage/usage-2024-06.log
```

Command:

```sh
bin/usage-rotate --log-dir var/log/usage --archive-dir var/archive/usage --month 2024-06 --keep 6
```

Output:

```
processed 2 file(s) for 2024-06
```

Archive tree:

```
var/archive/usage/2024-06-usage-2024-05.log.gz
var/archive/usage/2024-06-usage-2024-06.log.gz
```

## Exit codes

| Code | Meaning |
| --- | --- |
| `0` | Success. |
| `1` | Usage, configuration, or filesystem error. |

## Tests

```sh
tests/run-tests.sh
```

The tests create temporary log trees, check archive names, verify source removal, and cover dry-run and retention validation.
