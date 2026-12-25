#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

DOCKER="${DOCKER:-docker}"
LANGS="${SWALANG_LANGS:-en sw}"
FLAVOURS="${SWALANG_FLAVOURS:-minimal core full}"
PLATFORMS="${SWALANG_DOCKER_PLATFORMS:-linux/amd64}"
REPO="${SWALANG_DOCKER_REPO:-swalang}"
PUSH="${SWALANG_DOCKER_PUSH:-0}"
BUILD_NATIVE="${SWALANG_DOCKER_BUILD_NATIVE:-0}"
NO_CACHE="${SWALANG_DOCKER_NO_CACHE:-0}"
VERSION="${SWALANG_VERSION:-$(git -C "$PROJECT_ROOT" describe --tags --always --dirty 2>/dev/null || echo 0.1.0)}"
VERSION="${VERSION#v}"
VERSION="${VERSION//\//-}"
VERSION="${VERSION//+/-}"

log()  { printf '%s\n' "$*"; }
warn() { printf 'WARNING: %s\n' "$*" >&2; }
die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

command -v "$DOCKER" >/dev/null 2>&1 || die "'$DOCKER' not found"
"$DOCKER" info >/dev/null 2>&1 || die "cannot connect to the Docker daemon"

if [ "$BUILD_NATIVE" = "1" ]; then
    log "==> Building native libraries with the host compiler"
    SWALANG_NATIVE=1 SWALANG_TARGETS=native-linux bash "$PROJECT_ROOT/scripts/build-shared-libs.sh"
    for flavour in $FLAVOURS; do
        if [ "$flavour" = "full" ]; then
            SWALANG_NATIVE=1 SWALANG_TARGETS=native-linux bash "$PROJECT_ROOT/scripts/build-ui-libs.sh"
            break
        fi
    done
fi

needs_native=0
for flavour in $FLAVOURS; do
    if [ "$flavour" != "minimal" ]; then
        needs_native=1
    fi
done
if [ "$needs_native" = "1" ] && [ ! -d "$PROJECT_ROOT/bin/x86_64-linux" ]; then
    warn "bin/x86_64-linux is missing; core and full images will contain no native libraries"
fi

build_flags=()
if [ "$NO_CACHE" = "1" ]; then
    build_flags+=(--no-cache)
fi

build_image() {
    local lang="$1"
    local flavour="$2"
    local stdlib_dir="stdlib"
    if [ "$lang" = "sw" ]; then
        stdlib_dir="maktaba_sanifu"
    fi

    local tags=(
        -t "$REPO:$VERSION-$lang-$flavour"
        -t "$REPO:$lang-$flavour"
    )
    if [ "$lang" = "en" ]; then
        tags+=(-t "$REPO:$VERSION-$flavour" -t "$REPO:$flavour")
    fi
    if [ "$flavour" = "full" ]; then
        tags+=(-t "$REPO:$lang")
    fi
    if [ "$lang" = "en" ] && [ "$flavour" = "full" ]; then
        tags+=(-t "$REPO:latest" -t "$REPO:$VERSION")
    fi

    local args=(
        --file "$PROJECT_ROOT/Dockerfile"
        --build-arg "SWALANG_LANG=$lang"
        --build-arg "SWALANG_FLAVOUR=$flavour"
        --build-arg "SWALANG_VERSION=$VERSION"
        --build-arg "SWALANG_STDLIB_DIR=$stdlib_dir"
    )
    if [ ${#build_flags[@]} -gt 0 ]; then
        args+=("${build_flags[@]}")
    fi

    log "==> Building $REPO:$VERSION-$lang-$flavour"
    if [ "$PUSH" = "1" ]; then
        "$DOCKER" buildx build \
            --platform "$PLATFORMS" \
            "${tags[@]}" \
            "${args[@]}" \
            --push \
            "$PROJECT_ROOT"
    else
        case "$PLATFORMS" in
            *,*) die "SWALANG_DOCKER_PUSH=0 only supports a single platform (got $PLATFORMS)" ;;
        esac
        "$DOCKER" build \
            "${tags[@]}" \
            "${args[@]}" \
            "$PROJECT_ROOT"
    fi
}

for lang in $LANGS; do
    for flavour in $FLAVOURS; do
        build_image "$lang" "$flavour"
    done
done

log ""
log "Built Swalang Docker images for: $LANGS / $FLAVOURS"
if [ "$PUSH" = "1" ]; then
    log "Pushed to $REPO"
else
    log "Run one with: docker run --rm -it $REPO:$VERSION-${LANGS%% *}-${FLAVOURS##* }"
fi
