#!/usr/bin/env sh
set -e
MIRROR=https://github.com/open-policy-agent/gatekeeper/releases/download
APP=gator
DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT INT TERM

fail() {
    echo "dl-checksums.sh: $*" >&2
    exit 1
}

# https://github.com/open-policy-agent/gatekeeper/releases/download/v3.11.0-beta.0/gator-v3.11.0-beta.0-linux-amd64.tar.gz

dl() {
    local ver="$1"
    local lchecksums="$2"
    local os="$3"
    local arch="$4"
    local archive_type="${5:-tar.gz}"
    local platform="${os}-${arch}"
    local file="${APP}-v${ver}-${platform}.${archive_type}"
    local url="$MIRROR/v$ver/$file"
    local sum
    # checksum file lists names as "./<file>"; match the exact basename
    sum=$(awk -v f="$file" '{ n = $2; sub(/^\*/, "", n); sub(/^.*\//, "", n); if (n == f) print $1 }' "$lchecksums")
    if ! printf '%s\n' "$sum" | grep -Eq '^[0-9a-f]{64}$'; then
        fail "no valid sha256 for $file in $MIRROR/v$ver/sha256sums.txt (got '$sum')"
    fi
    printf "    # %s\n" "$url"
    printf "    %s: sha256:%s\n" "$platform" "$sum"
}

dl_ver() {
    local ver="$1"
    # https://github.com/open-policy-agent/gatekeeper/releases/download/v3.11.0-beta.0/sha256sums.txt
    local url="${MIRROR}/v$ver/sha256sums.txt"
    local lchecksums="${DIR}/${APP}-v${ver}-sha256sums.txt"
    curl -fsSL --proto '=https' --tlsv1.2 -o "$lchecksums" "$url" \
        || fail "unable to download $url"

    printf "  # %s\n" "$url"
    printf "  '%s':\n" "$ver"

    dl "$ver" "$lchecksums" darwin amd64
    dl "$ver" "$lchecksums" darwin arm64
    dl "$ver" "$lchecksums" linux amd64
    dl "$ver" "$lchecksums" linux arm64
}

for v in "${@:-3.23.1}"; do
    dl_ver "$v"
done
