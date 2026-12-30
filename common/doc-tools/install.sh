#!/usr/bin/env bash
# ============================================================================
# install.sh — install the shared document and contract tools in an image
# ============================================================================
# Copyright (c) 2026 Michael Gardner, A Bit of Help, Inc.
# SPDX-License-Identifier: BSD-3-Clause
# See LICENSE file in the project root.
# ============================================================================
#
# Usage (as root, during docker build):
#   install.sh [amd64|arm64]
#
# The architecture defaults to `dpkg --print-architecture`.  Dockerfiles
# pass BuildKit's TARGETARCH.
#
# Installs, at the versions pinned beside this script:
#   - Typst (formal documents), /usr/local/bin/typst;
#   - PlantUML (diagrams), the native build with no JVM, in /opt/plantuml,
#     linked from /usr/local/bin/plantuml;
#   - Graphviz, fontconfig, and fonts-dejavu-core from the image's APT
#     sources (PlantUML needs Graphviz for most layouts and the fonts for
#     text metrics);
#   - vacuum (OpenAPI linter with Spectral-compatible rulesets),
#     /usr/local/bin/vacuum;
#   - a Python virtual environment at /opt/venv with requirements.txt,
#     constrained by constraints.txt, read-only for the session user.
#
# Every download is verified by SHA-256.  /opt/venv/bin/pip and pip3 are
# added to /etc/dev-containers/sudo-commands, which entrypoint.sh turns into
# the session user's sudo rule.  An existing /opt/venv is reused.
#
# Requirements in the image: bash, ca-certificates, wget, unzip, xz-utils,
# python3, and python3-venv.
# ============================================================================

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly HERE
readonly VENV=/opt/venv
readonly SUDO_COMMANDS_FILE=/etc/dev-containers/sudo-commands

# shellcheck source=versions.env
. "${HERE}/versions.env"

die() {
    echo "doc-tools: $*" >&2
    exit 1
}

# ----------------------------------------------------------------------------
# Architecture
# ----------------------------------------------------------------------------
ARCH="${1:-}"
[ -n "${ARCH}" ] || ARCH="$(dpkg --print-architecture)"

case "${ARCH}" in
    amd64 | x86_64)
        TYPST_ARCH=x86_64 ; TYPST_SHA256="${TYPST_SHA256_AMD64}"
        PLANTUML_ARCH=amd64 ; PLANTUML_SHA256="${PLANTUML_SHA256_AMD64}"
        VACUUM_ARCH=x86_64 ; VACUUM_SHA256="${VACUUM_SHA256_AMD64}"
        ;;
    arm64 | aarch64)
        TYPST_ARCH=aarch64 ; TYPST_SHA256="${TYPST_SHA256_ARM64}"
        PLANTUML_ARCH=arm64 ; PLANTUML_SHA256="${PLANTUML_SHA256_ARM64}"
        VACUUM_ARCH=arm64 ; VACUUM_SHA256="${VACUUM_SHA256_ARM64}"
        ;;
    *)
        die "The architecture '${ARCH}' is not supported; use amd64 or arm64."
        ;;
esac

WORK="$(mktemp -d)"
trap 'rm -rf "${WORK}"' EXIT

# fetch <url> <sha256>: download into WORK, verify, and set FETCHED to the
# file's path.  (Not a command substitution, so that errexit applies.)
fetch() {
    FETCHED="${WORK}/${1##*/}"
    wget -q -O "${FETCHED}" "$1"
    echo "$2  ${FETCHED}" | sha256sum -c -
}

# ----------------------------------------------------------------------------
# Graphviz and fonts (from the image's APT sources)
# ----------------------------------------------------------------------------
apt-get update
apt-get install -y --no-install-recommends \
    fontconfig \
    fonts-dejavu-core \
    graphviz
rm -rf /var/lib/apt/lists/*

# ----------------------------------------------------------------------------
# Typst
# ----------------------------------------------------------------------------
TYPST_DIR="typst-${TYPST_ARCH}-unknown-linux-musl"
fetch "https://github.com/typst/typst/releases/download/v${TYPST_VERSION}/${TYPST_DIR}.tar.xz" \
    "${TYPST_SHA256}"
tar -xJf "${FETCHED}" -C "${WORK}"
install -m 0755 "${WORK}/${TYPST_DIR}/typst" /usr/local/bin/typst

# ----------------------------------------------------------------------------
# PlantUML (native build; its helper libraries must stay next to the
# executable)
# ----------------------------------------------------------------------------
PLANTUML_ZIP="native-plantuml-linux-${PLANTUML_ARCH}-${PLANTUML_VERSION}.zip"
mkdir -p /opt/plantuml
fetch "https://github.com/plantuml/plantuml/releases/download/v${PLANTUML_VERSION}/${PLANTUML_ZIP}" \
    "${PLANTUML_SHA256}"
unzip -q "${FETCHED}" -d /opt/plantuml
chmod -R a+rX,go-w /opt/plantuml
chmod 0755 /opt/plantuml/plantuml
ln -sf /opt/plantuml/plantuml /usr/local/bin/plantuml

# ----------------------------------------------------------------------------
# vacuum
# ----------------------------------------------------------------------------
VACUUM_TAR="vacuum_${VACUUM_VERSION}_linux_${VACUUM_ARCH}.tar.gz"
fetch "https://github.com/daveshanley/vacuum/releases/download/v${VACUUM_VERSION}/${VACUUM_TAR}" \
    "${VACUUM_SHA256}"
tar -xzf "${FETCHED}" -C "${WORK}" vacuum
install -m 0755 "${WORK}/vacuum" /usr/local/bin/vacuum

# ----------------------------------------------------------------------------
# Python virtual environment (PEP 668)
# ----------------------------------------------------------------------------
[ -x "${VENV}/bin/python3" ] || python3 -m venv "${VENV}"
"${VENV}/bin/pip" install --no-cache-dir --disable-pip-version-check \
    -r "${HERE}/requirements.txt" -c "${HERE}/constraints.txt"
"${VENV}/bin/pip" check --disable-pip-version-check
chmod -R a+rX,go-w "${VENV}"

# ----------------------------------------------------------------------------
# sudo rule for the venv's pip (entrypoint.sh reads this file)
# ----------------------------------------------------------------------------
install -d -m 0755 "$(dirname "${SUDO_COMMANDS_FILE}")"
touch "${SUDO_COMMANDS_FILE}"
for cmd in "${VENV}/bin/pip" "${VENV}/bin/pip3"; do
    grep -qxF "${cmd}" "${SUDO_COMMANDS_FILE}" || echo "${cmd}" >> "${SUDO_COMMANDS_FILE}"
done

# ----------------------------------------------------------------------------
# Report what was installed
# ----------------------------------------------------------------------------
typst --version
plantuml -version | sed -n 1p
vacuum version
dot -V
"${VENV}/bin/python3" -c 'import jsonschema, referencing, yaml'
"${VENV}/bin/pip" freeze --disable-pip-version-check
