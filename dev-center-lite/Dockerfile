# syntax=docker/dockerfile:1
ARG BASE_IMAGE=registry.nahida.aqours.fan/code-server-base:latest
FROM ${BASE_IMAGE}

ARG DEBIAN_FRONTEND=noninteractive
ARG APT_MIRROR=""
ARG NODE_VERSION=lts/*

USER root

# Optionally override Ubuntu APT mirror via build-arg (supports both ubuntu and ubuntu-ports)
RUN if [ -n "$APT_MIRROR" ] && [ -f /etc/apt/sources.list.d/ubuntu.sources ]; then \
        MIRROR_BASE="${APT_MIRROR%/}"; \
        MIRROR_BASE="${MIRROR_BASE%/ubuntu-ports}"; \
        MIRROR_BASE="${MIRROR_BASE%/ubuntu}"; \
        sed -i -E \
            "s|^URIs: https?://[^/]+/(ubuntu(-ports)?)|URIs: ${MIRROR_BASE}/\1|g" \
            /etc/apt/sources.list.d/ubuntu.sources; \
    fi

# libatomic1 is required by Node.js 24+ binaries
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    apt-get update \
    && apt-get install -y --no-install-recommends \
        libatomic1

USER coder
WORKDIR /home/coder

ENV HOME=/home/coder \
    NVM_DIR=/home/coder/.nvm \
    PATH=/home/coder/.local/bin:/home/coder/.nvm/current/bin:${PATH}

# -----------------------------------------------------------------------------
# nvm + Node.js
# -----------------------------------------------------------------------------
RUN curl -fsSL --connect-timeout 15 --retry 5 --retry-delay 2 \
        https://raw.githubusercontent.com/nvm-sh/nvm/master/install.sh | bash
RUN --mount=type=cache,target=/home/coder/.nvm/.cache,uid=1000,gid=1000 \
    bash -c 'set -euo pipefail; \
        source "$NVM_DIR/nvm.sh"; \
        nvm install "${NODE_VERSION}"; \
        nvm alias default "${NODE_VERSION}"; \
        nvm use default; \
        ln -sfn "$(dirname "$(dirname "$(nvm which default)")")" "$NVM_DIR/current"'

# -----------------------------------------------------------------------------
# Claude Code CLI
# -----------------------------------------------------------------------------
ENV CLAUDE_CONFIG_DIR=/home/coder/.claude \
    DISABLE_AUTOUPDATER=1
RUN curl -fsSL --connect-timeout 15 --retry 5 --retry-delay 2 \
        https://claude.ai/install.sh -o /tmp/claude-install.sh \
    && bash /tmp/claude-install.sh \
    && rm -f /tmp/claude-install.sh

# -----------------------------------------------------------------------------
# Claude Code config: pre-seed onboarding state (no secrets).
# Auth is injected at runtime via CLAUDE_CODE_OAUTH_TOKEN (never bake it in).
# -----------------------------------------------------------------------------
RUN mkdir -p "$CLAUDE_CONFIG_DIR" \
    && node -e 'const fs=require("fs"),p=process.env.CLAUDE_CONFIG_DIR+"/.claude.json"; \
        let c={}; try{c=JSON.parse(fs.readFileSync(p,"utf8"))}catch(e){} \
        c.hasCompletedOnboarding=true; fs.writeFileSync(p,JSON.stringify(c,null,2)+"\n")'

# Verify Node.js and Claude CLI are installed and runnable
RUN node -v \
    && npm -v \
    && claude --version
