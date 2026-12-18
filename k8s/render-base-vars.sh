#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR=""
LOAD_LOCAL_ENV=false

for arg in "$@"; do
  case "$arg" in
    --local)
      LOAD_LOCAL_ENV=true
      ;;
    -*)
      echo "Unknown option: $arg" >&2
      exit 1
      ;;
    *)
      if [[ -n "$BASE_DIR" ]]; then
        echo "Only one base directory may be specified." >&2
        exit 1
      fi
      BASE_DIR="$arg"
      ;;
  esac
done

BASE_DIR="${BASE_DIR:-$SCRIPT_DIR/base}"

if [[ "$LOAD_LOCAL_ENV" == true ]]; then
  if [[ ! -f "$SCRIPT_DIR/.env" ]]; then
    echo "Local environment file not found: $SCRIPT_DIR/.env" >&2
    exit 1
  fi
  set -a
  source "$SCRIPT_DIR/.env"
  set +a
fi

if [[ ! -d "$BASE_DIR" ]]; then
  echo "Kubernetes base directory not found: $BASE_DIR" >&2
  exit 1
fi

python3 - "$BASE_DIR" <<'PY'
import os
import re
import sys
from pathlib import Path

base_dir = Path(sys.argv[1])
placeholder_pattern = re.compile(r"<([A-Z][A-Z0-9_]*)>")

yaml_files = sorted(base_dir.rglob("*.yaml"))
placeholders = set()

for yaml_file in yaml_files:
    text = yaml_file.read_text()
    for line in text.splitlines(keepends=True):
        if line.lstrip().startswith("#"):
            continue
        placeholders.update(placeholder_pattern.findall(line))

missing = sorted(name for name in placeholders if name not in os.environ)
if missing:
    print(
        "Missing environment variables: " + ", ".join(missing),
        file=sys.stderr,
    )
    sys.exit(1)

for yaml_file in yaml_files:
    text = yaml_file.read_text()
    rendered_lines = []
    for line in text.splitlines(keepends=True):
        if line.lstrip().startswith("#"):
            rendered_lines.append(line)
        else:
            rendered_lines.append(
                placeholder_pattern.sub(
                    lambda match: os.environ[match.group(1)],
                    line,
                )
            )
    rendered = "".join(rendered_lines)
    if rendered != text:
        yaml_file.write_text(rendered)

print(f"Rendered {len(placeholders)} variables in {len(yaml_files)} YAML files.")
PY
