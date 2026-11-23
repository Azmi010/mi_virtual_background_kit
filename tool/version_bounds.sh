#!/usr/bin/env bash
# T25.2: verify both supported flutter_webrtc / livekit_client bound pairs.
#
# usage: tool/version_bounds.sh [device-id]
#
# Without a device: pub get + analyze + test for core and adapter, then an
# example APK build. With an Android device: also runs the LiveKit adapter
# integration test for each pair. Start the dev server first:
#   docker start t131-lk
#
# The pubspecs and example lock are restored on exit.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
device="${1:-}"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/version_bounds.XXXXXX")"
files=(pubspec.yaml livekit/pubspec.yaml example/pubspec.yaml example/pubspec.lock)

for f in "${files[@]}"; do
  mkdir -p "$tmp/$(dirname "$f")"
  cp "$repo_root/$f" "$tmp/$f"
done

restore_files() {
  for f in "${files[@]}"; do
    cp "$tmp/$f" "$repo_root/$f"
  done
}

restore() {
  restore_files
  rm -rf "$tmp"
  (cd "$repo_root" && flutter pub get >/dev/null 2>&1) || true
}
trap restore EXIT

pin() {
  python3 - "$repo_root" "$1" "$2" <<'PY'
import re
import sys

root, webrtc, livekit = sys.argv[1:4]
for rel in ('pubspec.yaml', 'livekit/pubspec.yaml', 'example/pubspec.yaml'):
    path = f'{root}/{rel}'
    text = open(path).read()
    text = re.sub(r'flutter_webrtc: \^1\.6\.2', f'flutter_webrtc: {webrtc}', text)
    text = re.sub(r'(?m)^  livekit_client: .*$',
                  f'  livekit_client: {livekit}', text)
    open(path, 'w').write(text)
PY
}

for pair in "1.6.2+hotfix.4 2.13.1" "1.6.3 2.13.2"; do
  set -- $pair
  webrtc="$1"
  livekit="$2"
  echo
  echo "===== flutter_webrtc $webrtc + livekit_client $livekit ====="
  restore_files
  pin "$webrtc" "$livekit"

  echo "--- core"
  (cd "$repo_root" && flutter pub get && flutter analyze && flutter test)

  echo "--- adapter"
  (cd "$repo_root/livekit" && flutter analyze && flutter test)

  echo "--- example build"
  # Stale GeneratedPluginRegistrant.java from a different pin breaks the build.
  (cd "$repo_root/example" && flutter clean && flutter pub get &&
    flutter build apk --debug)

  if [ -n "$device" ]; then
    echo "--- adapter integration test on $device"
    adb -s "$device" reverse tcp:7880 tcp:7880
    log="/tmp/t252_adapter_${webrtc}_${livekit}.log"
    (cd "$repo_root/example" &&
      flutter test integration_test/livekit_adapter_test.dart -d "$device") \
      2>&1 | tee "$log"
    echo "log: $log"
  fi
done

echo
echo "===== version bounds passed ====="
