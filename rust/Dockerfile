# syntax=docker/dockerfile:1.7
# ============================================================================
# Dockerfile
# ============================================================================
# Copyright (c) 2025 Michael Gardner, A Bit of Help, Inc.
# SPDX-License-Identifier: BSD-3-Clause
# See LICENSE file in the project root.
# ============================================================================
#
# Rust Development Container
#
# Repository: dev_containers
# Docker Image: ghcr.io/abitofhelp/dev-container-rust
#
# This Dockerfile uses Ubuntu 24.04 as the base image and adds:
#   - Rust stable toolchain via rustup (rustc, cargo, rustfmt, clippy,
#     rust-src, rust-analyzer, llvm-tools-preview)
#   - Static musl targets (x86_64/aarch64-unknown-linux-musl) with musl-tools
#   - Embedded bare-metal targets (including Teensy 4.1 / Cortex-M7)
#   - ARM Cortex-A Linux cross-compilation target
#   - cargo-binstall for fast binary installs
#   - probe-rs for embedded flashing and debugging
#   - cargo-binutils for cargo objcopy / .hex generation
#   - teensy_loader_cli for PJRC Teensy programming
#   - cargo-generate, cargo-expand, sccache
#   - cargo-audit and cargo-deny for dependency auditing
#   - mold fast linker
#
# Single image only. Ubuntu 24.04's apt Rust is 1.75, far behind stable
# 1.85+. The supply-chain-auditability argument for a system-only image
# does not hold when the language version gap is this large. Rustup is
# the standard Rust installation method.
#
# Purpose
# -------
# Reproducible development environment for:
#   - Desktop Rust development (stable toolchain)
#   - Embedded Rust development (ARM Cortex-M bare-metal, ARM Cortex-A Linux,
#     and Teensy 4.1 / NXP i.MX RT1062 Cortex-M7)
#   - Build tools: cargo, mold linker, sccache (opt-in)
#   - Static analysis: clippy, rustfmt
#   - Supply chain: cargo-audit (RustSec advisories), cargo-deny (licenses,
#     bans, advisories, sources)
#   - Static Linux binaries: musl targets; crates with C code (for example,
#     aws-lc-sys) compile it with musl-gcc for the native architecture
#   - Python 3 + venv
#   - Zsh interactive shell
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
# nerdctl build -t dev-container-rust .
#
# Run example:
# nerdctl run -it --rm \
#   -e HOST_UID=$(id -u) \
#   -e HOST_GID=$(id -g) \
#   -e HOST_USER=$(whoami) \
#   -v "$(pwd)":/workspace \
#   -w /workspace \
#   dev-container-rust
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
# - Rust uses the same compiler for desktop and embedded development — you
#   just add cross-compilation targets via `rustup target add`. No separate
#   cross-compiler (like arm-none-eabi-gcc) is needed for bare-metal targets.
#
# ============================================================================
# Pinned by digest for reproducibility (multi-architecture index). Update:
#   docker buildx imagetools inspect ubuntu:24.04
FROM ubuntu:24.04@sha256:541f4bc68ba6724c7bbf055e3f8e9fd1be134f690a5521a22e7904249ed82f09

# ----------------------------------------------------------------------------
# Build arguments (alphabetized)
# ----------------------------------------------------------------------------
ARG CARGO_AUDIT_VERSION=0.23.0
ARG CARGO_BINSTALL_SHA256_AMD64=de50c507b1af1c336d4d2f509af572a432a635d5555168d9990648a537ad4e1a
ARG CARGO_BINSTALL_SHA256_ARM64=73c7779ddadec62e9186622613e2ac6c3afa5501b7dfbbefe06c095e053a54b9
ARG CARGO_BINSTALL_VERSION=1.31.0
ARG CARGO_BINUTILS_VERSION=0.4.0
ARG CARGO_DENY_VERSION=0.22.3
ARG CARGO_EXPAND_VERSION=1.0.132
ARG CARGO_GENERATE_VERSION=0.26.1
ARG DEBIAN_FRONTEND=noninteractive
ARG PROBE_RS_TOOLS_VERSION=0.32.0
ARG PYTEST_VERSION=9.2.0
ARG RUST_VERSION=1.101.0
ARG RUSTUP_INIT_SHA256_AMD64=dd881cd289f588cae10e098b675fe77e2dc66cba7246a2ef2381f33a0f363c13
ARG RUSTUP_INIT_SHA256_ARM64=62688ed6e38d7331725d3d7d6029811188350be85d74f07f6edf22929a8a9125
ARG RUSTUP_VERSION=1.29.4
ARG SCCACHE_VERSION=0.23.0
ARG TYPST_SHA256_AMD64=a6d077d0a95eed5a2eba715b2dae06be954f624ccbf85758a03f389ded33118c
ARG TYPST_SHA256_ARM64=5aa8d74a3d906e60ea12a66ac2f37f8eef1b14cbad7182a745e393a10c23dcee
ARG TYPST_VERSION=0.15.1

# ----------------------------------------------------------------------------
# Environment variables (alphabetized)
# ----------------------------------------------------------------------------
# Build-time Cargo home. The runtime entrypoint overrides CARGO_HOME to
# ${HOME}/.cargo so registries, git checkouts, and user-installed cargo tools
# are writable by the runtime account.
ENV CARGO_HOME=/opt/cargo \
    LANG=en_US.UTF-8 \
    LANGUAGE=en_US:en \
    LC_ALL=en_US.UTF-8 \
    PATH="/opt/cargo/bin:/usr/local/bin:${PATH}" \
    RUSTUP_HOME=/opt/rustup \
    SHELL=/usr/bin/zsh \
    TERM=xterm-256color \
    TZ=UTC

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# ----------------------------------------------------------------------------
# Base packages (alphabetized)
# ----------------------------------------------------------------------------
RUN apt-get update && apt-get install -y --no-install-recommends \
    # ------------------------------------------------------------------
    # Build essentials (for C deps like openssl-sys, ring, etc.)
    # ------------------------------------------------------------------
    build-essential \
    libssl-dev \
    pkg-config \
    # ------------------------------------------------------------------
    # Debuggers
    # ------------------------------------------------------------------
    gdb \
    lldb \
    valgrind \
    # ------------------------------------------------------------------
    # Embedded: ARM Cortex-A Linux cross-compiler (STM32MP1)
    # ------------------------------------------------------------------
    gcc-arm-linux-gnueabihf \
    libc6-dev-armhf-cross \
    # ------------------------------------------------------------------
    # Embedded: hardware debug and board programming tools
    # ------------------------------------------------------------------
    gdb-multiarch \
    teensy-loader-cli \
    # ------------------------------------------------------------------
    # Fast linker
    # ------------------------------------------------------------------
    mold \
    # ------------------------------------------------------------------
    # Static Linux binaries: musl C toolchain (musl-gcc) for crates that
    # compile C code, such as aws-lc-sys, ring, and zstd-sys
    # ------------------------------------------------------------------
    musl-dev \
    musl-tools \
    # ------------------------------------------------------------------
    # General development tools
    # ------------------------------------------------------------------
    bzip2 \
    ca-certificates \
    curl \
    fd-find \
    file \
    fzf \
    git \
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
    procps \
    python3 \
    python3-dev \
    python3-pip \
    python3-venv \
    ripgrep \
    rsync \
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
# Rustup + pinned toolchain
#
# rustup-init is pinned by version and verified by SHA-256 (published at
# static.rust-lang.org/rustup/archive/<version>/<target>/rustup-init.sha256).
# rustup verifies downloaded toolchain components against the SHA-256 sums in
# the signed channel manifest. The default profile includes rustc, cargo,
# rustfmt, clippy, and rust-docs.
#
# Cross-compilation targets are added in the same layer, so the permission
# fix-up at the end does not copy the whole toolchain into a second layer.
#
# thumbv7em-none-eabihf is the Rust target used by Teensy 4.1's
# NXP i.MX RT1062 ARM Cortex-M7 with hardware floating point.
#
# The musl targets build static Linux binaries. Pure-Rust crates build for
# either musl target; crates that compile C code need musl-gcc, which
# musl-tools provides for the native architecture only.
# ----------------------------------------------------------------------------
RUN set -eux; \
    case "$(uname -m)" in \
      x86_64)  RUSTUP_TRIPLE="x86_64-unknown-linux-gnu"  ; RUSTUP_INIT_SHA256="${RUSTUP_INIT_SHA256_AMD64}" ;; \
      aarch64) RUSTUP_TRIPLE="aarch64-unknown-linux-gnu" ; RUSTUP_INIT_SHA256="${RUSTUP_INIT_SHA256_ARM64}" ;; \
      *) echo "Unsupported architecture: $(uname -m)" >&2; exit 1 ;; \
    esac; \
    wget -qO /tmp/rustup-init \
        "https://static.rust-lang.org/rustup/archive/${RUSTUP_VERSION}/${RUSTUP_TRIPLE}/rustup-init"; \
    echo "${RUSTUP_INIT_SHA256}  /tmp/rustup-init" | sha256sum -c -; \
    chmod 0755 /tmp/rustup-init; \
    /tmp/rustup-init -y --no-modify-path --default-toolchain "${RUST_VERSION}" --profile default; \
    rm -f /tmp/rustup-init; \
    rustup component add rust-src rust-analyzer llvm-tools-preview; \
    rustup target add \
        aarch64-unknown-linux-musl \
        x86_64-unknown-linux-musl \
        thumbv6m-none-eabi \
        thumbv7m-none-eabi \
        thumbv7em-none-eabi \
        thumbv7em-none-eabihf \
        thumbv8m.main-none-eabihf \
        armv7-unknown-linux-gnueabihf; \
    chmod -R a+rX /opt/rustup /opt/cargo

# ----------------------------------------------------------------------------
# cargo-binstall (release tarball, SHA256-verified)
# ----------------------------------------------------------------------------
RUN ARCH=$(dpkg --print-architecture) \
 && if [ "$ARCH" = "amd64" ]; then CARGO_BINSTALL_ARCH="x86_64"; CARGO_BINSTALL_SHA256="${CARGO_BINSTALL_SHA256_AMD64}"; \
    elif [ "$ARCH" = "arm64" ]; then CARGO_BINSTALL_ARCH="aarch64"; CARGO_BINSTALL_SHA256="${CARGO_BINSTALL_SHA256_ARM64}"; \
    else echo "Unsupported architecture: $ARCH" && exit 1; fi \
 && wget -qO /tmp/cargo-binstall.tgz \
    "https://github.com/cargo-bins/cargo-binstall/releases/download/v${CARGO_BINSTALL_VERSION}/cargo-binstall-${CARGO_BINSTALL_ARCH}-unknown-linux-musl.tgz" \
 && echo "${CARGO_BINSTALL_SHA256}  /tmp/cargo-binstall.tgz" | sha256sum -c - \
 && tar -xzf /tmp/cargo-binstall.tgz -C /tmp \
 && install -m 0755 /tmp/cargo-binstall /opt/cargo/bin/cargo-binstall \
 && rm -f /tmp/cargo-binstall /tmp/cargo-binstall.tgz \
 && chmod -R a+rX /opt/cargo

# ----------------------------------------------------------------------------
# Cargo tools (via binstall, versions pinned)
#
# cargo binstall downloads pre-built binaries published by each crate's
# upstream release; cargo verifies crate metadata against crates.io.
# ----------------------------------------------------------------------------
RUN cargo binstall -y --no-symlinks \
    "cargo-audit@${CARGO_AUDIT_VERSION}" \
    "cargo-deny@${CARGO_DENY_VERSION}" \
    "probe-rs-tools@${PROBE_RS_TOOLS_VERSION}" \
    "cargo-binutils@${CARGO_BINUTILS_VERSION}" \
    "cargo-generate@${CARGO_GENERATE_VERSION}" \
    "cargo-expand@${CARGO_EXPAND_VERSION}" \
    "sccache@${SCCACHE_VERSION}" \
 && chmod -R a+rX /opt/cargo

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
COPY rust/.zshrc /etc/skel/.zshrc

# ----------------------------------------------------------------------------
# Verify toolchain installation
# ----------------------------------------------------------------------------
RUN echo "" \
 && echo "=== Rust toolchain ===" \
 && rustc --version \
 && cargo --version \
 && rustfmt --version \
 && cargo clippy --version \
 && test -d "$(rustc --print sysroot)/lib/rustlib/src/rust/library" \
 && rust-analyzer --version \
 && cargo objcopy --version \
 && echo "" \
 && echo "=== Installed targets ===" \
 && rustup target list --installed \
 && echo "" \
 && echo "=== Cargo tools ===" \
 && cargo audit --version \
 && cargo deny --version \
 && probe-rs --version \
 && cargo-generate --version \
 && cargo-expand --version \
 && sccache --version \
 && echo "" \
 && echo "=== System tools ===" \
 && mold --version \
 && musl-gcc --version | head -1 \
 && arm-linux-gnueabihf-gcc --version | head -1 \
 && gdb-multiarch --version | head -1 \
 && echo "" \
 && echo "=== Teensy loader support ===" \
 && { teensy_loader_cli --list-mcus > /tmp/teensy_mcus.txt 2>&1; status=$?; \
      if [ "$status" -ne 0 ] && [ "$status" -ne 1 ]; then \
          cat /tmp/teensy_mcus.txt >&2; exit "$status"; \
      fi; } \
 && { grep -Fxq ' - TEENSY41' /tmp/teensy_mcus.txt || \
      { echo "TEENSY41 not found in teensy_loader_cli --list-mcus output" >&2; \
        cat /tmp/teensy_mcus.txt >&2; exit 1; }; } \
 && rm -f /tmp/teensy_mcus.txt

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

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

WORKDIR /workspace

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["/usr/bin/zsh", "-l"]
