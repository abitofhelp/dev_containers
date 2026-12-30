#!/usr/bin/env bash
# ============================================================================
# doc-tools.sh — in-container checks of the shared document and contract tools
# ============================================================================
# Copyright (c) 2026 Michael Gardner, A Bit of Help, Inc.
# SPDX-License-Identifier: BSD-3-Clause
# See LICENSE file in the project root.
# ============================================================================
#
# Run inside any dev_containers image, as the session user, for example:
#   make -f go/Makefile test-doc-tools
# or directly:
#   docker run --rm -e HOST_USER="$(whoami)" -e HOST_UID="$(id -u)" \
#     -e HOST_GID="$(id -g)" -v "$PWD/tests":/tests:ro <image> \
#     bash /tests/doc-tools.sh
#
# Checks the tools that common/doc-tools/install.sh adds to every image:
# Typst renders a PDF, PlantUML renders sequence and Graphviz layouts to
# non-empty SVG, vacuum and openapi-spec-validator accept a valid OpenAPI
# 3.1 document and refuse an invalid one, the /opt/venv packages import and
# match the pinned versions, and the venv is read-only for the session user
# except through the sudo rule.  The fixtures are written to a scratch
# directory, so the mounted tree stays clean.
# ============================================================================

set -u

PINS=/usr/share/doc/dev-containers/doc-tools
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

passed=0
failed=0
pass() { echo "PASS  $1"; passed=$((passed + 1)); }
fail() { echo "FAIL  $1"; failed=$((failed + 1)); }

check() {
    local name="$1"
    shift
    if "$@" >"$WORK/out.txt" 2>&1; then
        pass "$name"
    else
        fail "$name"
        sed 's/^/      /' "$WORK/out.txt" | tail -20
    fi
}

# ----------------------------------------------------------------------------
# Fixtures
# ----------------------------------------------------------------------------
cat >"$WORK/doc.typ" <<'EOF'
= Smoke test
The container renders Typst.
EOF

cat >"$WORK/sequence.puml" <<'EOF'
@startuml
Client -> Server : request
Server --> Client : response
@enduml
EOF

cat >"$WORK/state.puml" <<'EOF'
@startuml
[*] --> Pending
Pending --> Active : accepted
Active --> Ended
@enduml
EOF

cat >"$WORK/openapi_ok.yaml" <<'EOF'
openapi: 3.1.1
info:
  title: Smoke test fixture
  version: 1.0.0
  description: A minimal valid OpenAPI 3.1 document.
  license:
    name: BSD-3-Clause
    identifier: BSD-3-Clause
servers:
  - url: https://example.invalid
tags:
  - name: health
    description: Health check.
paths:
  /health:
    get:
      operationId: getHealth
      summary: Report health.
      description: Reports that the service is running.
      tags: [health]
      responses:
        '200':
          description: The service is running.
          content:
            application/json:
              schema:
                type: object
                additionalProperties: false
                required: [status]
                properties:
                  status:
                    type: string
                    const: ok
EOF

cat >"$WORK/openapi_bad.yaml" <<'EOF'
openapi: 3.1.1
info:
  title: Smoke test fixture with an error
paths:
  /health:
    get:
      responses:
        '200':
          content: {}
EOF

echo "=== Shared document and contract tools ($(whoami), UID $(id -u)) ==="
echo "typst:    $(typst --version 2>&1)"
echo "plantuml: $(plantuml -version 2>&1 | sed -n 1p)"
echo "dot:      $(dot -V 2>&1)"
echo "vacuum:   $(vacuum version 2>&1)"
echo "python:   $(command -v python3) $(python3 --version 2>&1)"

# ----------------------------------------------------------------------------
# Typst
# ----------------------------------------------------------------------------
check "Typst renders a PDF" \
    bash -c "typst compile '$WORK/doc.typ' '$WORK/doc.pdf' && head -c 5 '$WORK/doc.pdf' | grep -q '%PDF-'"

# ----------------------------------------------------------------------------
# PlantUML.  It exits 0 even when it writes an empty SVG, so the output is
# checked, not only the exit status.  The state diagram needs Graphviz.
# ----------------------------------------------------------------------------
check "PlantUML renders a sequence diagram to a non-empty SVG" \
    bash -c "plantuml -tsvg '$WORK/sequence.puml' && grep -q '<svg' '$WORK/sequence.svg' && grep -q 'Client' '$WORK/sequence.svg'"
check "PlantUML renders a state diagram (Graphviz) to a non-empty SVG" \
    bash -c "plantuml -tsvg '$WORK/state.puml' && grep -q '<svg' '$WORK/state.svg' && grep -q 'Active' '$WORK/state.svg'"

# ----------------------------------------------------------------------------
# OpenAPI 3.1
# ----------------------------------------------------------------------------
check "vacuum lints a valid OpenAPI 3.1 document with no errors" \
    vacuum lint --no-banner --fail-severity error "$WORK/openapi_ok.yaml"
check "openapi-spec-validator accepts a valid OpenAPI 3.1 document" \
    openapi-spec-validator "$WORK/openapi_ok.yaml"
check "openapi-spec-validator refuses an invalid document" \
    bash -c "command -v openapi-spec-validator >/dev/null && ! openapi-spec-validator '$WORK/openapi_bad.yaml'"

# ----------------------------------------------------------------------------
# Python virtual environment
# ----------------------------------------------------------------------------
check "python3 and pytest come from /opt/venv" \
    bash -c '[ "$(command -v python3)" = /opt/venv/bin/python3 ] && [ "$(command -v pytest)" = /opt/venv/bin/pytest ]'
check "/opt/venv imports yaml, jsonschema, and referencing" \
    /opt/venv/bin/python3 -c "import yaml, jsonschema, referencing"
check "/opt/venv matches the pinned constraints" \
    bash -c "[ -s '$PINS/constraints.txt' ] && [ -x /opt/venv/bin/pip ] && /opt/venv/bin/pip freeze --disable-pip-version-check | diff <(grep -Ev '^(#|$)' '$PINS/constraints.txt' | sort -f) <(sort -f)"
check "pytest runs a test" \
    bash -c "printf 'def test_ok():\n    assert True\n' > '$WORK/test_ok.py' && cd '$WORK' && pytest -q -p no:cacheprovider test_ok.py"
check "/opt/venv is read-only for the session user" \
    bash -c "[ -d /opt/venv/lib ] && { [ \"\$(id -u)\" = 0 ] || ! touch /opt/venv/lib/probe 2>/dev/null; }"
check "sudo allows the venv pip" \
    sudo -n /opt/venv/bin/pip --version

echo ""
echo "=== doc-tools: $passed passed, $failed failed ==="
[ "$failed" -eq 0 ]
