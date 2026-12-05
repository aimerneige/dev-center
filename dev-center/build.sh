#!/usr/bin/env bash

set -euo pipefail

IMAGE_NAME="${DEV_CENTER_IMAGE:-registry.nahida.aqours.fan/docker-box/dev-center:latest}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

BUILD_ARGS=()
if [[ -n "${BASE_IMAGE:-}" ]]; then
    BUILD_ARGS+=(--build-arg "BASE_IMAGE=${BASE_IMAGE}")
fi
if [[ -n "${NPM_REGISTRY:-}" ]]; then
    BUILD_ARGS+=(--build-arg "NPM_REGISTRY=${NPM_REGISTRY}")
fi

docker buildx build --load "${BUILD_ARGS[@]}" "$@" -t "$IMAGE_NAME" "$SCRIPT_DIR"
