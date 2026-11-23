#!/usr/bin/env bash
# Verify one package at its declared SDK floor, in an isolated copy so the
# other workspace member's higher floor does not hide the result.
#
# usage: tool/floor_check.sh core|adapter <flutter-sdk-root>
# example: tool/floor_check.sh core ~/fvm/versions/3.32.0
set -euo pipefail

usage() {
  echo "usage: $0 core|adapter <flutter-sdk-root>" >&2
  exit 2
}

[ "$#" -eq 2 ] || usage
MODE="$1"
SDK_ROOT="$2"
FLUTTER="$SDK_ROOT/bin/flutter"

case "$MODE" in
  core|adapter) ;;
  *) usage ;;
esac

if [ ! -x "$FLUTTER" ]; then
  echo "not a Flutter SDK root: $SDK_ROOT" >&2
  exit 2
fi

REPO_ROOT=$(cd "$(dirname "$0")/.." && pwd)
TMP=$(mktemp -d "${TMPDIR:-/tmp}/floor_check.XXXXXX")
trap 'rm -rf "$TMP"' EXIT
WORK="$TMP/repo"

echo "== Flutter under test"
"$FLUTTER" --version | head -n 2

rsync -a \
  --exclude '.git' --exclude 'build' --exclude 'coverage' \
  --exclude 'example' --exclude 'doc' \
  "$REPO_ROOT/" "$WORK/"

# The workspace resolves every member together, so remove it for a single
# package check. Core's floor would otherwise be hidden by the adapter.
python3 - "$WORK/pubspec.yaml" <<'PY'
import sys
p = sys.argv[1]
lines = [line for line in open(p) if not line.startswith('workspace:')]
open(p, 'w').writelines(lines)
PY

if [ "$MODE" = core ]; then
  rm -rf "$WORK/livekit"
else
  python3 - "$WORK/livekit/pubspec.yaml" <<'PY'
import re
import sys
p = sys.argv[1]
s = open(p).read()
s = s.replace('resolution: workspace\n', '')
s = s.replace('name: mi_virtual_background_kit_livekit\n',
              'name: mi_virtual_background_kit_livekit\npublish_to: none\n')
s = re.sub(r'  mi_virtual_background_kit: \^0\.2\.0\n',
           '  mi_virtual_background_kit:\n    path: ../\n', s)
open(p, 'w').write(s)
PY
fi

cd "$WORK" || exit 1
[ "$MODE" = core ] || cd livekit

echo "== $MODE: pub get"
"$FLUTTER" pub get
echo "== $MODE: analyze"
"$FLUTTER" analyze
echo "== $MODE: test"
"$FLUTTER" test

echo "== $MODE: floor check passed"
