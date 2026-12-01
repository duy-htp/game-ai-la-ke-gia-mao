#!/bin/sh
# Prepared only. Archive/export still requires approved signing and local Xcode config.
set -eu
cd "$(dirname "$0")/../.."
python3 tool/release/prepare.py config/production.local.json
test -f ios/Flutter/OAuth.local.xcconfig || { echo 'Missing private native OAuth configuration' >&2; exit 1; }
flutter build ipa --release --dart-define-from-file=config/production.local.json
