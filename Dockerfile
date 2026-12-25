# syntax=docker/dockerfile:1.7

ARG GO_VERSION=1.23

FROM golang:${GO_VERSION}-bookworm AS builder

ARG SWALANG_LANG=en
ARG SWALANG_FLAVOUR=core

WORKDIR /src

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates libffi-dev \
    && rm -rf /var/lib/apt/lists/*

COPY go.mod go.sum ./
RUN go mod download

COPY . .

RUN mkdir -p /out/bin \
    && CGO_ENABLED=1 go build -tags="${SWALANG_LANG}" -trimpath -ldflags="-s -w" \
        -o /out/bin/swalang ./cmd/interpreter \
    && CGO_ENABLED=0 go build -tags="${SWALANG_LANG}" -trimpath -ldflags="-s -w" \
        -o /out/bin/swalang-lsp ./cmd/lsp \
    && CGO_ENABLED=0 go build -tags="${SWALANG_LANG}" -trimpath -ldflags="-s -w" \
        -o /out/bin/set-swalang ./cmd/set-swalang

RUN mkdir -p /out/native \
    && if [ "${SWALANG_FLAVOUR}" != "minimal" ] && [ -d /src/bin/x86_64-linux ]; then \
        for dir in /src/bin/x86_64-linux/*; do \
            [ -d "$dir" ] || continue; \
            name="$(basename "$dir")"; \
            if [ "${SWALANG_FLAVOUR}" = "core" ]; then \
                case "$name" in \
                    sdl2|lvgl|nuklear|cglm|miniaudio|box2d|jolt|bullet|blis) continue ;; \
                esac; \
            fi; \
            mkdir -p "/out/native/$name"; \
            cp -a "$dir"/. "/out/native/$name"/; \
        done; \
    fi

FROM debian:bookworm-slim AS runtime

ARG SWALANG_LANG=en
ARG SWALANG_FLAVOUR=core
ARG SWALANG_VERSION=dev
ARG SWALANG_STDLIB_DIR=stdlib

LABEL org.opencontainers.image.title="Swalang" \
      org.opencontainers.image.description="Python-like language with a C FFI" \
      org.opencontainers.image.version="${SWALANG_VERSION}" \
      org.opencontainers.image.source="https://github.com/deniskipeles/swalang-beta" \
      org.opencontainers.image.licenses="MIT" \
      dev.swalang.language="${SWALANG_LANG}" \
      dev.swalang.flavour="${SWALANG_FLAVOUR}"

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    SWALANG_STDLIB_PATH=/opt/swalang/${SWALANG_STDLIB_DIR} \
    LD_LIBRARY_PATH=/opt/swalang/lib

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates libffi8 tzdata \
    && if [ "${SWALANG_FLAVOUR}" = "full" ]; then \
        apt-get install -y --no-install-recommends \
            libasound2 libdbus-1-3 libdrm2 libegl1 libgles2 libpulse0 \
            libudev1 libwayland-client0 libx11-6 libx11-xcb1 libxcb1 \
            libxcursor1 libxext6 libxfixes3 libxi6 libxinerama1 \
            libxkbcommon0 libxrandr2 libxrender1 libxss1; \
    fi \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/swalang

COPY --from=builder /out/bin /opt/swalang/bin
COPY stdlib /opt/swalang/stdlib
COPY maktaba_sanifu /opt/swalang/maktaba_sanifu
COPY examples /opt/swalang/examples
COPY modules /opt/swalang/modules
COPY --from=builder /out/native /opt/swalang/bin/x86_64-linux

RUN mkdir -p /opt/swalang/lib \
    && find /opt/swalang/bin/x86_64-linux -type f \( -name '*.so' -o -name '*.so.*' \) \
        -exec cp -a {} /opt/swalang/lib/ \; \
    && chmod +x /opt/swalang/bin/swalang /opt/swalang/bin/swalang-lsp /opt/swalang/bin/set-swalang

ENV PATH=/opt/swalang/bin:$PATH \
    SWALANGPATH=/opt/swalang/modules

ENTRYPOINT ["swalang"]
