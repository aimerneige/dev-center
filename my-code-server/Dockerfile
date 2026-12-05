FROM codercom/code-server:latest

ARG DEBIAN_FRONTEND=noninteractive

ARG GO_VERSION=1.27.4
ARG PYTHON_VERSION=3.15.2
ARG DOTNET_CHANNEL=10.0
ARG APT_MIRROR=http://mirrors.tencent.com/debian

ENV LANG=en_US.UTF-8 \
    LC_ALL=en_US.UTF-8 \
    TZ=UTC

USER root

# Configure apt mirror for Debian (Tencent Cloud mirror)
# Overwrite deb822 sources with traditional sources.list for mirror compatibility
RUN if [ -n "$APT_MIRROR" ]; then \
        rm -f /etc/apt/sources.list.d/debian.sources; \
        echo "deb ${APT_MIRROR} trixie main contrib non-free" > /etc/apt/sources.list; \
        echo "deb ${APT_MIRROR} trixie-updates main contrib non-free" >> /etc/apt/sources.list; \
        echo "deb http://mirrors.tencent.com/debian-security trixie-security main" >> /etc/apt/sources.list; \
    fi
RUN apt-get update && apt-get install -y --no-install-recommends \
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
    && ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && echo $TZ > /etc/timezone \
    && rm -rf /var/lib/apt/lists/*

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
RUN curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/master/install.sh | bash \
    && bash -c 'source "$NVM_DIR/nvm.sh" \
        && nvm install --lts \
        && nvm alias default "lts/*" \
        && nvm use default \
        && npm install -g pnpm yarn \
        && ln -sfn "$(dirname "$(dirname "$(nvm which default)")")" "$NVM_DIR/current" \
        && nvm cache clear'

# -----------------------------------------------------------------------------
# gvm + Go ${GO_VERSION}
# -----------------------------------------------------------------------------
ENV GVM_ROOT=/home/coder/.gvm \
    PATH=/home/coder/.gvm/current-pkgset/bin:/home/coder/.gvm/current/bin:/home/coder/.gvm/bin:${PATH}
RUN curl -fsSL https://raw.githubusercontent.com/moovweb/gvm/master/binscripts/gvm-installer | bash \
    && bash -c 'source "$GVM_ROOT/scripts/gvm" \
        && gvm install "go${GO_VERSION}" -B \
        && gvm use "go${GO_VERSION}" --default \
        && ln -sfn "$GOROOT" "$GVM_ROOT/current" \
        && ln -sfn "$GOPATH" "$GVM_ROOT/current-pkgset"'

# -----------------------------------------------------------------------------
# uv + Python ${PYTHON_VERSION}
# -----------------------------------------------------------------------------
ENV PATH=/home/coder/.local/bin:${PATH}
RUN curl -LsSf https://astral.sh/uv/install.sh | sh \
    && uv python install --default ${PYTHON_VERSION}

# -----------------------------------------------------------------------------
# rustup + Rust stable
# -----------------------------------------------------------------------------
ENV CARGO_HOME=/home/coder/.cargo \
    RUSTUP_HOME=/home/coder/.rustup \
    PATH=/home/coder/.cargo/bin:${PATH}
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs \
        | sh -s -- -y --no-modify-path --default-toolchain stable --profile default

# -----------------------------------------------------------------------------
# .NET ${DOTNET_CHANNEL} SDK via Microsoft dotnet-install script
# -----------------------------------------------------------------------------
ENV DOTNET_ROOT=/home/coder/.dotnet \
    PATH=/home/coder/.dotnet:/home/coder/.dotnet/tools:${PATH} \
    DOTNET_CLI_TELEMETRY_OPTOUT=1 \
    DOTNET_NOLOGO=1
RUN curl -fsSL https://dot.net/v1/dotnet-install.sh -o /tmp/dotnet-install.sh \
    && bash /tmp/dotnet-install.sh --channel ${DOTNET_CHANNEL} --install-dir ${DOTNET_ROOT} \
    && rm -f /tmp/dotnet-install.sh

# zshrc and starship
COPY --chown=coder:coder .zshrc /home/coder/.zshrc
COPY --chown=coder:coder .starship.toml /home/coder/.starship.toml

# Create symlink: /home/coder/workspace -> /workspace
RUN ln -s /workspace /home/coder/workspace

WORKDIR /workspace
CMD ["/bin/zsh"]
