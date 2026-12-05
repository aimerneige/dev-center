# dev-center

本地构建的 `code-server` 镜像与多语言开发环境。

## 目录结构

- `code-server/`：基于 Ubuntu 26.04 的上游 `code-server` 基础镜像（默认镜像名 `registry.nahida.aqours.fan/code-server-base:latest`）
- `my-code-server/`：基于本地 `registry.nahida.aqours.fan/code-server-base:latest` 的开发镜像，集成 `zsh` + `oh-my-zsh` + `starship`、`nvm`（Node LTS / pnpm / yarn）、`gvm`（Go）、`uv`（Python）、`rustup`（Rust）和 `.NET SDK`（默认镜像名 `registry.nahida.aqours.fan/my-code-server-base:latest`）
- `dev-center/`：基于 `registry.nahida.aqours.fan/my-code-server-base:latest` 的最终镜像，额外预装 AI 编程 CLI 工具：`claude`、`agy`、`codex`、`copilot`、`opencode`、`pi`、`codebuddy`、`dsh`、`qwen-code`（默认镜像名 `registry.nahida.aqours.fan/dev-center:latest`）
- `dev-center-lite/`：轻量版镜像，直接基于 `registry.nahida.aqours.fan/code-server-base:latest`，仅安装 `nvm`（Node.js LTS）和 `claude`（默认镜像名 `registry.nahida.aqours.fan/dev-center-lite:latest`）

## 构建方式

### 1. 默认构建（使用 Ubuntu 官方源）

```bash
# 先构建上游基础镜像
./code-server/build.sh

# 再构建自定义开发镜像
./my-code-server/build.sh

# 最后构建集成 AI 工具的最终镜像
./dev-center/build.sh

# 或仅基于 code-server 构建轻量版镜像（仅含 Node.js + claude）
./dev-center-lite/build.sh
```

### 2. 指定 APT 镜像源（例如华为云 / 腾讯云 / 阿里云）

通过环境变量 `APT_MIRROR` 或 `--build-arg APT_MIRROR=...` 指定，会自动适配 `amd64`（`/ubuntu`）与 `arm64`（`/ubuntu-ports`），传入带或不带 `/ubuntu` 后缀均可：

```bash
# 华为云镜像源（方式一：环境变量）
APT_MIRROR=http://repo.huaweicloud.com ./code-server/build.sh
./my-code-server/build.sh

# 华为云镜像源（方式二：--build-arg）
./code-server/build.sh --build-arg APT_MIRROR=http://repo.huaweicloud.com
./my-code-server/build.sh

# 其他镜像源示例（腾讯云 / 阿里云）
APT_MIRROR=http://mirrors.tencent.com ./code-server/build.sh
APT_MIRROR=http://mirrors.aliyun.com ./code-server/build.sh
```

> **提示**：
> - 构建上游 `code-server` 时建议使用 `http://` 而不是 `https://`，因为初始 `ubuntu:26.04` 镜像尚未安装 `ca-certificates`，首次 `apt-get update` 使用 `https://` 可能触发证书校验失败（APT 本身通过 GPG 密钥验证包完整性）。
> - 下游 `my-code-server` 不传 `APT_MIRROR` 时会自动沿用上游已配置的源；如需单独覆盖，也可同样传入 `APT_MIRROR`。

### 3. 本地缓存（避免重复下载大体积安装包）

- `./code-server/build.sh` 会自动通过 `aria2c`（16 线程 + 断点续传，需宿主机安装 `aria2`）将 `code-server_*.deb` 和 `fixuid-*.tar.gz` 缓存到 `code-server/.cache/`。
- `./my-code-server/build.sh` 会自动通过 `aria2c` 将 Go（`go*.tar.gz`）和 `.NET SDK`（`dotnet-sdk-*.tar.gz`）缓存到 `my-code-server/.cache/`。
- 两个 `.cache/` 目录均已被 `.gitignore` 忽略，Docker 构建时通过 BuildKit `--mount=type=bind` 直接读取本地缓存；同时 `apt`、`nvm`、`uv` 也启用了 BuildKit `--mount=type=cache`，均不增加镜像层体积。

如果 GitHub 直连较慢，可以：

```bash
# 方式一：通过宿主机代理或 GitHub 镜像前缀下载到缓存
GITHUB_PROXY=https://gh-proxy.com/ APT_MIRROR=http://repo.huaweicloud.com ./code-server/build.sh

# 方式二：手动把下载好的 deb / tar.gz 放进 code-server/.cache/，build.sh 会自动跳过下载
# 例如：code-server/.cache/code-server_4.146.0_amd64.deb
```

## 常用构建参数

### `code-server`

| 参数 / 环境变量 | 默认值 | 说明 |
| --- | --- | --- |
| `CODE_SERVER_IMAGE`（环境变量） | `registry.nahida.aqours.fan/code-server-base:latest` | 输出镜像名 |
| `BASE`（build-arg） | `ubuntu:26.04` | 基础操作系统镜像 |
| `CODE_SERVER_VERSION`（环境变量 / build-arg） | `4.146.0` | 下载安装的 code-server `.deb` 版本 |
| `FIXUID_VERSION`（环境变量 / build-arg） | `0.6.0` | `fixuid` 版本 |
| `APT_MIRROR`（环境变量 / build-arg） | 空（官方源） | Ubuntu APT 镜像源地址 |
| `GITHUB_PROXY`（环境变量 / build-arg） | 空（直连） | 可选 GitHub Release 下载前缀（如 `https://gh-proxy.com/`） |

### `my-code-server`

| 参数 / 环境变量 | 默认值 | 说明 |
| --- | --- | --- |
| `MY_CODE_SERVER_IMAGE`（环境变量） | `registry.nahida.aqours.fan/my-code-server-base:latest` | 输出镜像名 |
| `BASE_IMAGE`（build-arg） | `registry.nahida.aqours.fan/code-server-base:latest` | 上游基础镜像 |
| `GO_VERSION`（build-arg） | `1.27.4` | 通过 `gvm` 安装的 Go 版本 |
| `PYTHON_VERSION`（build-arg） | `3.15.2` | 通过 `uv` 安装的默认 Python 版本 |
| `DOTNET_CHANNEL`（build-arg） | `10.0` | `.NET SDK` 通道版本 |
| `APT_MIRROR`（环境变量 / build-arg） | 空（沿用上游源） | 可选覆盖 Ubuntu APT 镜像源 |

### `dev-center`

| 参数 / 环境变量 | 默认值 | 说明 |
| --- | --- | --- |
| `DEV_CENTER_IMAGE`（环境变量） | `registry.nahida.aqours.fan/dev-center:latest` | 输出镜像名 |
| `BASE_IMAGE`（环境变量 / build-arg） | `registry.nahida.aqours.fan/my-code-server-base:latest` | 上游基础镜像 |
| `NPM_REGISTRY`（环境变量 / build-arg） | 空（官方源） | 可选 npm 镜像源（如 `https://registry.npmmirror.com`） |

预装 AI CLI 工具：`claude`、`agy`、`codex`（`@openai/codex`）、`copilot`（`@github/copilot`）、`opencode`、`pi`（`@earendil-works/pi-coding-agent`）、`codebuddy`（`@tencent-ai/codebuddy-code`）、`dsh`（`@deepseek-ai/dsh`）、`qwen`（`@qwen-code/qwen-code`）。


### `dev-center-lite`

| 参数 / 环境变量 | 默认值 | 说明 |
| --- | --- | --- |
| `DEV_CENTER_LITE_IMAGE`（环境变量） | `registry.nahida.aqours.fan/dev-center-lite:latest` | 输出镜像名 |
| `BASE_IMAGE`（环境变量 / build-arg） | `registry.nahida.aqours.fan/code-server-base:latest` | 上游基础镜像 |
| `NODE_VERSION`（环境变量 / build-arg） | `lts/*` | 通过 `nvm` 安装的 Node.js 版本 |
| `APT_MIRROR`（环境变量 / build-arg） | 空（沿用上游源） | 可选覆盖 Ubuntu APT 镜像源 |

预装工具：Node.js（通过 `nvm` 安装）与 `claude`。

## 运行与 Claude 认证

`dev-center` 与 `dev-center-lite` 已预置 Claude Code 的引导状态（`hasCompletedOnboarding`），并设置了：

- `CLAUDE_CONFIG_DIR=/home/coder/.claude`：设置、会话历史和 `.claude.json` 都放在这个目录，挂一个 volume 即可持久化
- `DISABLE_AUTOUPDATER=1`：容器内不自动更新，版本通过重新构建镜像控制

**不要把 `CLAUDE_CODE_OAUTH_TOKEN` 写进 Dockerfile 或 build-arg**：它会留在镜像层里，推送到 registry 后，任何能拉取镜像的人都能读到。请在运行时注入：

```bash
# 在宿主机生成长期 token（有效期一年）
claude setup-token

# 写入 .env（已被 .gitignore 忽略）
echo 'CLAUDE_CODE_OAUTH_TOKEN=sk-ant-oat01-...' > .env

docker run -d --name dev-center \
  --env-file .env \
  -p 8080:8080 \
  -v dev-center-claude:/home/coder/.claude \
  registry.nahida.aqours.fan/dev-center-lite:latest
```

> **注意**：
> - 请使用**命名 volume** 挂载 `/home/coder/.claude`：首次挂载时 Docker 会把镜像中预置的 `.claude.json` 复制进去；若使用空的 bind mount，预置内容会被覆盖，首次运行 `claude` 会重新出现引导。
> - 环境变量对容器内所有进程可见（包括 code-server 终端和其他 AI CLI），也能通过 `docker inspect` 看到；能访问 code-server 的人即可读到 token，请保持 code-server 的密码认证开启。
