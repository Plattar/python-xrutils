[![Twitter: @plattarglobal](https://img.shields.io/badge/contact-@plattarglobal-blue.svg?style=flat)](https://twitter.com/plattarglobal)
[![License](https://img.shields.io/badge/license-Apache%202.0-blue.svg?style=flat)](LICENSE)

_Python XRUtils_ is a Docker image that bundles a set of pre-built 3D conversion tools on top of [python-usd-ar](https://github.com/Plattar/python-usd-ar). These tools take a long time to build from source, so this container is useful as a base image for downstream pipelines.

Pre-built images are published to the GitHub Container Registry: [`ghcr.io/plattar/python-xrutils`](https://github.com/Plattar/python-xrutils/pkgs/container/python-xrutils). Multi-arch manifests are produced for both `linux/amd64` and `linux/arm64`.

The image follows its own version scheme (e.g. `2.7.1`) — the underlying OpenUSD version it links against is pinned in the Dockerfile via the `USD_VERSION` build arg and is independent from this image's tag.

```sh
docker pull ghcr.io/plattar/python-xrutils:latest
# or pin a specific python-xrutils release
docker pull ghcr.io/plattar/python-xrutils:2.7.1
```

* * *

### What's inside

-   Pixar [OpenUSD](https://github.com/PixarAnimationStudios/OpenUSD) toolchain (via `python-usd`)
-   Apple [USDZ AR Schemas](https://developer.apple.com/documentation/arkit/usdz_schemas_for_ar) (via `python-usd-ar`)
-   [Assimp](https://github.com/assimp/assimp) — general-purpose 3D asset import/export
-   [usd_from_gltf](https://github.com/Plattar/usd_from_gltf) (Plattar fork) — glTF2 → USDZ converter

### Quickstart

```sh
# Build locally
docker compose -f live.yml build

# Run it
docker compose -f live.yml up

# Exec into it
docker exec -it plattar-xrutils /bin/sh

# Tear down
sh nuke.sh
```

### Usage

All built executables are on `PATH`:

```sh
# Convert any supported model with assimp
assimp export $FROM_MODEL_FILE_PATH $TO_MODEL_FILE_PATH

# Convert glTF2 to USDZ
usd_from_gltf $FROM_MODEL_FILE_PATH $TO_MODEL_FILE_PATH
```

### Building a new release

Builds are produced by `.github/workflows/publish.yml` and triggered exclusively by pushing a git tag. The tag name becomes the published image tag.

```sh
git tag 2.7.1
git push origin 2.7.1
```

Each tag push produces a multi-arch manifest tagged as `version-<tag>`, `<tag>`, and `latest`. The Dockerfile pins the underlying OpenUSD base (`USD_VERSION` ARG, currently `26.05`) and the UFG commit (`UFG_VERSION` ARG) — bump those in `Dockerfile` when you want to move to a new base or UFG revision, then cut a new tag.

### Acknowledgements

This tool relies on the following open source projects.

-   [Pixar OpenUSD](https://github.com/PixarAnimationStudios/OpenUSD)
-   [Apple USDZ Schemas](https://developer.apple.com/documentation/arkit/usdz_schemas_for_ar)
-   [Assimp](https://github.com/assimp/assimp)
-   [Plattar/usd_from_gltf](https://github.com/Plattar/usd_from_gltf) (fork of Google's [usd_from_gltf](https://github.com/google/usd_from_gltf))
