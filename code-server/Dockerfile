# syntax=docker/dockerfile:1
ARG BASE=ubuntu:26.04
FROM ${BASE}

ARG DEBIAN_FRONTEND=noninteractive
ARG CODE_SERVER_VERSION=4.146.0
ARG FIXUID_VERSION=0.6.0
ARG APT_MIRROR=""
ARG GITHUB_PROXY=""

# Optionally override Ubuntu APT mirror via build-arg (supports both ubuntu and ubuntu-ports)
RUN if [ -n "$APT_MIRROR" ] && [ -f /etc/apt/sources.list.d/ubuntu.sources ]; then \
        MIRROR_BASE="${APT_MIRROR%/}"; \
        MIRROR_BASE="${MIRROR_BASE%/ubuntu-ports}"; \
        MIRROR_BASE="${MIRROR_BASE%/ubuntu}"; \
        sed -i -E \
            "s|^URIs: https?://[^/]+/(ubuntu(-ports)?)|URIs: ${MIRROR_BASE}/\1|g" \
            /etc/apt/sources.list.d/ubuntu.sources; \
    fi

RUN rm -f /etc/apt/apt.conf.d/docker-clean \
    && echo 'Binary::apt::APT::Keep-Downloaded-Packages "true";' > /etc/apt/apt.conf.d/keep-cache

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        dumb-init \
        git \
        git-lfs \
        htop \
        locales \
        lsb-release \
        man-db \
        nano \
        openssh-client \
        procps \
        sudo \
        vim-tiny \
        wget \
        zsh \
    && git lfs install

# Configure en_US.UTF-8 locale
RUN sed -i "s/# en_US.UTF-8/en_US.UTF-8/" /etc/locale.gen \
    && locale-gen
ENV LANG=en_US.UTF-8

# Replace default UID/GID 1000 user (e.g. ubuntu) with coder
RUN if id -u 1000 >/dev/null 2>&1; then \
        userdel -r "$(id -un 1000)"; \
    fi \
    && if getent group 1000 >/dev/null 2>&1; then \
        groupdel "$(getent group 1000 | cut -d: -f1)"; \
    fi \
    && adduser --uid 1000 --gecos '' --disabled-password coder \
    && echo "coder ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/nopasswd \
    && chmod 0440 /etc/sudoers.d/nopasswd

RUN --mount=type=bind,source=.cache,target=/tmp/cache \
    ARCH="$(dpkg --print-architecture)" \
    && FIXUID_TAR="fixuid-${FIXUID_VERSION}-linux-${ARCH}.tar.gz" \
    && if [ -f "/tmp/cache/${FIXUID_TAR}" ]; then \
        tar -C /usr/local/bin -xzf "/tmp/cache/${FIXUID_TAR}"; \
    else \
        curl -fsSL "${GITHUB_PROXY}https://github.com/boxboat/fixuid/releases/download/v${FIXUID_VERSION}/${FIXUID_TAR}" \
            | tar -C /usr/local/bin -xzf -; \
    fi \
    && chown root:root /usr/local/bin/fixuid \
    && chmod 4755 /usr/local/bin/fixuid \
    && mkdir -p /etc/fixuid \
    && printf "user: coder\ngroup: coder\n" > /etc/fixuid/config.yml

COPY entrypoint.sh /usr/bin/entrypoint.sh
RUN --mount=type=bind,source=.cache,target=/tmp/cache \
    chmod +x /usr/bin/entrypoint.sh \
    && ARCH="$(dpkg --print-architecture)" \
    && CODE_SERVER_DEB="code-server_${CODE_SERVER_VERSION}_${ARCH}.deb" \
    && if [ -f "/tmp/cache/${CODE_SERVER_DEB}" ]; then \
        dpkg -i "/tmp/cache/${CODE_SERVER_DEB}"; \
    else \
        curl -fsSL "${GITHUB_PROXY}https://github.com/coder/code-server/releases/download/v${CODE_SERVER_VERSION}/${CODE_SERVER_DEB}" \
            -o /tmp/code-server.deb \
        && dpkg -i /tmp/code-server.deb \
        && rm -f /tmp/code-server.deb; \
    fi

# Allow users to have scripts run on container startup to prepare workspace.
# https://github.com/coder/code-server/issues/5177
ENV ENTRYPOINTD=/home/coder/entrypoint.d

EXPOSE 8080
# This way, if someone sets $DOCKER_USER, docker-exec will still work as
# the uid will remain the same. note: only relevant if -u isn't passed to
# docker-run.
USER 1000
ENV USER=coder
WORKDIR /home/coder
ENTRYPOINT ["/usr/bin/entrypoint.sh", "--bind-addr", "0.0.0.0:8080", "."]
