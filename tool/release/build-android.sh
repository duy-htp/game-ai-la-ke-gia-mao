#!/bin/sh
# Prepared only. Executes a release build when explicitly invoked in M20.
set -eu
cd "$(dirname "$0")/../.."
python3 tool/release/prepare.py config/production.local.json
: "${ORG_GRADLE_PROJECT_ADMOB_ANDROID_APP_ID:?Set approved native App ID through private environment}"
test -f android/key.properties || { echo 'Missing private signing properties' >&2; exit 1; }
flutter build appbundle --release --dart-define-from-file=config/production.local.json
