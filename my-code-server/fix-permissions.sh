#!/bin/sh
set -eu

for dir in /home/coder/.local/share/code-server /home/coder/.config/code-server; do
  if [ ! -w "$dir" ]; then
    sudo mkdir -p "$dir"
    sudo chown -R "$(id -u):$(id -g)" "$dir"
  fi
done
