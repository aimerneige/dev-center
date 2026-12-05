#!/usr/bin/env bash

set -euo pipefail

IMAGE_NAME="${MY_CODE_SERVER_IMAGE:-registry.nahida.aqours.fan/docker-box/my-code-server:latest}"
GO_VERSION="${GO_VERSION:-1.27.4}"
DOTNET_CHANNEL="${DOTNET_CHANNEL:-10.0}"
DOTNET_SDK_VERSION="${DOTNET_SDK_VERSION:-}"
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
    case "$ARCH" in
        amd64) DOTNET_ARCH="x64" ;;
        arm64) DOTNET_ARCH="arm64" ;;
        *) echo "Unsupported architecture: $ARCH" >&2; exit 1 ;;
    esac

    GO_TAR="go${GO_VERSION}.linux-${ARCH}.tar.gz"
    download_if_missing \
        "https://go.dev/dl/${GO_TAR}" \
        "${CACHE_DIR}/${GO_TAR}"

    if [[ -z "$DOTNET_SDK_VERSION" ]]; then
        EXISTING_TAR="$(find "$CACHE_DIR" -maxdepth 1 -type f -name "dotnet-sdk-${DOTNET_CHANNEL}.*-linux-${DOTNET_ARCH}.tar.gz" | sort -V | tail -n 1 || true)"
        if [[ -n "$EXISTING_TAR" ]]; then
            echo "[cache] Using cached $(basename "$EXISTING_TAR")"
        else
            DOTNET_SDK_VERSION="$(curl -fsSL "https://builds.dotnet.microsoft.com/dotnet/Sdk/${DOTNET_CHANNEL}/latest.version" | tr -d '\r\n')"
        fi
    fi
    if [[ -n "$DOTNET_SDK_VERSION" ]]; then
        DOTNET_TAR="dotnet-sdk-${DOTNET_SDK_VERSION}-linux-${DOTNET_ARCH}.tar.gz"
        download_if_missing \
            "https://builds.dotnet.microsoft.com/dotnet/Sdk/${DOTNET_SDK_VERSION}/${DOTNET_TAR}" \
            "${CACHE_DIR}/${DOTNET_TAR}"
    fi
fi

BUILD_ARGS=(
    --build-arg "GO_VERSION=${GO_VERSION}"
    --build-arg "DOTNET_CHANNEL=${DOTNET_CHANNEL}"
)
if [[ -n "${DOTNET_SDK_VERSION}" ]]; then
    BUILD_ARGS+=(--build-arg "DOTNET_SDK_VERSION=${DOTNET_SDK_VERSION}")
fi
if [[ -n "${APT_MIRROR:-}" ]]; then
    BUILD_ARGS+=(--build-arg "APT_MIRROR=${APT_MIRROR}")
fi

docker buildx build --load "${BUILD_ARGS[@]}" "$@" -t "$IMAGE_NAME" "$SCRIPT_DIR"
