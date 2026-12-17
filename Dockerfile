# Cross-compile toolchain for the Wombat (aarch64), shared by the dev and builder stages.
# CI overrides DEBIAN_IMAGE with a registry mirror (.github/workflows/debian-package.yml).
ARG DEBIAN_IMAGE=debian:13.6
FROM ${DEBIAN_IMAGE} AS toolchain

# ca-certificates: the KIPR apt repo below is served over https.
# dpkg-dev: dpkg-shlibdeps, which cpack uses to generate the package's Depends.
RUN dpkg --add-architecture arm64 \
    && apt-get update \
    && apt-get install -y \
        ca-certificates \
        cmake \
        dpkg-dev \
        g++-aarch64-linux-gnu \
        gcc-aarch64-linux-gnu \
        make \
        qt6-base-dev:arm64 \
    && rm -rf /var/lib/apt/lists/*

# KIPR's apt repo; the same files set up a local build (Readme.md).
# --chmod: apt ignores a keyring its _apt user can't read.
COPY --chmod=0644 apt/kipr-archive-keyring.gpg /etc/apt/keyrings/
COPY --chmod=0644 apt/kipr.sources /etc/apt/sources.list.d/
RUN apt-get update \
    && apt-get install -y --no-install-recommends libkar:arm64=1.0.2 \
    && rm -rf /var/lib/apt/lists/*

# Devcontainer: the toolchain plus dev tools and agent CLIs.
# Not built by default; select it with `--target dev` (.devcontainer/devcontainer.json does this).
FROM toolchain AS dev

# file: check that build outputs are aarch64
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        bubblewrap ca-certificates curl fd-find fish fzf git jq openssh-client ripgrep wget \
        file \
    && ln -s "$(command -v fdfind)" /usr/local/bin/fd \
    && rm -rf /var/lib/apt/lists/*

RUN groupadd --gid 1000 code \
    && useradd --uid 1000 --gid 1000 --create-home --shell /usr/bin/fish code

USER code
# Agent state lives in named volumes; a new volume inherits this ownership.
# CLAUDE_CONFIG_DIR also moves ~/.claude.json inside the volume.
ENV CLAUDE_CONFIG_DIR=/home/code/.claude \
    CODEX_HOME=/home/code/.codex \
    PATH=/home/code/.local/bin:$PATH
RUN mkdir -p "$CLAUDE_CONFIG_DIR" "$CODEX_HOME" \
    && curl -fsSL https://claude.ai/install.sh | bash \
    && claude --version \
    # The Codex installer puts its package under CODEX_HOME, which the volume hides; install it elsewhere.
    && curl -fsSL https://chatgpt.com/codex/install.sh \
        | CODEX_HOME=/home/code/.local/share/codex CODEX_NON_INTERACTIVE=1 sh \
    && codex --version

# Builder for `docker build .` (see Readme.md). Keep this stage last so it stays the default target.
FROM toolchain AS builder

RUN groupadd --gid 1000 kipr \
    && useradd --uid 1000 --gid 1000 kipr

USER kipr:kipr
