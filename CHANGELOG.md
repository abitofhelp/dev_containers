# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

All container images published from this repository share the repository
version. The legacy per-image version numbers from the archived pre-monorepo
repositories (ada 2.2.3, ada-system 2.2.3, cpp 1.1.2, cpp-system 1.1.2,
go 1.1.0, rust 1.0.2) are retired.

## [Unreleased]

## [2.1.0] - 2026-12-31

Refreshes the Go, Rust and C++ toolchains, and gives every image the same
document and contract tools at the same versions.

### Changed

- Go image: Go 1.27.5 (from 1.26.1), golangci-lint 2.16.0 (from 2.11.4,
  which refuses to lint `go 1.27` modules; 2.16.0 is built with go1.27.4),
  gopls 0.25.0, Delve 1.28.0, staticcheck 2026.2.2, protoc-gen-go 1.36.12,
  protoc-gen-go-grpc 1.6.2, buf 1.76.0, and Bazelisk 1.31.0, each pinned and
  verified by SHA-256 or the Go checksum database.  The Go tools are built
  with `GOTOOLCHAIN=local`, so a tool that needs a newer Go fails the build
  instead of downloading another toolchain, and the build cache is removed,
  which shrinks the image by about 0.5 GB.
- Go image: APT packages come from a dated Ubuntu snapshot
  (`UBUNTU_SNAPSHOT=20261220T000000Z`) on both architectures, and the image
  records its package list in
  `/usr/share/doc/dev-containers/packages-<arch>.txt`, as in the Ada image.
  On Ubuntu 24.04 the snapshot service does not cover `ports.ubuntu.com`,
  where noble's arm64 packages live, so the sources point directly at the
  snapshot URL instead of using `APT::Snapshot`.
- Rust image: Rust 1.101.0 (from 1.95.0), with `rust-src` added.  rustup-init
  1.29.4 is downloaded by version and verified by SHA-256, replacing the
  unverified `sh.rustup.rs` script.  cargo-binstall 1.31.0, probe-rs-tools
  0.32.0, cargo-generate 0.26.1, cargo-expand 1.0.132, and sccache 0.23.0.
  The toolchain and its targets are installed in one layer, so the
  permission fix-up no longer copies the toolchain into a second layer.
- C++ image: Clang 23 from apt.llvm.org (from Clang 20, which that
  repository last updated in August 2025), over HTTPS, and vcpkg 2026.10.16
  (from 2026.03.18).  The image tag becomes `gcc-13-clang-23`.
- C++ system image: Clang 20 from noble-updates (from Clang 18).  The image
  tag becomes `system-gcc-13-clang-20`.
- Go, Rust, and C++ images: Typst 0.15.1 and pytest 9.2.0, as in the Ada
  image, and the current `ubuntu:24.04` digest.
- All images: the document and contract tools are installed by one shared
  script, `common/doc-tools/install.sh`, from one set of pins
  (`versions.env` for the binaries and their SHA-256 checksums,
  `requirements.txt` and `constraints.txt` for the Python packages), so
  every image has the same versions.  The Ada image's tools and versions
  are unchanged; its per-tool `ARG`s move to the shared files.  Each image
  keeps a copy of the pins in `/usr/share/doc/dev-containers/doc-tools/`.
- Go, Rust, and C++ images: pytest moves from the system Python
  (`pip3 install --break-system-packages`) to the virtual environment
  `/opt/venv`, which is first on `PATH`, as in the Ada image.  The session
  user may run `/opt/venv/bin/pip` with `sudo`; `/usr/bin/pip3` stays
  allowed.

### Fixed

- Ada image: the build failed on both architectures because the
  live-archive bootstrap installed libssl 3.5.5-1ubuntu3.8, newer than the
  `20261103T000000Z` snapshot, so `libpq-dev` couldn't install (#12).  The
  APT snapshot moves to `20261220T000000Z` and the `ubuntu:26.04` base to
  its current digest, which also brings in the security updates since
  November.

### Added

- Go, Rust, and C++ images: the document and contract tools that the Ada
  image already had, at the same versions: PlantUML 1.2026.10 (the native
  build, no JVM) with Graphviz, `fontconfig`, and `fonts-dejavu-core`;
  vacuum 0.43.2; and, in `/opt/venv`, openapi-spec-validator 0.9.0 with
  PyYAML 6.0.5, jsonschema 4.26.0, and referencing 0.37.0, which
  contract-check scripts import directly.  Graphviz comes from each
  image's Ubuntu release: package 2.42.2 on Ubuntu 24.04 (`dot -V`
  reports 2.43.0) and 14.1.2 on Ubuntu 26.04.
- All images: `tests/doc-tools.sh` and the `test-doc-tools` Makefile target
  (`test-doc-tools-system` for the C++ system image) check, as the session
  user, that Typst renders a PDF, that PlantUML renders sequence and
  Graphviz layouts to non-empty SVG, that vacuum and openapi-spec-validator
  accept a valid OpenAPI 3.1 document and refuse an invalid one, and that
  `/opt/venv` matches the pins and is read-only except through `sudo`.
- Go image: govulncheck 1.11.0, which reports known vulnerabilities that
  the code actually reaches, in its dependencies and the Go standard library.
- Rust image: cargo-audit 0.23.0 (RustSec advisories) and cargo-deny 0.22.3
  (licenses, bans, advisories, and sources), installed with cargo-binstall
  at pinned versions.
- Rust image: the `x86_64-unknown-linux-musl` and
  `aarch64-unknown-linux-musl` targets with `musl-tools`, so crates that
  compile C code, such as `aws-lc-sys`, build static musl binaries for the
  image's own architecture.
- Ada image: OpenAPI 3.1 contract tools, pinned like the other tools.
  `openapi-spec-validator` 0.9.0 (Apache-2.0) is installed in `/opt/venv`
  and validates a document against the official OpenAPI schema.  `vacuum`
  0.43.2 (MIT), a single binary verified by SHA-256, lints documents with
  Spectral-compatible rulesets, so the image needs no Node.js.
  `dev-doctor` reports both, and acceptance test A11 checks them (#10).
- Ada image: PlantUML 1.2026.10, the native build that needs no JVM,
  verified by SHA-256 and installed in `/opt/plantuml`, with `graphviz`,
  `fontconfig` and `fonts-dejavu-core` from the dated snapshot, so diagrams
  render in the container instead of on the host.  PlantUML exits 0 even
  when it writes an empty SVG (for example, without fonts), so acceptance
  test A12 checks the output, not only the exit status (#9).

## [2.0.0] - 2026-11-05

Hardens how every image handles the runtime user (#6) and fixes non-root
Alire builds in the Ada image (#5).

### Breaking

- All images: `HOST_USER`, `HOST_UID`, and `HOST_GID` are **required** at
  launch. If any is missing or invalid, or conflicts with an existing
  account, the container refuses to start (exit status 64) and prints how to
  launch it. A bare `docker run <image>` no longer works.
- All images: the build-time `dev` account (UID 1000, with passwordless
  root `sudo`) and the silent fallback to it are removed. The images contain
  no human account; the entrypoint creates exactly one from the declared
  identity. Commands that used `docker exec -u dev` must use
  `docker exec -u "$(id -u)"` instead.
- `container_run.py` (hybrid_scripts_python) and the Makefiles no longer
  offer a root shell (`--root`, `run-root`, `run-root-system`). Maintainers
  use the container runtime directly.
- `container_run.py` refuses to launch from native Windows; use a WSL2 shell.

### Removed

- `ada/Dockerfile.system` and the Ada `*-system` Makefile targets
  (`dev-container-ada-system` has been deprecated since v1.2.0). Its existing
  GHCR tags remain available.

### Changed

- All images: `sudo` is scoped to installing software (`apt-get`, `apt`,
  and `pip`), without a password. Previously the real user had no `sudo`,
  while the unused `dev` account had unrestricted root.
- All images: per-user files come from `/etc/skel`; images can declare extra
  groups (`/etc/dev-containers/user-groups`) and extra `sudo` commands
  (`/etc/dev-containers/sudo-commands`) for the runtime account.
- An existing account is reused only if its name, UID, and GID all match
  (container restarts); any conflict stops the container.
- Podman: the Makefiles and launcher run `--userns=keep-id --user 0:0` and
  pass the identity variables, so the entrypoint creates the account and
  drops to the host UID.
- Ada `doctor` and Rust `test-teensy41-podman` pass the identity variables.
- C++ image: `/opt/vcpkg` is root-owned and read-only except for its lock
  file and scratch directories (group `vcpkg`); projects use manifest mode.

### Fixed

- Ada image: `alr build` failed for every non-root user on crates whose
  solution includes `gnat_native` (for example, `gnat = ">=13"`), because
  Alire could not write its post-fetch flag into the read-only toolchain
  (#5). The image build now lets Alire write those flags before the
  toolchain is made read-only.
- C++ image: vcpkg was writable only by UID 1000.

### Added

- README: "Platform Support" (tested and expected hosts, Linux binaries
  only, Windows 11 through WSL2, Kubernetes as an untested note), "Runtime
  Identity", and "Extending the Images" (derived images and vendor
  licensing).
- Tests: `tests/identity.sh` checks the launch contract for any image
  (missing and malformed variables, macOS- and Linux-style identities,
  restarts, conflicts, bind-mount ownership, and Podman `keep-id`) and runs
  in CI. The Ada acceptance tests add I1–I4 (identity and scoped `sudo`) and
  A9 (non-root builds with a `gnat` dependency, and optionally with GNAT 15).
  The C++ image adds a non-root vcpkg manifest-mode test.

## [1.2.0] - 2026-11-04

Modernizes the Ada image and makes it the single Ada image for amd64 and
arm64 (#3). The C++, Go, and Rust Dockerfiles are unchanged; those images
are rebuilt and republished under this version.

### Changed

- Ada image: move to Ubuntu 26.04 LTS (pinned by multi-architecture digest).
- Ada image: Alire 2.1.1, GNAT (`gnat_native`) 16.1.0, and GPRbuild 26.0.1,
  installed at build time under `/opt/alire` (settings, cache, toolchains,
  and install prefix). The default toolchain is selected at image build time
  and does not depend on `HOME`; an Alire project may still select another
  compiler when its dependency constraints require one.
- Ada image: build and publish for **linux/amd64 and linux/arm64**. Alire,
  Typst, and their SHA-256 checksums are selected per architecture.
- Ada image: pin the Alire community index to a recorded commit, with
  automatic index refresh disabled. Running `alr index --update-all` fetches
  newer crates but departs from the image's recorded baseline.
- Ada image: Python tools live in a virtual environment at `/opt/venv`
  (PEP 668); pytest 9.2.0.
- Ada image: the installed GNAT, GPRbuild, GNATprove, and Python virtual
  environment are read-only for the developer user; Alire's settings,
  index, cache, and additional toolchains remain writable.
- Ada image: Typst 0.15.1.
- Ada CI: build and test natively on amd64 and arm64 GitHub runners (no
  QEMU), and save each architecture's package list and tool versions as
  build artifacts.
- Ada publishing: each architecture is built on a native runner, pushed by
  digest, and acceptance-tested as pushed; the multi-platform image and its
  tags are created only after both architectures pass, so the published
  image is the tested image.
- Ada Makefile: `make test` now runs the acceptance tests (A1–A8).

### Added

- Ada image: GNATprove 16.1.0 (installed with `alr install`).
- Ada image: PostgreSQL 18 client development from Ubuntu 26.04
  (`libpq-dev` and `postgresql-client-18`; 18.6 in this release's snapshot).
  No database server is included.
- Ada image: `dev-doctor`, which prints every tool version, and the
  `make -f ada/Makefile doctor` target.
- Ada image: the exact APT package list for each architecture, at
  `/usr/share/doc/dev-containers/packages-<arch>.txt`.
- Ada acceptance tests (`ada/tests/`):
  - tool versions and `PATH` resolution;
  - `hello_ada`;
  - GNATprove positive and negative proofs, with `--checks-as-errors=on`;
  - the libpq version, its required symbols, and an Ada program that links
    with `-lpq`;
  - an offline build from prefetched dependencies
    (`make -f ada/Makefile test-offline`).
- Ada image: APT packages come from a dated Ubuntu snapshot
  (`UBUNTU_SNAPSHOT`) on both architectures, so rebuilds install the same
  package versions. Since Ubuntu 26.04, arm64 packages are served from the
  main archive, which the snapshot service covers.
- USER_GUIDE: the Ada image refresh procedure, a GNATprove example, and a
  note on the PostgreSQL client tools.

### Fixed

- Ada image: Ubuntu 26.04 ships an `ubuntu` group with GID 1000, which is
  now renamed to the developer user's group instead of being left behind.
- Ada image: the installed toolchains kept the UID of the machine that built
  them (1001), so a developer with UID 1001 owned the compiler. Everything
  under `/opt/alire` is now owned by root.
- Ada image: `alr index --update-all` failed for non-root users (Git
  rejected the root-owned index repository as "dubious ownership"), and
  every `alr` command warned that the index branch was undefined. Git now
  trusts the index repository for all users.

### Deprecated

- `dev-container-ada-system` (Ubuntu 24.04, `gnat-13`). It was the arm64
  workaround from before Alire shipped an arm64 GNAT; use
  `dev-container-ada` instead.
  - New versions are no longer built or published.
  - Existing GHCR tags remain available.
  - `ada/Dockerfile.system` and the `*-system` Makefile targets remain,
    unchanged, until consumers have moved.

## [1.1.0] - 2026-06-22

Adds Rust embedded development support for the PJRC Teensy 4.1 board
(NXP i.MX RT1062 ARM Cortex-M7), along with shared infrastructure fixes for
the Docker/Podman Makefile aliases and the Rust runtime Cargo cache. This is a
Rust-only feature addition; the Ada, C++, and Go images are unchanged.

### Added

- Rust image: add Teensy 4.1 / NXP i.MX RT1062 Cortex-M7 bare-metal support
  path with `cargo-binutils` (`cargo objcopy`) and `teensy_loader_cli`.
- Rust image: add `rust/examples/teensy41_blink`, a `no_std` RTIC blink and
  USB-logging example targeting `thumbv7em-none-eabihf` and `board::t41`.
- Rust Makefile: add `test-teensy41`, `test-teensy41-docker`, and
  `test-teensy41-podman` smoke-test targets that build a Teensy 4.1 `.hex`.
- Rust Makefile: add `clean-teensy41` for generated embedded build outputs.
- Rust shell: add `teensy41_template`, `teensy41_hex`, `teensy41_flash`, and
  `teensy41_build_flash` helper functions.
- Rust docs: add `rust/EMBEDDED.md` with the embedded target matrix,
  Teensy 4.1 build/flash split, host USB caveats, troubleshooting, and guidance
  for adding future board-specific workflows.

### Fixed

- Fixed Rust container runtime Cargo cache ownership: the entrypoint now uses `${HOME}/.cargo` for mutable registry/git/user install state while preserving `/opt/cargo/bin` for image-provided tools.
- Fixed Rust image and smoke-test Teensy loader verification to account for
  `teensy_loader_cli --list-mcus` printing supported MCUs and then exiting with
  a non-zero status. The checks now validate `TEENSY41` support without
  treating that documented loader behavior as a build failure, including inside
  `set -e` smoke-test scripts.
- Fixed Docker and Podman convenience aliases in `Makefile.common` so commands
  such as `make -f rust/Makefile docker-build` preserve the selected language
  Makefile context on macOS and other hosts.

### Documentation

- Clarified the canonical repository-root Makefile commands for Docker Desktop
  builds and Rust Teensy 4.1 smoke testing.

## [1.0.1] - 2026-04-17

Cosmetic cleanup following deletion of the archived pre-monorepo
repositories. No runtime behavior changes in any image.

### Changed

- CHANGELOG.md: drop dead hyperlinks to the retired repositories in the
  `Previous History` subsection of 1.0.0; keep the historical names as
  plain-text references for context.
- Dockerfile headers (6 files): `# Repository: dev_container_<lang>`
  updated to `# Repository: dev_containers`.
- Per-language Makefiles (4 files): wrapper comment and `PROJECT_NAME`
  updated to reference `dev_containers`. `PROJECT_NAME` only affects
  `make archive` tarball naming; image names are unchanged.
- Hello-world examples (4 files): stdout string updated from
  `Hello from <Lang> in dev_container_<lang>!` to
  `Hello from <Lang> in dev_containers!`.
- `ada/examples/hello_ada/alire.toml`: `website` URL updated to
  `https://github.com/abitofhelp/dev_containers`.

## [1.0.0] - 2026-04-17

First unified release of the consolidated dev containers monorepo. All six
container images (`dev-container-ada`, `dev-container-ada-system`,
`dev-container-cpp`, `dev-container-cpp-system`, `dev-container-go`,
`dev-container-rust`) ship at version `1.0.0`.

### Added

- Monorepo consolidating four dev container projects: Ada, C++, Go, Rust.
- Shared `entrypoint.sh` for runtime-adaptive user identity.
- Shared `Makefile.common` with auto-detected container CLI
  (macOS/Windows -> docker, Linux -> nerdctl).
- Sequential container naming via `container_run.py` shared launcher
  (e.g., `dev-container-ada-1`, `-2`, `-3`).
- Podman rootless support with `--userns=keep-id`.
- Linux host prerequisites: AppArmor userns fix, rootless containerd
  install, loginctl linger, XDG_RUNTIME_DIR detection.
- Unified README.md, USER_GUIDE.md, and CHANGELOG.md.
- Matrix GitHub Actions for build and publish across all images.
- `workflow_dispatch` trigger on `docker-build.yml` for manual reruns.
- Reproducibility Policy section in README.md documenting version-pinning
  requirements for tools installed in Dockerfiles.
- SHA256 verification for Typst, Bazelisk, Buf, golangci-lint, and
  cargo-binstall downloads.
- `TYPST_SHA256_AMD64` / `TYPST_SHA256_ARM64` build args; Typst install is
  now architecture-aware across all arm64-capable images (previously
  downloaded the x86_64 binary unconditionally).
- `release.yml` GitHub Actions workflow that creates a GitHub Release from
  CHANGELOG.md on `v*` tag push.

### Changed

- Pinned `go install` tool versions (gopls v0.21.1, delve v1.26.1,
  staticcheck 2026.1, protoc-gen-go v1.36.11, protoc-gen-go-grpc v1.6.1)
  in `go/Dockerfile`; previously installed from `@latest`.
- Replaced `curl | sh` installer for golangci-lint with a SHA256-verified
  tarball download pinned to v2.11.4.
- Pinned Rust toolchain to 1.95.0 in `rust/Dockerfile`; previously followed
  the `stable` channel.
- Replaced `curl | bash` installer for cargo-binstall with a SHA256-verified
  tarball pinned to v1.18.1.
- Pinned cargo-installed tools: probe-rs-tools 0.31.0, cargo-generate
  0.23.8, cargo-expand 1.0.121, sccache 0.14.0.
- Pinned vcpkg to tagged release 2026.03.18 in `cpp/Dockerfile`; previously
  cloned HEAD of the default branch.
- Pinned pytest to 9.0.3 across all six Dockerfiles; previously installed
  the latest version on the PyPI index at build time.

### Fixed

- Ada smoke test (CI and Makefile `TEST_SCRIPT` / `TEST_SCRIPT_SYSTEM`) now
  uses `alr run` instead of invoking `gprbuild -P` directly. `gprbuild -P`
  fails on a fresh clone because the Alire-generated
  `config/hello_ada_config.gpr` has not yet been created.

### Container Images

| Image | Base | Architectures | Embedded |
|-------|------|---------------|----------|
| dev-container-ada | Ubuntu 22.04 + Alire-managed GNAT 15.2.1 | amd64 | Cortex-M/A |
| dev-container-ada-system | Ubuntu 24.04 + APT gnat-13 | amd64, arm64 | Cortex-M/A |
| dev-container-cpp | Ubuntu 24.04 + Clang 20 + CMake + vcpkg | amd64, arm64 | Cortex-M/A |
| dev-container-cpp-system | Ubuntu 24.04 + GCC 13 + Clang 18 | amd64, arm64 | Cortex-M/A |
| dev-container-go | Ubuntu 24.04 + Go 1.26.1 + Bazelisk + protobuf | amd64, arm64 | — |
| dev-container-rust | Ubuntu 24.04 + Rust 1.95.0 via rustup | amd64, arm64 | Cortex-M/A |

### Previous History

The pre-monorepo per-language repositories (`dev_container_ada`,
`dev_container_cpp`, `dev_container_go`, `dev_container_rust`) have been
retired and deleted. Their histories were consolidated into this
repository's commit stream at the time of the monorepo migration.
