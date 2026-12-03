#!/usr/bin/env bash
# PATCH PRE-CHECK (03-12-2026, asked: "pratek weli mi 30 minutes wat bghu nahi shakat") – before the long build of patch.yml:
# can the code of this branch go to the phones as a PATCH of the release it is meant for?
# A patch carries only Dart code. Shorebird refuses it – after the whole build, 17 to 30 minutes later – when a FILE of the app
# differs from the release: the native folders, an asset, a font, a package's version, or the app's icon font (it holds only the
# icons the code names, so one NEW `Icons.x` changes that file – the patch of 03-12-2026 was refused for exactly that; the Play
# Store's app of 3.176.0 for its native and asset changes). This says so in seconds.
#   bash tool/patch_precheck.sh <release>      <release>: the tag or commit the release was built from (e.g. v3.184.0-261)
# Exit 0: nothing found that a patch cannot carry (Shorebird still has the last word). Exit 1: named below – it needs a new
# release (release.yml / beta.yml / play.yml), or the change is taken out. Reads only; changes nothing.
set -u
BASE="${1:-}"
[ -n "$BASE" ] || { echo "::error::patch_precheck: give the release's tag or commit."; exit 2; }
git cat-file -e "$BASE^{commit}" 2>/dev/null || { echo "::error::patch_precheck: \"$BASE\" is not here – fetch it first."; exit 2; }
bad=0
# 1. files a patch cannot carry (pubspec.yaml: every line but the version's)
files=$(git diff --name-only "$BASE" HEAD -- android ios assets fonts shorebird.yaml pubspec.lock 2>/dev/null)
if ! diff -q <(git show "$BASE:pubspec.yaml" | grep -v '^version:') <(grep -v '^version:' pubspec.yaml) >/dev/null 2>&1; then files="$files"$'\n'"pubspec.yaml (more than its version line)"; fi
files=$(printf '%s\n' "$files" | sed '/^$/d')
if [ -n "$files" ]; then
  bad=1; n=$(printf '%s\n' "$files" | wc -l)
  echo "::error title=Not a patch – $n file(s) of the app differ from the release::$(printf '%s\n' "$files" | head -40 | awk 'BEGIN{ORS="%0A"}{print}')"
fi
# 2. icons the release does not have (they change the icon font, a file of the app)
icons() { git grep -hoE '\b(Cupertino)?Icons\.[a-z_0-9]+' "$1" -- lib 2>/dev/null | sort -u; }
new=$(comm -13 <(icons "$BASE") <(icons HEAD))
if [ -n "$new" ]; then
  bad=1
  echo "::error title=Not a patch – new icon(s) change the app's icon font::$(printf '%s\n' "$new" | head -40 | awk 'BEGIN{ORS="%0A"}{print}')%0AUse an icon the app already draws, or make a new release."
fi
if [ $bad -eq 0 ]; then echo "::notice::Pre-check against $BASE: no file of the app and no new icon – the patch can be built."; fi
exit $bad
