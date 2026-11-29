#!/bin/sh
set -eu

if [ "${CONFIGURATION:-}" != "Release" ]; then
  exit 0
fi

if ! printf '%s\n' "${ADMOB_IOS_APP_ID:-}" \
  | grep -Eq '^ca-app-pub-[0-9]+~[0-9]+$'; then
  echo "error: Release requires ADMOB_IOS_APP_ID with a production AdMob App ID (ca-app-pub-…~…)." >&2
  exit 1
fi

if [ "${ADMOB_IOS_APP_ID}" = "ca-app-pub-3940256099942544~1458002511" ]; then
  echo "error: Release must not use the official Google iOS test App ID." >&2
  exit 1
fi
