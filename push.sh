#!/bin/sh

# Push a local build to GHCR. Usage: ./push.sh <xrutils-version>
# Requires `docker login ghcr.io` first.

set -eu

if [ "$#" -ne 1 ]; then
	echo "usage: $0 <xrutils-version>" >&2
	exit 1
fi

XRUTILS_VERSION="$1"
IMAGE="ghcr.io/plattar/python-xrutils"

docker tag "${IMAGE}:latest" "${IMAGE}:version-${XRUTILS_VERSION}"
docker push "${IMAGE}:version-${XRUTILS_VERSION}"
docker tag  "${IMAGE}:version-${XRUTILS_VERSION}" "${IMAGE}:latest"
