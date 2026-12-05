#!/usr/bin/env bash

set -euo pipefail

IMAGE_NAME="${DEV_CENTER_LITE_IMAGE:-registry.nahida.aqours.fan/dev-center-lite:latest}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

BUILD_ARGS=()
if [[ -n "${BASE_IMAGE:-}" ]]; then
    BUILD_ARGS+=(--build-arg "BASE_IMAGE=${BASE_IMAGE}")
fi
if [[ -n "${APT_MIRROR:-}" ]]; then
    BUILD_ARGS+=(--build-arg "APT_MIRROR=${APT_MIRROR}")
fi
if [[ -n "${NODE_VERSION:-}" ]]; then
    BUILD_ARGS+=(--build-arg "NODE_VERSION=${NODE_VERSION}")
fi

docker buildx build --load "${BUILD_ARGS[@]}" "$@" -t "$IMAGE_NAME" "$SCRIPT_DIR"
