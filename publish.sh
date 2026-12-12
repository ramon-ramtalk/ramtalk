#!/bin/bash
# Publishes the newest releases/<version>/ (release.json, notes.md, feed.json): download the APK,
# check SHA-256 and size, make the GitHub Release, check the published file, then copy the signed feed to feed.json.
set -euo pipefail
D=$(ls -d releases/*/ | sort -V | tail -n 1); R=${D}release.json
j() { jq -r "$1" "$R"; }
TAG=$(j .tag); NAME=$(j .name); FILE=$(j .file); SHA=$(j .sha256)
A=$RUNNER_TEMP/$FILE
curl -fL --retry 3 -A Ramtalk -o "$A" "$(j .sourceUrl)"
echo "$SHA  $A" | sha256sum -c -
test "$(stat -c %s "$A")" = "$(j .size)"
if gh release view "$TAG" >/dev/null 2>&1; then
  gh release upload "$TAG" "$A" --clobber
else
  gh release create "$TAG" "$A" --title "$NAME" --notes-file ${D}notes.md --latest
fi
sleep 5
curl -fL --retry 5 -o $RUNNER_TEMP/c.apk "https://github.com/$GITHUB_REPOSITORY/releases/download/$TAG/$FILE"
echo "$SHA  $RUNNER_TEMP/c.apk" | sha256sum -c -
if [ -s ${D}feed.json ]; then
  cp ${D}feed.json feed.json
  git config user.name "github-actions[bot]"
  git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
  git add feed.json
  git diff --cached --quiet || git commit -m "Update feed: $NAME"
  git push
fi
