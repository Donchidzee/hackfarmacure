#!/bin/sh
# Checks each target in Swift 6, data races included, without building (never run xcodebuild).
# Usage: sh scripts/check.sh [app|reader|activity|filter|rules]   (no argument: all five)
set -eu
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
SDK=$(xcrun --sdk iphoneos --show-sdk-path)

# Each target compiles the folders it owns in FarmacoSicuro.xcodeproj.
check() {
  name=$1; shift
  echo "== $name"
  xcrun swiftc -emit-sil -wmo -o /dev/null -module-name "$name" -swift-version 6 -sdk "$SDK" \
    -target arm64-apple-ios26.0 \
    -enable-upcoming-feature MemberImportVisibility \
    -enable-upcoming-feature NonisolatedNonsendingByDefault \
    -enable-upcoming-feature InferIsolatedConformances \
    "$@" && echo "ok"
}

app() {
  # shellcheck disable=SC2046
  check FarmacoSicuro -default-isolation MainActor $(find FarmacoSicuro Rules Shared -name '*.swift')
}
reader() {
  # shellcheck disable=SC2046
  check ScreenReader -application-extension $(find ScreenReader Rules Shared -name '*.swift')
}

activity() {
  # shellcheck disable=SC2046
  check LiveActivity -application-extension -default-isolation MainActor $(find LiveActivity Shared -name '*.swift')
}

filter() {
  # shellcheck disable=SC2046
  check SiteFilter -application-extension $(find SiteFilter Shared -name '*.swift')
}

rules() {
  # shellcheck disable=SC2046
  check SiteRules -application-extension $(find SiteRules Shared -name '*.swift')
}

case "${1:-all}" in
  app) app ;;
  reader) reader ;;
  activity) activity ;;
  filter) filter ;;
  rules) rules ;;
  *) app; reader; activity; filter; rules ;;
esac
