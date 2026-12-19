default:
    @just --list

# Materialize the contributors-please engine dependency for CI
[group('ci')]
setup-engine-dep:
    node scripts/setup-engine-dep.mjs

# Run offline engine sync checks
[group('ci')]
check-sync:
    npm run check:sync:local

# Run unit and integration tests
[group('ci')]
test:
    npm test

# Build dist bundle
[group('ci')]
build:
    npm run build

# Verify committed dist is in sync
[group('ci')]
check-dist-sync:
    git diff --exit-code -- dist

# Run the full local verification script
[group('workflow')]
check:
    npm run check

# Run local CI parity checks for the current OS (override via LOCAL_CI_OS_OVERRIDE=Linux|Darwin; pass --dry-run to preview)
[group('workflow')]
[positional-arguments]
ci-local *args:
    #!/usr/bin/env bash
    set -euo pipefail
    dry_run=0
    for arg in "$@"; do
        case "$arg" in
            --dry-run) dry_run=1 ;;
            *) echo "Unknown option for ci-local: $arg (supported: --dry-run)" >&2; exit 2 ;;
        esac
    done
    raw_os="${LOCAL_CI_OS_OVERRIDE:-$(uname -s)}"
    case "$raw_os" in
        Darwin|darwin|macOS|macos) target_os="macos" ;;
        Linux|linux)               target_os="linux" ;;
        *) echo "Unsupported OS for ci-local: ${raw_os}" >&2; exit 1 ;;
    esac

    for tool in node npm git; do
        if ! command -v "$tool" >/dev/null 2>&1; then
            echo "Missing prerequisite: $tool (install Node >=24 and git)" >&2
            exit 1
        fi
    done
    if [ "$dry_run" -eq 0 ] && [ ! -d node_modules ]; then
        echo "Missing node_modules; run: npm ci" >&2
        exit 1
    fi
    if [ "$dry_run" -eq 0 ] && [ ! -f ../contributors-please/package.json ]; then
        echo "Missing sibling ../contributors-please checkout; clone it alongside this repo or run: just setup-engine-dep" >&2
        exit 1
    fi

    echo "[ci-local] target_os=${target_os} (portable suite)"
    steps=(
        "just check-sync"
        "just test"
        "just build"
        "just check-dist-sync"
    )
    for step in "${steps[@]}"; do
        echo "+ $step"
        if [ "$dry_run" -eq 0 ]; then
            eval "$step"
        fi
    done
