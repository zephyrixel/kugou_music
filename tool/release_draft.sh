#!/usr/bin/env bash
set -euo pipefail

# Call only in the validated tag workflow. Verify the target before editing
# metadata or uploading to the draft; REST digest is checked before publication.
: "${GH_REPO:?missing GH_REPO}" "${RELEASE_TAG:?missing RELEASE_TAG}" "${TARGET_COMMIT:?missing TARGET_COMMIT}" "${PRERELEASE:?missing PRERELEASE}"
endpoint="repos/$GH_REPO/releases"
ref="refs/tags/$RELEASE_TAG"
refs="$(git ls-remote "https://github.com/$GH_REPO.git" "$ref" "$ref^{}")"
actual="$(awk -v ref="$ref" '$2==ref {direct=$1} $2==ref"^{}" {peeled=$1} END {print (peeled?peeled:direct)}' <<<"$refs")"
if [[ "$actual" != "$TARGET_COMMIT" ]]; then
  echo 'The remote release tag does not resolve to the validated commit.' >&2
  exit 1
fi

find_release_id() {
  gh api --paginate -X GET "$endpoint" -f per_page=100 |
    jq -s -r --arg tag "$RELEASE_TAG" '
      [.[][] | select(.tag_name == $tag)] |
      if length == 0 then empty elif length == 1 then .[0].id
      else error("More than one release uses this tag") end'
}

read_draft() {
  : "${RELEASE_ID:?missing RELEASE_ID}"
  local release delay
  for delay in 0.5 1 2; do
    if release="$(gh api "$endpoint/$RELEASE_ID" 2>/dev/null)"; then break; fi
    sleep "$delay"
  done
  if [[ -z "$release" ]]; then release="$(gh api "$endpoint/$RELEASE_ID")"; fi
  if ! jq -e --arg id "$RELEASE_ID" --arg tag "$RELEASE_TAG" --argjson prerelease "$PRERELEASE" '
      (.id|tostring) == $id and .tag_name == $tag and .draft == true and .prerelease == $prerelease
    ' <<<"$release" >/dev/null; then
    echo 'The matching release is not a draft. Refusing to overwrite published or different assets.' >&2
    return 1
  fi
  printf '%s\n' "$release"
}

case "${1:-}" in
  find) find_release_id;;
  prepare)
    RELEASE_ID="$(find_release_id)"
    if [[ -z "$RELEASE_ID" ]]; then
      # A just-created draft can be absent from the list for a while. Its
      # creation response contains the authoritative ID; do not re-list.
      RELEASE_ID="$(gh api --method POST "$endpoint" \
        -f tag_name="$RELEASE_TAG" -f target_commitish="$TARGET_COMMIT" \
        -f name="KGMusic $RELEASE_TAG" -F draft=true -F prerelease="$PRERELEASE" \
        -F generate_release_notes=true --jq .id)"
    fi
    read_draft >/dev/null
    printf '%s\n' "$RELEASE_ID"
    ;;
  check|complete)
    release="$(read_draft)"
    if [[ "$1" == complete ]]; then
      : "${ANDROID_SHA256:?missing ANDROID_SHA256}" "${WINDOWS_SHA256:?missing WINDOWS_SHA256}"
      if ! jq -e --arg android "KGMusic-${RELEASE_TAG}-android-arm64-v8a.apk" \
          --arg windows "KGMusic-${RELEASE_TAG}-windows-x64.zip" \
          --arg a "sha256:$ANDROID_SHA256" --arg w "sha256:$WINDOWS_SHA256" '
          .assets as $assets |
          ($assets | map(.name) | sort) == ([$android,$windows] | sort) and
          all($assets[]; .state == "uploaded" and .size > 0 and
            ((.name == $android and .digest == $a) or (.name == $windows and .digest == $w)))
        ' <<<"$release" >/dev/null; then
        echo 'Expected exactly the two uploaded, nonempty APK/ZIP assets with matching SHA-256. The release stays a draft.' >&2
        exit 1
      fi
    fi
    ;;
  *) echo 'Usage: release_draft.sh find|prepare|check|complete' >&2; exit 2;;
esac
