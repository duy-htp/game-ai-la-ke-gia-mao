#!/bin/sh
set -eu

project_dir=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
source_file=${1:-"$project_dir/config/production.local.json"}
output_file="$project_dir/ios/Flutter/OAuth.local.xcconfig"

reversed_client_id=$(jq -er '.GOOGLE_IOS_REVERSED_CLIENT_ID | select(type == "string" and length > 0)' "$source_file")

case "$reversed_client_id" in
  com.googleusercontent.apps.*) ;;
  *) echo "Invalid GOOGLE_IOS_REVERSED_CLIENT_ID" >&2; exit 1 ;;
esac

umask 077
printf 'GOOGLE_IOS_REVERSED_CLIENT_ID = %s\n' "$reversed_client_id" > "$output_file"
echo "Prepared ignored iOS OAuth configuration."
