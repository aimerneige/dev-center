#!/usr/bin/env bash

set -euo pipefail

IMAGE_NAME="${CODE_SERVER_IMAGE:-registry.nahida.aqours.fan/docker-box/code-server:latest}"
CODE_SERVER_VERSION="${CODE_SERVER_VERSION:-4.146.0}"
FIXUID_VERSION="${FIXUID_VERSION:-0.6.0}"
GITHUB_PROXY="${GITHUB_PROXY:-}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CACHE_DIR="${SCRIPT_DIR}/.cache"

detect_arch() {
    if [[ -n "${TARGETARCH:-}" ]]; then
        echo "$TARGETARCH"
        return
    fi
    case "$(uname -m)" in
        x86_64|amd64) echo "amd64" ;;
        aarch64|arm64) echo "arm64" ;;
        *) echo "Unsupported architecture: $(uname -m)" >&2; exit 1 ;;
    esac
}

download_if_missing() {
    local url="$1"
    local dest="$2"
    if [[ -f "$dest" ]]; then
        echo "[cache] Using cached $(basename "$dest")"
        return
    fi
    if ! command -v aria2c >/dev/null 2>&1; then
        echo "Error: aria2c is required for local cache download. Please install aria2 first." >&2
        exit 1
    fi
    echo "[cache] Downloading $(basename "$dest") with aria2c ..."
    aria2c \
        --continue=true \
        --max-connection-per-server=16 \
        --split=16 \
        --min-split-size=1M \
        --max-tries=5 \
        --retry-wait=2 \
        --allow-overwrite=true \
        --auto-file-renaming=false \
        --dir="$(dirname "$dest")" \
        --out="$(basename "$dest").part" \
        "$url"
    mv "${dest}.part" "$dest"
}

mkdir -p "$CACHE_DIR"

if [[ "${SKIP_LOCAL_CACHE:-0}" != "1" ]]; then
    ARCH="$(detect_arch)"
    FIXUID_TAR="fixuid-${FIXUID_VERSION}-linux-${ARCH}.tar.gz"
    CODE_SERVER_DEB="code-server_${CODE_SERVER_VERSION}_${ARCH}.deb"

    download_if_missing \
        "${GITHUB_PROXY}https://github.com/boxboat/fixuid/releases/download/v${FIXUID_VERSION}/${FIXUID_TAR}" \
        "${CACHE_DIR}/${FIXUID_TAR}"
    download_if_missing \
        "${GITHUB_PROXY}https://github.com/coder/code-server/releases/download/v${CODE_SERVER_VERSION}/${CODE_SERVER_DEB}" \
        "${CACHE_DIR}/${CODE_SERVER_DEB}"
fi

BUILD_ARGS=(
    --build-arg "CODE_SERVER_VERSION=${CODE_SERVER_VERSION}"
    --build-arg "FIXUID_VERSION=${FIXUID_VERSION}"
)
if [[ -n "${APT_MIRROR:-}" ]]; then
    BUILD_ARGS+=(--build-arg "APT_MIRROR=${APT_MIRROR}")
fi
if [[ -n "${GITHUB_PROXY}" ]]; then
    BUILD_ARGS+=(--build-arg "GITHUB_PROXY=${GITHUB_PROXY}")
fi

docker buildx build --load "${BUILD_ARGS[@]}" "$@" -t "$IMAGE_NAME" "$SCRIPT_DIR"
