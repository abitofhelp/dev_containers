# syntax=docker/dockerfile:1.7
# ============================================================================
# Dockerfile — Go Development Container
# ============================================================================
# Copyright (c) 2026 Michael Gardner, A Bit of Help, Inc.
# SPDX-License-Identifier: BSD-3-Clause
# See LICENSE file in the project root.
# ============================================================================
#
# Go Development Container — Official Toolchain
#
# Repository: dev_containers
# Docker Image: ghcr.io/abitofhelp/dev-container-go
#
# This Dockerfile uses Ubuntu 24.04 as the base image and adds:
#   • Go 1.27.5 from the official tarball (go.dev)
#   • Protobuf compiler and Go gRPC plugins
#   • Buf for protobuf linting and management
#   • Bazelisk for Bazel build system (Bzlmod)
#   • Go development tools: gopls, dlv, staticcheck, golangci-lint
#   • govulncheck (Go vulnerability database scanner)
#
# Recommended for:
#   • Cloud platform development (microservices, APIs, gRPC)
#   • Desktop application development
#   • Cross-compilation (macOS, Linux, Windows via GOOS/GOARCH)
#
# Purpose
# -------
# Reproducible development environment for:
#   • Go development with official toolchain
#   • Protobuf/gRPC service development
#   • Bazel builds with Bzlmod
#   • Cross-compilation for macOS, Linux, and Windows
#   • Python 3 + venv
#   • Zsh interactive shell
#
# Supported architectures: linux/amd64, linux/arm64 (Apple Silicon).
#
# Designed for nerdctl + containerd (rootless).
#
# Files expected in the build context:
# - Dockerfile
# - .dockerignore
# - .zshrc
# - entrypoint.sh
#
# Build example:
# nerdctl build -t dev-container-go .
#
# Run example:
# nerdctl run -it --rm \
#   -e HOST_UID=$(id -u) \
#   -e HOST_GID=$(id -g) \
#   -e HOST_USER=$(whoami) \
#   -v "$(pwd)":/workspace \
#   -w /workspace \
#   dev-container-go
#
# Notes
# -----
# - The image contains no human account. At startup, entrypoint.sh creates
#   exactly one from the required HOST_USER, HOST_UID, and HOST_GID; there
#   is no fallback account.
# - In rootless runtimes, container UID 0 maps to the host user via the
#   user namespace. The entrypoint detects this and stays as UID 0 rather
#   than dropping privileges, which would break bind-mount access.
# - In rootful runtimes, the entrypoint drops to the runtime account via gosu.
# - Go cross-compilation is built-in: set GOOS and GOARCH to build for any
#   supported target without additional cross-compilers.
# - Bazelisk is installed as /usr/local/bin/bazel and automatically
#   downloads the correct Bazel version based on .bazelversion or
#   MODULE.bazel in the project.
#
# ============================================================================
# Pinned by digest for reproducibility (multi-architecture index). Update:
#   docker buildx imagetools inspect ubuntu:24.04
FROM ubuntu:24.04@sha256:541f4bc68ba6724c7bbf055e3f8e9fd1be134f690a5521a22e7904249ed82f09

# ----------------------------------------------------------------------------
# Build arguments (alphabetized)
# ----------------------------------------------------------------------------
ARG BAZELISK_SHA256_AMD64=37c6c243a5a0d2cb6a16a74012c108c47ae9eb5c0455251881e66e7f393a4ce1
ARG BAZELISK_SHA256_ARM64=202bd85dfd6b427187ffa0cf4892dbae7796ddd37a66f69c75519260492c4aaf
ARG BAZELISK_VERSION=v1.31.0
ARG BUF_SHA256_AMD64=a5207dc47826c273d84ce310b803e802c44d5de7d00e999ab3f240905696a0b8
ARG BUF_SHA256_ARM64=fdb1d5ab6aedbc5b87974e6266ac45c34335fc68675682809871185d0df8ed49
ARG BUF_VERSION=1.76.0
ARG DEBIAN_FRONTEND=noninteractive
ARG DELVE_VERSION=v1.28.0
ARG GO_SHA256_AMD64=174b28eaedab04ef98bf14ee72d24122d14f66fcde618c76028b61d9f88fff91
ARG GO_SHA256_ARM64=6646f0fca41f88090aef3ebbfc2b93a80b33c329f16f8a140302809eea0ebbdb
ARG GO_VERSION=1.27.5
ARG GOLANGCI_LINT_SHA256_AMD64=9bb2f6f4a1d527a30f4dbf185efcb6435e86578f3bef62eb0a476467ca15e758
ARG GOLANGCI_LINT_SHA256_ARM64=528fd13315d32c624407cbd1f8e0193cbb469c3911ff5c998fbc5a40091e1066
ARG GOLANGCI_LINT_VERSION=2.16.0
ARG GOPLS_VERSION=v0.25.0
ARG GOVULNCHECK_VERSION=v1.11.0
ARG PROTOC_GEN_GO_GRPC_VERSION=v1.6.2
ARG PROTOC_GEN_GO_VERSION=v1.36.12
ARG PYTEST_VERSION=9.2.0
ARG STATICCHECK_VERSION=2026.2.2
ARG TYPST_SHA256_AMD64=a6d077d0a95eed5a2eba715b2dae06be954f624ccbf85758a03f389ded33118c
ARG TYPST_SHA256_ARM64=5aa8d74a3d906e60ea12a66ac2f37f8eef1b14cbad7182a745e393a10c23dcee
ARG TYPST_VERSION=0.15.1
ARG UBUNTU_SNAPSHOT=20261220T000000Z

# ----------------------------------------------------------------------------
# Environment variables (alphabetized)
# ----------------------------------------------------------------------------
ENV LANG=en_US.UTF-8 \
    LANGUAGE=en_US:en \
    LC_ALL=en_US.UTF-8 \
    PATH=/usr/local/go/bin:/usr/local/bin:${PATH} \
    SHELL=/usr/bin/zsh \
    TERM=xterm-256color \
    TZ=UTC

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# ----------------------------------------------------------------------------
# APT snapshot (reproducible package versions on amd64 and arm64)
# ----------------------------------------------------------------------------
# - The snapshot service is HTTPS-only, so ca-certificates is installed from
#   the live archive first.
# - On Ubuntu 24.04, arm64 packages are served from ports.ubuntu.com, which
#   the snapshot service does not cover, and the live archive.ubuntu.com has
#   no arm64 indexes for noble. The Ada image's APT::Snapshot setting
#   (Ubuntu 26.04) therefore does not apply here; instead every source is
#   pointed directly at the dated snapshot of the main archive, which serves
#   both architectures.
# - The snapshot sources stay in the image, so packages installed later with
#   apt match the image. To use the live archive instead, copy
#   /usr/share/doc/dev-containers/ubuntu.sources.live over
#   /etc/apt/sources.list.d/ubuntu.sources.
# - Each image also records its exact package list in
#   /usr/share/doc/dev-containers/packages-<arch>.txt.
# ----------------------------------------------------------------------------
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends ca-certificates; \
    install -d -m 0755 /usr/share/doc/dev-containers; \
    cp /etc/apt/sources.list.d/ubuntu.sources /usr/share/doc/dev-containers/ubuntu.sources.live; \
    sed -i -E "s#^URIs: .*#URIs: https://snapshot.ubuntu.com/ubuntu/${UBUNTU_SNAPSHOT}/#" \
        /etc/apt/sources.list.d/ubuntu.sources; \
    rm -rf /var/lib/apt/lists/*

# ----------------------------------------------------------------------------
# Base packages (alphabetized)
# ----------------------------------------------------------------------------
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    bzip2 \
    ca-certificates \
    curl \
    fd-find \
    file \
    fzf \
    git \
    gnupg \
    gosu \
    jq \
    less \
    locales \
    lsof \
    make \
    nano \
    neovim \
    openssh-client \
    patch \
    pkg-config \
    procps \
    protobuf-compiler \
    python3 \
    python3-dev \
    python3-pip \
    python3-venv \
    ripgrep \
    rsync \
    software-properties-common \
    strace \
    sudo \
    tzdata \
    unzip \
    vim \
    wget \
    xz-utils \
    zip \
    zsh \
    zsh-autosuggestions \
    zsh-syntax-highlighting \
 && locale-gen en_US.UTF-8 \
 && update-locale LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8 \
 && rm -rf /var/lib/apt/lists/*

# ----------------------------------------------------------------------------
# Install Go from official tarball (arch-aware, SHA256 verified)
# ----------------------------------------------------------------------------
RUN ARCH=$(dpkg --print-architecture) \
 && if [ "$ARCH" = "amd64" ]; then GO_SHA256="${GO_SHA256_AMD64}"; \
    elif [ "$ARCH" = "arm64" ]; then GO_SHA256="${GO_SHA256_ARM64}"; \
    else echo "Unsupported architecture: $ARCH" && exit 1; fi \
 && wget -qO /tmp/go.tar.gz \
    "https://go.dev/dl/go${GO_VERSION}.linux-${ARCH}.tar.gz" \
 && echo "${GO_SHA256}  /tmp/go.tar.gz" | sha256sum -c - \
 && tar -C /usr/local -xzf /tmp/go.tar.gz \
 && rm /tmp/go.tar.gz

# ----------------------------------------------------------------------------
# Install Bazelisk (as /usr/local/bin/bazel for seamless Bzlmod workflows)
# ----------------------------------------------------------------------------
RUN ARCH=$(dpkg --print-architecture) \
 && if [ "$ARCH" = "amd64" ]; then BAZELISK_SHA256="${BAZELISK_SHA256_AMD64}"; \
    elif [ "$ARCH" = "arm64" ]; then BAZELISK_SHA256="${BAZELISK_SHA256_ARM64}"; \
    else echo "Unsupported architecture: $ARCH" && exit 1; fi \
 && wget -qO /usr/local/bin/bazel \
    "https://github.com/bazelbuild/bazelisk/releases/download/${BAZELISK_VERSION}/bazelisk-linux-${ARCH}" \
 && echo "${BAZELISK_SHA256}  /usr/local/bin/bazel" | sha256sum -c - \
 && chmod +x /usr/local/bin/bazel

# ----------------------------------------------------------------------------
# Install buf (protobuf linting, formatting, breaking change detection)
# ----------------------------------------------------------------------------
RUN ARCH=$(dpkg --print-architecture) \
 && if [ "$ARCH" = "amd64" ]; then BUF_ARCH="x86_64"; BUF_SHA256="${BUF_SHA256_AMD64}"; \
    elif [ "$ARCH" = "arm64" ]; then BUF_ARCH="aarch64"; BUF_SHA256="${BUF_SHA256_ARM64}"; \
    else echo "Unsupported architecture: $ARCH" && exit 1; fi \
 && wget -qO /usr/local/bin/buf \
    "https://github.com/bufbuild/buf/releases/download/v${BUF_VERSION}/buf-Linux-${BUF_ARCH}" \
 && echo "${BUF_SHA256}  /usr/local/bin/buf" | sha256sum -c - \
 && chmod +x /usr/local/bin/buf

# ----------------------------------------------------------------------------
# Install Go development tools (system-wide to /usr/local/bin)
#
# Versions are pinned via ARG; the go command verifies every module download
# against the checksum database (sum.golang.org), so no separate SHA256 is
# required. GOTOOLCHAIN=local makes a tool that needs a newer Go fail the
# build instead of silently downloading another toolchain.
# ----------------------------------------------------------------------------
RUN export GOBIN=/usr/local/bin GOPATH=/tmp/go-build GOCACHE=/tmp/go-cache GOTOOLCHAIN=local \
 && go install "golang.org/x/tools/gopls@${GOPLS_VERSION}" \
 && go install "github.com/go-delve/delve/cmd/dlv@${DELVE_VERSION}" \
 && go install "honnef.co/go/tools/cmd/staticcheck@${STATICCHECK_VERSION}" \
 && go install "golang.org/x/vuln/cmd/govulncheck@${GOVULNCHECK_VERSION}" \
 && go install "google.golang.org/protobuf/cmd/protoc-gen-go@${PROTOC_GEN_GO_VERSION}" \
 && go install "google.golang.org/grpc/cmd/protoc-gen-go-grpc@${PROTOC_GEN_GO_GRPC_VERSION}" \
 && rm -rf /tmp/go-build /tmp/go-cache

# ----------------------------------------------------------------------------
# Install golangci-lint (release tarball, SHA256-verified)
# ----------------------------------------------------------------------------
RUN ARCH=$(dpkg --print-architecture) \
 && if [ "$ARCH" = "amd64" ]; then GOLANGCI_LINT_SHA256="${GOLANGCI_LINT_SHA256_AMD64}"; \
    elif [ "$ARCH" = "arm64" ]; then GOLANGCI_LINT_SHA256="${GOLANGCI_LINT_SHA256_ARM64}"; \
    else echo "Unsupported architecture: $ARCH" && exit 1; fi \
 && wget -qO /tmp/golangci-lint.tar.gz \
    "https://github.com/golangci/golangci-lint/releases/download/v${GOLANGCI_LINT_VERSION}/golangci-lint-${GOLANGCI_LINT_VERSION}-linux-${ARCH}.tar.gz" \
 && echo "${GOLANGCI_LINT_SHA256}  /tmp/golangci-lint.tar.gz" | sha256sum -c - \
 && tar -xzf /tmp/golangci-lint.tar.gz -C /tmp \
 && install -m 0755 "/tmp/golangci-lint-${GOLANGCI_LINT_VERSION}-linux-${ARCH}/golangci-lint" /usr/local/bin/ \
 && rm -rf /tmp/golangci-lint*

# ----------------------------------------------------------------------------
# No built-in human account
# ----------------------------------------------------------------------------
# The Ubuntu base image ships an "ubuntu" account and group (ID 1000). Both
# are removed: the image contains no human account. At startup,
# entrypoint.sh creates exactly one account from the required HOST_USER,
# HOST_UID, and HOST_GID.
# ----------------------------------------------------------------------------
RUN set -eux; \
    if getent passwd ubuntu >/dev/null; then userdel --remove ubuntu 2>/dev/null || userdel ubuntu; fi; \
    if getent group ubuntu >/dev/null; then groupdel ubuntu; fi; \
    rm -rf /home/ubuntu; \
    install -d -m 0755 /etc/dev-containers; \
    echo /usr/bin/pip3 > /etc/dev-containers/sudo-commands

# ----------------------------------------------------------------------------
# License
# ----------------------------------------------------------------------------
COPY LICENSE /usr/share/doc/dev-containers/LICENSE

# ----------------------------------------------------------------------------
# Shell template for the runtime account (/etc/skel)
# ----------------------------------------------------------------------------
RUN mkdir -p /etc/skel/.docker/completions /etc/skel/.local/bin
COPY go/.zshrc /etc/skel/.zshrc

# ----------------------------------------------------------------------------
# Verify toolchain installation
# ----------------------------------------------------------------------------
RUN echo "" \
 && echo "=== Go toolchain ===" \
 && go version \
 && echo "" \
 && echo "=== Go tools ===" \
 && gopls version 2>&1 | head -1 \
 && dlv version 2>&1 | head -1 \
 && staticcheck --version \
 && go version -m /usr/local/bin/govulncheck | grep -E '^[[:space:]]+mod[[:space:]]' \
 && golangci-lint --version 2>&1 | head -1 \
 && echo "" \
 && echo "=== Protobuf ===" \
 && protoc --version \
 && which protoc-gen-go \
 && which protoc-gen-go-grpc \
 && buf --version \
 && echo "" \
 && echo "=== Build system ===" \
 && file /usr/local/bin/bazel

# ----------------------------------------------------------------------------
# Install entrypoint and set runtime defaults
# ----------------------------------------------------------------------------
USER root

# ----------------------------------------------------------------------------
# Python packages (pytest for test automation)
# ----------------------------------------------------------------------------
RUN pip3 install --no-cache-dir --break-system-packages "pytest==${PYTEST_VERSION}"

# ----------------------------------------------------------------------------
# Typst (formal document compiler), per architecture
# ----------------------------------------------------------------------------
RUN set -eux; \
    case "$(uname -m)" in \
      x86_64)  TYPST_ARCH="x86_64"  ; TYPST_SHA256="${TYPST_SHA256_AMD64}" ;; \
      aarch64) TYPST_ARCH="aarch64" ; TYPST_SHA256="${TYPST_SHA256_ARM64}" ;; \
      *) echo "Unsupported architecture: $(uname -m)" >&2; exit 1 ;; \
    esac; \
    cd /tmp; \
    TYPST_TAR="typst-${TYPST_ARCH}-unknown-linux-musl.tar.xz"; \
    wget -q "https://github.com/typst/typst/releases/download/v${TYPST_VERSION}/${TYPST_TAR}"; \
    echo "${TYPST_SHA256}  ${TYPST_TAR}" | sha256sum -c -; \
    tar xf "${TYPST_TAR}"; \
    install -m 0755 "typst-${TYPST_ARCH}-unknown-linux-musl/typst" /usr/local/bin/typst; \
    rm -rf /tmp/typst-*; \
    typst --version

# ----------------------------------------------------------------------------
# Record the exact package list for this architecture
# ----------------------------------------------------------------------------
RUN dpkg-query -W -f '${Package}\t${Version}\t${Architecture}\n' \
      > "/usr/share/doc/dev-containers/packages-$(dpkg --print-architecture).txt"

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

WORKDIR /workspace

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["/usr/bin/zsh", "-l"]
