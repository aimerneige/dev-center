#!/usr/bin/env bash

set -euo pipefail

IMAGE_NAME="${MY_CODE_SERVER_IMAGE:-docker-box/my-code-server:latest}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

BUILD_ARGS=()
if [[ -n "${APT_MIRROR:-}" ]]; then
    BUILD_ARGS+=(--build-arg "APT_MIRROR=${APT_MIRROR}")
fi

docker buildx build --load "${BUILD_ARGS[@]}" "$@" -t "$IMAGE_NAME" "$SCRIPT_DIR"
