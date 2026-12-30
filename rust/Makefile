# ============================================================================
# Makefile
# ============================================================================
# Copyright (c) 2026 Michael Gardner, A Bit of Help, Inc.
# SPDX-License-Identifier: BSD-3-Clause
# See LICENSE file in the project root.
# ============================================================================
#
# Thin wrapper for the Rust image in dev_containers.
# Sets Rust-specific variables, then includes the shared Makefile.common.
# ============================================================================

.DEFAULT_GOAL := help

# ----------------------------------------------------------------------------
# Language / project settings
# ----------------------------------------------------------------------------
LANG_DIR     := rust
IMAGE_NAME   := dev-container-rust
PROJECT_NAME ?= dev_containers

# ----------------------------------------------------------------------------
# Include shared targets
# ----------------------------------------------------------------------------
_THIS_DIR := $(dir $(abspath $(lastword $(MAKEFILE_LIST))))
include $(_THIS_DIR)/../Makefile.common

# ----------------------------------------------------------------------------
# Help
# ----------------------------------------------------------------------------
.PHONY: help
help:
	@echo "Image (Dockerfile — rustup stable, cargo-binstall tools — amd64 + arm64):"
	@echo "  pull                 Pull the image from GHCR"
	@echo "  build                Build the image"
	@echo "  build-no-cache       Build the image without cache"
	@echo "  run                  Run the image interactively"
	@echo "  run-shell            Open zsh in the user home directory"
	@echo "  test                 Smoke test (nerdctl rootless)"
	@echo "  test-docker          Smoke test (docker rootful)"
	@echo "  test-podman          Smoke test (podman rootless)"
	@echo "  test-doc-tools       Document and contract tool checks (tests/doc-tools.sh)"
	@echo "  test-teensy41        Build-only Teensy 4.1 Rust .hex smoke test"
	@echo "  test-teensy41-docker Build-only Teensy 4.1 smoke test with docker"
	@echo "  test-teensy41-podman Build-only Teensy 4.1 smoke test with podman"
	@echo "  clean-teensy41       Remove Teensy 4.1 example build outputs"
	@echo "  save                 Save the image to dist/"
	@echo "  show-tags            Show suggested tags"
	@echo "  tag-version          Tag local image with Rust version"
	@echo "  tag-latest           Tag local image as latest"
	@echo ""
	@echo "Docker convenience aliases:"
	@echo "  docker-pull          Pull the image with docker"
	@echo "  docker-build         Build the image with docker"
	@echo "  docker-run           Run the image with docker"
	@echo ""
	@echo "Podman convenience aliases:"
	@echo "  podman-pull          Pull the image with podman"
	@echo "  podman-build         Build the image with podman"
	@echo "  podman-run           Run with podman (--userns=keep-id --user 0:0)"
	@echo ""
	@echo "General:"
	@echo "  inspect              Show configured image and runtime settings"
	@echo "  clean                Remove build artifacts (dist/, archives)"
	@echo "  compress             Create a compressed source archive from HEAD"
	@echo ""
	@echo "Variables:"
	@echo "  CONTAINER_CLI        Container CLI (auto-detected; override with CONTAINER_CLI=docker)"
	@echo "  SCRIPTS_PYTHON       Path to hybrid_scripts_python (auto-detected; override with HYBRID_SCRIPTS_PYTHON=...)"
	@echo "  HOST_USER            Host username (default: $$(whoami))"
	@echo "  HOST_UID             Host user ID (default: $$(id -u))"
	@echo "  HOST_GID             Host group ID (default: $$(id -g))"

# ----------------------------------------------------------------------------
# Test scripts
# ----------------------------------------------------------------------------
EXAMPLE_DIR := examples/hello_rust
TEENSY41_EXAMPLE_DIR := examples/teensy41_blink

define TEST_SCRIPT
set -e
echo "=== Environment ==="
echo "USER=$$(whoami) UID=$$(id -u) GID=$$(id -g) HOME=$$HOME"
echo "DISPLAY_USER=$$DISPLAY_USER"
echo "CONTAINER_RUNTIME=$$CONTAINER_RUNTIME"
echo "CARGO_HOME=$$CARGO_HOME"
test -w "$$CARGO_HOME"
echo ""
echo "=== Compile test (cargo build) ==="
cargo build 2>&1
echo ""
echo "=== Run test ==="
cargo run 2>&1
echo ""
echo "=== Toolchain versions ==="
rustc --version
cargo --version
rustup target list --installed
probe-rs --version
cargo audit --version
cargo deny --version
mold --version
musl-gcc --version | head -1
arm-linux-gnueabihf-gcc --version | head -1
check_teensy41_loader() {
    local status
    if teensy_loader_cli --list-mcus > /tmp/teensy_mcus.txt 2>&1; then
        status=0
    else
        status=$$?
    fi
    if [ "$$status" -ne 0 ] && [ "$$status" -ne 1 ]; then
        cat /tmp/teensy_mcus.txt >&2
        return "$$status"
    fi
    if ! grep -Fxq " - TEENSY41" /tmp/teensy_mcus.txt; then
        echo "TEENSY41 not found in teensy_loader_cli --list-mcus output" >&2
        cat /tmp/teensy_mcus.txt >&2
        return 1
    fi
    rm -f /tmp/teensy_mcus.txt
}
check_teensy41_loader
echo "=== Test passed ==="
endef
export TEST_SCRIPT

define TEENSY41_TEST_SCRIPT
set -e
echo "=== Teensy 4.1 toolchain ==="
rustc --version
cargo --version
cargo objcopy --version
echo "CARGO_HOME=$$CARGO_HOME"
test -w "$$CARGO_HOME"
rustup target list --installed | grep -q thumbv7em-none-eabihf
check_teensy41_loader() {
    local status
    if teensy_loader_cli --list-mcus > /tmp/teensy_mcus.txt 2>&1; then
        status=0
    else
        status=$$?
    fi
    if [ "$$status" -ne 0 ] && [ "$$status" -ne 1 ]; then
        cat /tmp/teensy_mcus.txt >&2
        return "$$status"
    fi
    if ! grep -Fxq " - TEENSY41" /tmp/teensy_mcus.txt; then
        echo "TEENSY41 not found in teensy_loader_cli --list-mcus output" >&2
        cat /tmp/teensy_mcus.txt >&2
        return 1
    fi
    rm -f /tmp/teensy_mcus.txt
}
check_teensy41_loader
echo ""
echo "=== Build Teensy 4.1 HEX ==="
cargo objcopy --release -- -O ihex teensy41_blink.hex
test -s teensy41_blink.hex
ls -lh teensy41_blink.hex
echo "=== Teensy 4.1 test passed ==="
endef
export TEENSY41_TEST_SCRIPT

# ----------------------------------------------------------------------------
# Teensy 4.1 smoke test
# ----------------------------------------------------------------------------
.PHONY: test-teensy41
test-teensy41:
	$(CONTAINER_CLI) run --rm \
		-e HOST_UID=$(HOST_UID) \
		-e HOST_GID=$(HOST_GID) \
		-e HOST_USER=$(HOST_USER) \
		-v "$(REPO_ROOT)$(LANG_DIR)":/workspace \
		-w /workspace/$(TEENSY41_EXAMPLE_DIR) \
		$(IMAGE_NAME) \
		bash -c "$$TEENSY41_TEST_SCRIPT"

.PHONY: test-teensy41-docker
test-teensy41-docker:
	docker run --rm \
		-e HOST_UID=$(HOST_UID) \
		-e HOST_GID=$(HOST_GID) \
		-e HOST_USER=$(HOST_USER) \
		-v "$(REPO_ROOT)$(LANG_DIR)":/workspace \
		-w /workspace/$(TEENSY41_EXAMPLE_DIR) \
		$(IMAGE_NAME) \
		bash -c "$$TEENSY41_TEST_SCRIPT"

.PHONY: test-teensy41-podman
test-teensy41-podman:
	podman run --rm \
		--userns=keep-id --user 0:0 \
		-e HOST_UID=$(HOST_UID) \
		-e HOST_GID=$(HOST_GID) \
		-e HOST_USER=$(HOST_USER) \
		-v "$(REPO_ROOT)$(LANG_DIR)":/workspace \
		-w /workspace/$(TEENSY41_EXAMPLE_DIR) \
		$(IMAGE_NAME) \
		bash -c "$$TEENSY41_TEST_SCRIPT"


.PHONY: clean-teensy41
clean-teensy41:
	rm -rf "$(REPO_ROOT)$(LANG_DIR)/$(TEENSY41_EXAMPLE_DIR)/target"
	rm -f "$(REPO_ROOT)$(LANG_DIR)/$(TEENSY41_EXAMPLE_DIR)"/*.hex
	rm -f "$(REPO_ROOT)$(LANG_DIR)/$(TEENSY41_EXAMPLE_DIR)"/*.bin
	rm -f "$(REPO_ROOT)$(LANG_DIR)/$(TEENSY41_EXAMPLE_DIR)"/*.elf
	rm -f "$(REPO_ROOT)$(LANG_DIR)/$(TEENSY41_EXAMPLE_DIR)"/*.map

# ----------------------------------------------------------------------------
# Image management
# ----------------------------------------------------------------------------
.PHONY: save
save:
	mkdir -p dist
	$(CONTAINER_CLI) save -o dist/$(IMAGE_NAME).tar $(IMAGE_NAME)

.PHONY: show-tags
show-tags:
	@echo "$(IMAGE_REF):latest"
	@echo "$(IMAGE_REF):rust-stable"

.PHONY: tag-version
tag-version:
	$(CONTAINER_CLI) tag $(IMAGE_NAME) $(IMAGE_REF):rust-stable
