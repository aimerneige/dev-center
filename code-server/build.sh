#!/usr/bin/env bash

set -euo pipefail

IMAGE_NAME="${CODE_SERVER_IMAGE:-docker-box/code-server:latest}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

docker buildx build --load "$@" -t "$IMAGE_NAME" "$SCRIPT_DIR"
