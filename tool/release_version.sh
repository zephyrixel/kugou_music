#!/usr/bin/env bash
set -euo pipefail

tag="${1:?usage: release_version.sh EXISTING_TAG [FALLBACK_BUILD]}"
fallback="${2:-}"
number='(0|[1-9][0-9]{0,4})'
if [[ ! "$tag" =~ ^v${number}\.${number}\.${number}(-rc\.([1-9][0-9]{0,4}))?(\+([1-9][0-9]{0,4}))?$ ]]; then
  echo 'Release tag must be vMAJOR.MINOR.PATCH or vMAJOR.MINOR.PATCH[-rc.N]+BUILD (no leading zeros).' >&2
  exit 1
fi
major="${BASH_REMATCH[1]}"
minor="${BASH_REMATCH[2]}"
patch="${BASH_REMATCH[3]}"
rc="${BASH_REMATCH[5]}"
explicit_build="${BASH_REMATCH[7]}"
if [[ -n "$rc" && -z "$explicit_build" ]]; then
  echo 'Release candidates require an explicit +BUILD.' >&2
  exit 1
fi
build="${explicit_build:-$fallback}"
prerelease=false
if [[ -n "$rc" ]]; then prerelease=true; fi
if [[ ! "$build" =~ ^[1-9][0-9]{0,4}$ ]]; then
  echo 'The Android/Windows build number must be positive, preferably supplied as +BUILD.' >&2
  exit 1
fi
for component in "$major" "$minor" "$patch" "$build"; do
  if (( component > 65535 )); then
    echo 'Every version component must be at most 65535.' >&2
    exit 1
  fi
done
printf 'build_name=%s.%s.%s\nbuild_number=%s\nrelease_tag=%s\nprerelease=%s\n' "$major" "$minor" "$patch" "$build" "$tag" "$prerelease"
