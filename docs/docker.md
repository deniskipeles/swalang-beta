# Docker Images

Swalang publishes Docker images in the same two languages and three
installation flavours as the release archives:

| Flavour | Contents |
| --- | --- |
| `minimal` | `swalang`, `swalang-lsp`, `set-swalang`, the standard library, examples, and bundled Swalang modules. No optional native libraries. |
| `core` | `minimal` plus the non-UI native libraries: SQLite, cJSON, yyjson, Mongoose, zlib, zstd, xz, PCRE2, and libuv. |
| `full` | `core` plus the UI, game, and math libraries when they are present in `bin/x86_64-linux`. |

Both `en` and `sw` variants are built. The `sw` images use
`/opt/swalang/maktaba_sanifu` as their standard library.

## Image names

The build script publishes these tags:

- `swalang:<version>-<lang>-<flavour>` — immutable release tag, for example
  `swalang:1.2.0-sw-core`.
- `swalang:<lang>-<flavour>` — moving tag, for example `swalang:en-full`.
- `swalang:<flavour>` and `swalang:<version>-<flavour>` — English aliases.
- `swalang:<lang>` — full flavour for that language.
- `swalang:latest` and `swalang:<version>` — the English full image.

GitHub Actions publishes the same tags to GHCR under
`ghcr.io/<owner>/swalang`.

## Run a script

```bash
docker run --rm -v "$PWD:/work" -w /work swalang:en-core app.py
docker run --rm -v "$PWD:/work" -w /work swalang:sw-core programu.sw
```

The `swalang` binary is the image entrypoint, so arguments are passed straight
to it:

```bash
docker run --rm swalang:en-minimal /opt/swalang/examples/en/01_hello_world.py
docker run --rm swalang:sw-minimal /opt/swalang/examples/sw/01_hello_world.sw
```

Start the REPL with:

```bash
docker run --rm -it swalang:en-full
```

The working directory inside the image is `/opt/swalang`. Mounting a project
over `/work` and setting `-w /work` keeps relative imports working while the
standard library and native libraries stay available through
`SWALANG_STDLIB_PATH` and `LD_LIBRARY_PATH`.

## Build images locally

```bash
scripts/build-docker.sh
```

The script builds all six language/flavour combinations and tags them locally.
Useful environment variables:

| Variable | Default | Meaning |
| --- | --- | --- |
| `SWALANG_LANGS` | `en sw` | Languages to build. |
| `SWALANG_FLAVOURS` | `minimal core full` | Flavours to build. |
| `SWALANG_VERSION` | `git describe` | Image version tag. |
| `SWALANG_DOCKER_REPO` | `swalang` | Image repository. |
| `SWALANG_DOCKER_PUSH` | `0` | Push with `docker buildx` when set to `1`. |
| `SWALANG_DOCKER_PLATFORMS` | `linux/amd64` | Build platform. Push mode supports a comma-separated list. |
| `SWALANG_DOCKER_BUILD_NATIVE` | `0` | Build shared/UI libraries with the host compiler before the image build. |
| `SWALANG_DOCKER_NO_CACHE` | `0` | Pass `--no-cache`. |

`core` and `full` copy whatever is already under `bin/x86_64-linux`. To build
the native libraries first:

```bash
SWALANG_DOCKER_BUILD_NATIVE=1 scripts/build-docker.sh
```

For the same libraries used by release packages, run the normal build steps
first:

```bash
scripts/build-shared-libs.sh
scripts/build-ui-libs.sh
scripts/build-docker.sh
```

Push a release matrix to GHCR:

```bash
SWALANG_DOCKER_REPO=ghcr.io/deniskipeles/swalang \
SWALANG_DOCKER_PUSH=1 \
scripts/build-docker.sh
```

## Docker Compose

`docker-compose.yml` defines one service per flavour. Build and run a service
with:

```bash
docker compose build minimal
docker compose run --rm minimal /opt/swalang/examples/en/01_hello_world.py
```

For the Swahili variants:

```bash
SWALANG_LANG=sw SWALANG_STDLIB_DIR=maktaba_sanifu \
  docker compose run --rm core /opt/swalang/examples/sw/01_hello_world.sw
```
