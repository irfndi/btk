#!/bin/sh
set -eu

cd "$(dirname "$0")/.."
sh scripts/sync-version.sh --check
version="$(node -p 'require("./package.json").version')"
tag="v$version"
ref="refs/tags/$tag"

if git ls-remote --exit-code --refs origin "$ref" >/dev/null; then
    echo "$tag already exists on origin"
    exit 0
else
    status=$?
    if [ "$status" -ne 2 ]; then
        exit "$status"
    fi
fi

git tag -a "$tag" -m "btk $version"
git push origin "$ref"
echo "New tag: $tag"
