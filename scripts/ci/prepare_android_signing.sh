#!/usr/bin/env bash
set -euo pipefail

if [[ "${GITHUB_ACTIONS:-}" != "true" ]]; then
  echo "Android signing secrets may only be materialized on a GitHub Actions runner." >&2
  exit 1
fi

app="${1:?client or pro is required}"
case "$app" in
  client)
    keystore_base64="${EREA_CLIENT_ANDROID_KEYSTORE_BASE64:-}"
    store_password="${EREA_CLIENT_ANDROID_STORE_PASSWORD:-}"
    key_alias="${EREA_CLIENT_ANDROID_KEY_ALIAS:-}"
    key_password="${EREA_CLIENT_ANDROID_KEY_PASSWORD:-}"
    ;;
  pro)
    keystore_base64="${EREA_PRO_ANDROID_KEYSTORE_BASE64:-}"
    store_password="${EREA_PRO_ANDROID_STORE_PASSWORD:-}"
    key_alias="${EREA_PRO_ANDROID_KEY_ALIAS:-}"
    key_password="${EREA_PRO_ANDROID_KEY_PASSWORD:-}"
    ;;
  *) echo "Expected app to be client or pro." >&2; exit 2 ;;
esac

if [[ -z "$keystore_base64" || -z "$store_password" || -z "$key_alias" || -z "$key_password" ]]; then
  echo "Android signing secrets are incomplete for eREA ${app}." >&2
  exit 1
fi

keystore_path="$RUNNER_TEMP/erea-${app}-upload.jks"
printf '%s' "$keystore_base64" | base64 --decode > "$keystore_path"
chmod 600 "$keystore_path"
test -s "$keystore_path"

properties_path="apps/erea_${app}/android/key.properties"
{
  printf 'storeFile=%s\n' "$keystore_path"
  printf 'storePassword=%s\n' "$store_password"
  printf 'keyAlias=%s\n' "$key_alias"
  printf 'keyPassword=%s\n' "$key_password"
} > "$properties_path"
chmod 600 "$properties_path"
