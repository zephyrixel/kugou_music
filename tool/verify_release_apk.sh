#!/usr/bin/env bash
set -euo pipefail

# Public certificate fingerprint, independently verified from the v1.0.0 APKs.
trusted='eb90924abe30e5edd7cb230a1887f1dc463cc8b446aca5b909e3dbcffa6e9efd'
if [[ "${1:-}" == --trusted-certificate ]]; then printf '%s\n' "$trusted"; exit; fi

verify_certificate() {
  : "${APKSIGNER:?missing APKSIGNER}"
  local file="$1" sig observed
  sig="$("$APKSIGNER" verify --print-certs "$file")" || return 1
  # SDK 37 lists certificates per signature scheme. The same certificate may
  # appear once per scheme, but different certificates must still fail closed.
  observed="$(awk '
    /^(Signer #[0-9]+ certificate|V[0-9]+(\.[0-9]+)? Signer( #[0-9]+)?: certificate) SHA-256 digest:/ {
      print tolower($NF)
    }' <<<"$sig" | sort -u)"
  if [[ "$observed" != "$trusted" ]]; then
    echo "Wrong or unreadable signing certificate for ${file##*/}; the expected signer is $trusted." >&2
    if [[ "$observed" =~ ^[0-9a-f]{64}$ ]]; then
      echo "Observed public certificate SHA-256: $observed" >&2
    fi
    return 1
  fi
}
if [[ "${1:-}" == --certificate ]]; then verify_certificate "${2:?APK}"; exit; fi

apk="${1:?new APK}"; previous="${2:?previous signed ARM64 APK}"; version="${3:?expected versionName}"
: "${AAPT2:?missing AAPT2}"
verify_certificate "$previous"
verify_certificate "$apk"

metadata() {
  "$AAPT2" dump badging "$1" |
    sed -nE "s/^package: name='([^']+)' versionCode='([^']+)' versionName='([^']+)'.*$/\1 \2 \3/p"
}
read -r prev_id prev_code _ <<<"$(metadata "$previous")"
read -r app_id app_code app_name <<<"$(metadata "$apk")"
if [[ "$app_id" != com.zephyrixel.kgmusic || "$prev_id" != "$app_id" || "$app_name" != "$version" ]]; then
  echo 'APK application ID or version name does not match this release.' >&2; exit 1
fi
if [[ ! "$app_code" =~ ^[0-9]{1,10}$ || ! "$prev_code" =~ ^[0-9]{1,10}$ ]] ||
   (( 10#$app_code <= 10#$prev_code || 10#$app_code <= 2008 )); then
  echo "Android versionCode $app_code must exceed the previous ARM64 APK ($prev_code, historical floor 2008)." >&2
  exit 1
fi

entries="$(zipinfo -1 "$apk")"
abis="$(awk -F/ '$1=="lib" && NF>=3 && $3!="" {print $2}' <<<"$entries" | sort -u)"
if [[ "$abis" != arm64-v8a ]]; then
  echo "Expected only arm64-v8a in the APK; found $abis." >&2; exit 1
fi
for lib in libapp.so libflutter.so libkugou_bridge.so; do
  grep -qxF "lib/arm64-v8a/$lib" <<<"$entries"
done
for notice in LICENSE NOTICE THIRD_PARTY_NOTICES.md THIRD_PARTY_RUST_NOTICES.txt; do
  grep -qxF "assets/flutter_assets/$notice" <<<"$entries"
done
printf 'Verified %s %s (versionCode %s > %s), ARM64 libraries, notices, and the existing signer.\n' \
  "$app_id" "$app_name" "$app_code" "$prev_code"
