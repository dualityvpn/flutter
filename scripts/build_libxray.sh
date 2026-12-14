#!/bin/sh
# Builds the tunnel library: the Go package in android/xray/libxray-src (xray-core and
# tun2socks behind one API) bound for Android with gomobile.
#
#   scripts/build_libxray.sh        (or `make libxray`)
#
# Output: android/xray/libXray/libxray.aar, the path Gradle reads. The file is not committed.
# It replaces the pinned build that deps/fetch.sh puts there; the next fetch (Gradle runs it
# before every build) restores the pinned one unless the libxray.aar sha256 in deps/downloads.lock is
# changed to that of the new file.
#
# Needs Go, gomobile and gobind on PATH, and an Android SDK with the NDK (ANDROID_HOME or
# ANDROID_NDK_HOME, or the SDK in its default directory). The Go modules are the versions in go.mod, checked against go.sum; the
# first build downloads them. The build takes several minutes.
#
# No -javapkg: the Kotlin code imports the Go package `libXray` as `libXray.LibXray`, which is
# the Java package gomobile derives from the Go package name.

set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SOURCE="$ROOT/android/xray/libxray-src"
OUTPUT="$ROOT/android/xray/libXray/libxray.aar"
ANDROID_API=21

if ! command -v go >/dev/null 2>&1; then
    echo "error: go is not on PATH. Install Go (https://go.dev/dl/); go.mod names the version." >&2
    exit 1
fi

# gomobile and gobind are installed at the golang.org/x/mobile version of go.mod, so the tools
# and the bind package compiled into the library match.
MOBILE_VERSION="$(awk '$1 == "golang.org/x/mobile" { print $2 }' "$SOURCE/go.mod")"

missing=""
for tool in gomobile gobind; do
    command -v "$tool" >/dev/null 2>&1 || missing="$missing $tool"
done
if [ -n "$missing" ]; then
    echo "error: not on PATH:$missing. Install with:" >&2
    for tool in $missing; do
        echo "    go install golang.org/x/mobile/cmd/$tool@$MOBILE_VERSION" >&2
    done
    echo "and add $(go env GOPATH)/bin to PATH." >&2
    exit 1
fi

# gomobile reads ANDROID_HOME, then the default SDK directory of the platform, then ANDROID_NDK_HOME.
if [ -z "${ANDROID_HOME:-}" ] && [ -z "${ANDROID_NDK_HOME:-}" ] \
    && [ ! -d "$HOME/Library/Android/sdk" ] && [ ! -d "$HOME/Android/Sdk" ]; then
    echo "error: no Android SDK found. Set ANDROID_HOME to an Android SDK with the NDK installed, or ANDROID_NDK_HOME to the NDK." >&2
    exit 1
fi

mkdir -p "$(dirname "$OUTPUT")"
cd "$SOURCE"
gomobile bind -v -target=android -androidapi="$ANDROID_API" -o "$OUTPUT" .

echo "built: $OUTPUT"
