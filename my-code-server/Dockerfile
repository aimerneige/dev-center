# syntax=docker/dockerfile:1
ARG BASE_IMAGE=registry.nahida.aqours.fan/docker-box/code-server:latest
FROM ${BASE_IMAGE}

ARG DEBIAN_FRONTEND=noninteractive

ARG GO_VERSION=1.27.4
ARG PYTHON_VERSION=3.15.2
ARG DOTNET_CHANNEL=10.0
ARG DOTNET_SDK_VERSION=""
ARG APT_MIRROR=""

ENV LANG=en_US.UTF-8 \
    LC_ALL=en_US.UTF-8 \
    TZ=UTC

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

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    apt-get update && apt-get install -y --no-install-recommends \
        ca-certificates curl wget gnupg lsb-release \
        sudo locales tzdata \
        git openssh-client \
        zsh bash less vim tmux jq ripgrep fd-find \
        unzip xz-utils zip tar gzip \
        build-essential pkg-config make cmake gdb clang lldb ninja-build \
        libssl-dev libffi-dev libreadline-dev libsqlite3-dev libbz2-dev \
        zlib1g-dev liblzma-dev libncurses-dev libxml2-dev libxslt1-dev \
        libpq-dev libcurl4-openssl-dev libonig-dev libexpat1-dev \
        libpng-dev libjpeg-dev libtiff-dev libwebp-dev libfreetype-dev libgmp-dev \
        bison autoconf automake libtool \
        bsdmainutils \
        libicu-dev \
        python3 python3-pip \
        ruby \
        lazygit bat gh fzf zoxide eza lsd starship ffmpeg \
        httpie parallel moreutils entr shellcheck yamllint \
        procps htop btop file tree man-db bash-completion strace lsof \
        net-tools iproute2 dnsutils iputils-ping netcat-openbsd telnet \
        postgresql-client sqlite3 redis-tools \
    && locale-gen en_US.UTF-8 \
    && ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && echo $TZ > /etc/timezone

RUN chsh -s /bin/zsh coder \
    && echo "coder ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/coder \
    && chmod 0440 /etc/sudoers.d/coder \
    && mkdir -p /workspace && chown coder:coder /workspace

USER coder
WORKDIR /home/coder
ENV HOME=/home/coder \
    SHELL=/bin/zsh
SHELL ["/bin/zsh", "-lc"]

RUN curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh \
        -o /tmp/ohmyzsh-install.sh \
    && sh /tmp/ohmyzsh-install.sh "" --unattended \
    && rm /tmp/ohmyzsh-install.sh \
    && git clone --depth=1 https://github.com/zsh-users/zsh-autosuggestions \
        "/home/coder/.oh-my-zsh/custom/plugins/zsh-autosuggestions" \
    && git clone --depth=1 https://github.com/zsh-users/zsh-syntax-highlighting \
        "/home/coder/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting"

# -----------------------------------------------------------------------------
# nvm + Node LTS (+ common JS package managers)
# -----------------------------------------------------------------------------
ENV NVM_DIR=/home/coder/.nvm \
    PATH=/home/coder/.nvm/current/bin:${PATH}
RUN curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/master/install.sh | bash
RUN --mount=type=cache,target=/home/coder/.nvm/.cache,uid=1000,gid=1000 \
    bash -c 'source "$NVM_DIR/nvm.sh" \
        && nvm install --lts \
        && nvm alias default "lts/*" \
        && nvm use default \
        && npm install -g pnpm yarn \
        && ln -sfn "$(dirname "$(dirname "$(nvm which default)")")" "$NVM_DIR/current"'

# -----------------------------------------------------------------------------
# gvm + Go ${GO_VERSION} (prefer local cache archive)
# -----------------------------------------------------------------------------
ENV GVM_ROOT=/home/coder/.gvm \
    PATH=/home/coder/.gvm/current-pkgset/bin:/home/coder/.gvm/current/bin:/home/coder/.gvm/bin:${PATH}
RUN --mount=type=bind,source=.cache,target=/tmp/cache \
    curl -fsSL --connect-timeout 15 --retry 5 --retry-delay 2 \
        https://raw.githubusercontent.com/moovweb/gvm/master/binscripts/gvm-installer \
        -o /tmp/gvm-installer \
    && bash /tmp/gvm-installer \
    && rm -f /tmp/gvm-installer \
    && ARCH="$(dpkg --print-architecture)" \
    && GO_TAR="go${GO_VERSION}.linux-${ARCH}.tar.gz" \
    && if [ -f "/tmp/cache/${GO_TAR}" ]; then \
        mkdir -p "$GVM_ROOT/archive" \
        && ln -sf "/tmp/cache/${GO_TAR}" "$GVM_ROOT/archive/${GO_TAR}"; \
    fi \
    && bash -c 'source "$GVM_ROOT/scripts/gvm" \
        && gvm install "go${GO_VERSION}" -B \
        && gvm use "go${GO_VERSION}" --default \
        && ln -sfn "$GOROOT" "$GVM_ROOT/current" \
        && ln -sfn "$GOPATH" "$GVM_ROOT/current-pkgset"' \
    && rm -f "$GVM_ROOT/archive/${GO_TAR}"

# -----------------------------------------------------------------------------
# uv + Python ${PYTHON_VERSION}
# -----------------------------------------------------------------------------
ENV PATH=/home/coder/.local/bin:${PATH}
RUN mkdir -p /home/coder/.cache \
    && curl -fsSL --connect-timeout 15 --retry 5 --retry-delay 2 \
        https://astral.sh/uv/install.sh -o /tmp/uv-install.sh \
    && sh /tmp/uv-install.sh \
    && rm -f /tmp/uv-install.sh
RUN --mount=type=cache,target=/home/coder/.cache/uv,uid=1000,gid=1000 \
    uv python install --default ${PYTHON_VERSION}

# -----------------------------------------------------------------------------
# rustup + Rust stable
# -----------------------------------------------------------------------------
ENV CARGO_HOME=/home/coder/.cargo \
    RUSTUP_HOME=/home/coder/.rustup \
    PATH=/home/coder/.cargo/bin:${PATH}
RUN curl --proto '=https' --tlsv1.2 -fsSL --connect-timeout 15 --retry 5 --retry-delay 2 \
        https://sh.rustup.rs -o /tmp/rustup-init.sh \
    && sh /tmp/rustup-init.sh -y --no-modify-path --default-toolchain stable --profile default \
    && rm -f /tmp/rustup-init.sh

# -----------------------------------------------------------------------------
# .NET ${DOTNET_CHANNEL} SDK (prefer local cache, fallback to dotnet-install.sh)
# -----------------------------------------------------------------------------
ENV DOTNET_ROOT=/home/coder/.dotnet \
    PATH=/home/coder/.dotnet:/home/coder/.dotnet/tools:${PATH} \
    DOTNET_CLI_TELEMETRY_OPTOUT=1 \
    DOTNET_NOLOGO=1
RUN --mount=type=bind,source=.cache,target=/tmp/cache \
    ARCH="$(dpkg --print-architecture)" \
    && case "$ARCH" in \
        amd64) DOTNET_ARCH="x64" ;; \
        arm64) DOTNET_ARCH="arm64" ;; \
        *) echo "Unsupported architecture: $ARCH" >&2; exit 1 ;; \
    esac \
    && CACHED_TAR="" \
    && if [ -n "$DOTNET_SDK_VERSION" ] && [ -f "/tmp/cache/dotnet-sdk-${DOTNET_SDK_VERSION}-linux-${DOTNET_ARCH}.tar.gz" ]; then \
        CACHED_TAR="/tmp/cache/dotnet-sdk-${DOTNET_SDK_VERSION}-linux-${DOTNET_ARCH}.tar.gz"; \
    else \
        CACHED_TAR="$(find /tmp/cache -maxdepth 1 -type f -name "dotnet-sdk-${DOTNET_CHANNEL}.*-linux-${DOTNET_ARCH}.tar.gz" | sort -V | tail -n 1)"; \
    fi \
    && if [ -n "$CACHED_TAR" ]; then \
        echo "Installing .NET SDK from cache: $(basename "$CACHED_TAR")" \
        && mkdir -p "$DOTNET_ROOT" \
        && tar -C "$DOTNET_ROOT" -xzf "$CACHED_TAR"; \
    else \
        curl -fsSL https://dot.net/v1/dotnet-install.sh -o /tmp/dotnet-install.sh \
        && bash /tmp/dotnet-install.sh --channel "${DOTNET_CHANNEL}" --install-dir "${DOTNET_ROOT}" \
        && rm -f /tmp/dotnet-install.sh; \
    fi

# zshrc and starship
COPY --chown=coder:coder .zshrc /home/coder/.zshrc
COPY --chown=coder:coder .starship.toml /home/coder/.starship.toml

# Pre-create code-server data/config dirs and auto-fix volume permissions on startup
COPY --chown=coder:coder --chmod=0755 fix-permissions.sh /home/coder/entrypoint.d/00-fix-permissions.sh
RUN mkdir -p /home/coder/.local/share/code-server /home/coder/.config/code-server \
    && ln -s /workspace /home/coder/workspace

WORKDIR /workspace
CMD ["/bin/zsh"]
