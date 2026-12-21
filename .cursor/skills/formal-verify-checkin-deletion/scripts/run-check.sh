#!/bin/bash
# Model-check CheckInStore deletion and iCloud merge with pinned TLC.
set -euo pipefail

ROOT="$(cd "$(dirname -- "$0")/../../../.." && pwd)"
SKILL_DIR="$(cd "$(dirname -- "$0")/.." && pwd)"
CACHE_DIR="${TIDE_FORMAL_CACHE:-$SKILL_DIR/.cache}"
TLA_VERSION="v1.8.0"
TLA_URL="https://github.com/tlaplus/tlaplus/releases/download/${TLA_VERSION}/tla2tools.jar"
TLA_SHA256="b6cd3c359d6b9f5ee8af6699fb8e0e87606cbbff644954fbe79fd8f4b68da6f7"
JRE_VERSION="21.0.13.1+2"
SPEC="$SKILL_DIR/tla/CheckInDeletion.tla"
CFG="$SKILL_DIR/tla/CheckInDeletion.cfg"
SYNC_COMMIT="a15238369e7db597ddecff0069d5c2a6a58cbc15"

mkdir -p "$CACHE_DIR"

sha256_of() {
    shasum -a 256 "$1" | awk '{print $1}'
}

java_works() {
    local bin="$1"
    "$bin" -version >/dev/null 2>&1
}

find_java() {
    if [[ -n "${JAVA_HOME:-}" && -x "$JAVA_HOME/bin/java" ]] && java_works "$JAVA_HOME/bin/java"; then
        echo "$JAVA_HOME/bin/java"
        return
    fi
    if command -v java >/dev/null 2>&1 && java_works "$(command -v java)"; then
        command -v java
        return
    fi
    local bundled="$CACHE_DIR/jdk-${JRE_VERSION}-jre/Contents/Home/bin/java"
    if [[ -x "$bundled" ]] && java_works "$bundled"; then
        echo "$bundled"
        return
    fi
    return 1
}

install_jre() {
    local os arch url sha dest archive
    os="$(uname -s)"
    arch="$(uname -m)"
    dest="$CACHE_DIR/jdk-${JRE_VERSION}-jre"
    archive="$CACHE_DIR/temurin-jre.tar.gz"
    if [[ "$os" == Darwin && "$arch" == arm64 ]]; then
        url="https://api.adoptium.net/v3/binary/version/jdk-21.0.13.1%2B2/mac/aarch64/jre/hotspot/normal/eclipse"
        sha="848feb1906c7de79de4f8391636042193fbd46eff86e26299506c4656f62c260"
    elif [[ "$os" == Darwin && "$arch" == x86_64 ]]; then
        url="https://api.adoptium.net/v3/binary/version/jdk-21.0.13.1%2B2/mac/x64/jre/hotspot/normal/eclipse"
        sha=""
    elif [[ "$os" == Linux && "$arch" == x86_64 ]]; then
        url="https://api.adoptium.net/v3/binary/version/jdk-21.0.13.1%2B2/linux/x64/jre/hotspot/normal/eclipse"
        sha=""
    elif [[ "$os" == Linux && "$arch" == aarch64 ]]; then
        url="https://api.adoptium.net/v3/binary/version/jdk-21.0.13.1%2B2/linux/aarch64/jre/hotspot/normal/eclipse"
        sha=""
    else
        echo "No Java 11+ runtime found, and this script has no pinned JRE for $os $arch." >&2
        echo "Install a Java 11+ runtime and rerun." >&2
        exit 1
    fi
    echo "Downloading Temurin JRE ${JRE_VERSION} for $os $arch"
    curl -fL --retry 4 --retry-delay 4 -o "$archive" "$url"
    if [[ -n "$sha" ]]; then
        local got
        got="$(sha256_of "$archive")"
        if [[ "$got" != "$sha" ]]; then
            echo "JRE checksum mismatch: got $got expected $sha" >&2
            exit 1
        fi
    fi
    rm -rf "$dest"
    tar -xzf "$archive" -C "$CACHE_DIR"
    rm -f "$archive"
}

install_tla() {
    local jar="$CACHE_DIR/tla2tools.jar"
    if [[ -f "$jar" && "$(sha256_of "$jar")" == "$TLA_SHA256" ]]; then
        return
    fi
    echo "Downloading tla2tools.jar ${TLA_VERSION}"
    curl -fL --retry 4 --retry-delay 4 -o "$jar" "$TLA_URL"
    local got
    got="$(sha256_of "$jar")"
    if [[ "$got" != "$TLA_SHA256" ]]; then
        echo "tla2tools.jar checksum mismatch: got $got expected $TLA_SHA256" >&2
        rm -f "$jar"
        exit 1
    fi
}

JAVA_BIN="$(find_java || true)"
if [[ -z "$JAVA_BIN" ]]; then
    install_jre
    JAVA_BIN="$(find_java)"
fi
install_tla

echo "Java: $JAVA_BIN"
"$JAVA_BIN" -version
echo "TLC: tla2tools.jar ${TLA_VERSION}"
echo "Sync commit recorded in the skill: ${SYNC_COMMIT}"
echo "Covered code last confirmed at that commit; if those files changed, update the model before trusting a pass."
echo

WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/tide-checkin-deletion.XXXXXX")"
cleanup() { rm -rf "$WORKDIR"; }
trap cleanup EXIT
cp "$SPEC" "$CFG" "$WORKDIR/"

set +e
(
    cd "$WORKDIR"
    "$JAVA_BIN" -XX:+UseParallelGC -jar "$CACHE_DIR/tla2tools.jar" \
        -deadlock -workers auto \
        CheckInDeletion.tla -config CheckInDeletion.cfg
)
status=$?
set -e

echo
echo "Read every TLC result with /statechart before deciding whether a failure is a bug or a modeling error."
exit "$status"
