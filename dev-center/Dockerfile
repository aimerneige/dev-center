# syntax=docker/dockerfile:1
ARG BASE_IMAGE=registry.nahida.aqours.fan/my-code-server-base:latest
FROM ${BASE_IMAGE}

ARG NPM_REGISTRY=""

USER coder
WORKDIR /home/coder
SHELL ["/bin/zsh", "-lc"]

ENV PATH=/home/coder/.opencode/bin:${PATH}
ENV CLAUDE_CONFIG_DIR=/home/coder/.claude \
    DISABLE_AUTOUPDATER=1

# -----------------------------------------------------------------------------
# Native AI CLIs: claude, agy, opencode
# -----------------------------------------------------------------------------
RUN curl -fsSL --connect-timeout 15 --retry 5 --retry-delay 2 \
        https://claude.ai/install.sh -o /tmp/claude-install.sh \
    && bash /tmp/claude-install.sh \
    && rm -f /tmp/claude-install.sh

RUN curl -fsSL --connect-timeout 15 --retry 5 --retry-delay 2 \
        https://antigravity.google/cli/install.sh -o /tmp/agy-install.sh \
    && bash /tmp/agy-install.sh \
    && rm -f /tmp/agy-install.sh

RUN curl -fsSL --connect-timeout 15 --retry 5 --retry-delay 2 \
        https://opencode.ai/install -o /tmp/opencode-install.sh \
    && bash /tmp/opencode-install.sh --no-modify-path \
    && rm -f /tmp/opencode-install.sh \
    && mkdir -p /home/coder/.local/bin \
    && ln -sfn /home/coder/.opencode/bin/opencode /home/coder/.local/bin/opencode

# -----------------------------------------------------------------------------
# Claude Code config: pre-seed onboarding state (no secrets).
# Auth is injected at runtime via CLAUDE_CODE_OAUTH_TOKEN (never bake it in).
# -----------------------------------------------------------------------------
RUN mkdir -p "$CLAUDE_CONFIG_DIR" \
    && node -e 'const fs=require("fs"),p=process.env.CLAUDE_CONFIG_DIR+"/.claude.json"; \
        let c={}; try{c=JSON.parse(fs.readFileSync(p,"utf8"))}catch(e){} \
        c.hasCompletedOnboarding=true; fs.writeFileSync(p,JSON.stringify(c,null,2)+"\n")'

# -----------------------------------------------------------------------------
# npm-based AI CLIs: codex, copilot, pi, codebuddy, dsh, qwen-code
# -----------------------------------------------------------------------------
RUN mkdir -p /home/coder/.npm
RUN --mount=type=cache,target=/home/coder/.npm,uid=1000,gid=1000 \
    bash -c 'set -euo pipefail; \
        source "$NVM_DIR/nvm.sh"; \
        NPM_ARGS=(); \
        if [ -n "${NPM_REGISTRY:-}" ]; then \
            NPM_ARGS+=(--registry="$NPM_REGISTRY"); \
        fi; \
        npm install -g "${NPM_ARGS[@]}" \
            @openai/codex \
            @github/copilot \
            @tencent-ai/codebuddy-code \
            @deepseek-ai/dsh \
            @qwen-code/qwen-code@latest; \
        npm install -g --ignore-scripts "${NPM_ARGS[@]}" \
            @earendil-works/pi-coding-agent'

# Verify all AI CLI binaries are available on PATH
RUN for cmd in claude agy codex copilot opencode pi codebuddy dsh qwen; do \
        command -v "$cmd" >/dev/null 2>&1 || { echo "Missing command: $cmd" >&2; exit 1; }; \
        echo "OK: $cmd -> $(command -v "$cmd")"; \
    done

WORKDIR /workspace
