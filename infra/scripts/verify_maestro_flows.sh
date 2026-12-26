#!/usr/bin/env bash
# Feature: Maestro flow files parse
# Scenario: Every .maestro YAML file is valid two-document Maestro YAML
#   Given the repo contains .maestro/**/*.yaml
#   When CI parses those files
#   Then each file has a header document and a command list

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

python3 - <<'PY'
from pathlib import Path
import sys

try:
    import yaml
except ImportError:
    sys.stderr.write("PyYAML is required to parse Maestro flows\n")
    sys.exit(1)

root = Path(".maestro")
files = sorted(root.rglob("*.yaml")) + sorted(root.rglob("*.yml"))
if not files:
    sys.stderr.write("No Maestro YAML files found under .maestro/\n")
    sys.exit(1)

for path in files:
    docs = list(yaml.safe_load_all(path.read_text()))
    if len(docs) != 2:
        sys.stderr.write(f"{path}: expected 2 YAML documents, found {len(docs)}\n")
        sys.exit(1)
    header, commands = docs
    if not isinstance(header, dict) or not ({"url", "appId"} & set(header)):
        sys.stderr.write(f"{path}: header must set url or appId\n")
        sys.exit(1)
    if not isinstance(commands, list) or not commands:
        sys.stderr.write(f"{path}: second document must be a non-empty command list\n")
        sys.exit(1)

print(f"maestro flows parse ok ({len(files)})")
PY
