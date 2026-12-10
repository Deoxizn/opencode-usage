#!/usr/bin/env bash
set -euo pipefail

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd "$repo_dir"

command -v jq >/dev/null 2>&1 || {
  echo "jq is required to validate the manifest" >&2
  exit 1
}

jq -e '
  .schemaVersion == 1
  and (.id | type == "string" and length > 0)
  and (.version | type == "string" and test("^[0-9]+\\.[0-9]+\\.[0-9]+$"))
  and (.kinds | type == "array" and index("bar-widget"))
  and (.entryPoints.barWidget | type == "string" and length > 0)
  and (.barWidget.schema | type == "array")
' manifest.json >/dev/null

entry=$(jq -r '.entryPoints.barWidget' manifest.json)
for file in "$entry" OpencodeMark.qml Model.js helpers/collector README.md LICENSE preview.png; do
  test -f "$file" || {
    echo "missing required file: $file" >&2
    exit 1
  }
done

# The collector is stdlib Python; a syntax error here would blank the
# per-model section on every machine. Compile without writing a .pyc.
if command -v python3 >/dev/null 2>&1; then
  python3 -c "compile(open('helpers/collector').read(), 'helpers/collector', 'exec')"
fi

# The full schema check needs an Omarchy install; CI only runs the checks above.
if command -v omarchy >/dev/null 2>&1; then
  omarchy plugin validate "$repo_dir"
fi

echo "ok"
