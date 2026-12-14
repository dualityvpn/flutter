#!/bin/sh
# Adds the files of the current directory to the GitHub Release of the tag $TAG in $REPO.
#
# Releases of this repository are immutable once published: no file can be added afterwards. The
# Android and the Windows workflow each add their files for the same tag, so the release is kept a
# draft until it holds both an .apk and a .zip, and then published. The two jobs share a
# concurrency group, so they never run this at the same time.
set -eu

notes="Android APK and Windows zip of $TAG, with their SHA-256 files. The same files are on the CDN."

# The release of the tag, drafts included (looking a release up by its tag skips drafts).
release_id() {
    gh api "repos/$REPO/releases?per_page=100" --jq "[.[] | select(.tag_name == \"$TAG\")][0].id // empty"
}

id="$(release_id)"
if [ -z "$id" ]; then
    # The id comes from the answer: a new draft is not in the release list right away.
    id="$(gh api "repos/$REPO/releases" -f tag_name="$TAG" -f name="Duality VPN $TAG" -f body="$notes" \
        -F draft=true --jq .id)"
fi
if [ "$(gh api "repos/$REPO/releases/$id" --jq .draft)" != "true" ]; then
    echo "error: the release of $TAG is already published; a published release takes no more files" >&2
    exit 1
fi

for file in ./*; do
    name="$(basename "$file")"
    gh api -X POST "https://uploads.github.com/repos/$REPO/releases/$id/assets?name=$name" \
        -H "Content-Type: application/octet-stream" --input "$file" --silent
    echo "added $name"
done

assets="$(gh api "repos/$REPO/releases/$id/assets" --jq '.[].name')"
if echo "$assets" | grep -q '\.apk$' && echo "$assets" | grep -q '\.zip$'; then
    gh api -X PATCH "repos/$REPO/releases/$id" -F draft=false -f make_latest=true --silent
    echo "published the release of $TAG"
else
    echo "the release of $TAG stays a draft until the other platform adds its files"
fi
