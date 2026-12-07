#!/usr/bin/env bash
set -euo pipefail
exec dart run tool/forgejo_pub_cli.dart publish "$@"
