# syntax=docker/dockerfile:1.7

# Python XRUtils — adds 3D conversion tools on top of python-usd-ar.
#
# Tools included:
#   * assimp       (https://github.com/assimp/assimp)
#   * usd_from_gltf — Plattar fork of Google UFG (https://github.com/Plattar/usd_from_gltf)
#
# USD_VERSION pins the python-usd-ar base; this image follows its own version
# scheme (set by the git tag at publish time) decoupled from OpenUSD releases.
ARG USD_VERSION=26.05
FROM ghcr.io/plattar/python-usd-ar:version-${USD_VERSION}

LABEL org.opencontainers.image.source="https://github.com/Plattar/python-xrutils"
LABEL org.opencontainers.image.description="Pixar OpenUSD + Apple AR schemas + assimp + usd_from_gltf"
LABEL org.opencontainers.image.licenses="Apache-2.0"
LABEL org.opencontainers.image.vendor="Plattar"

# Tool versions (overridable at build time via --build-arg)
ARG ASSIMP_VERSION=6.0.5
ARG UFG_VERSION=3bad954b944fc097200ea4171fe76f9ded82ca9a
# Draco is a build-from-source dependency of UFG. Pinning to a known-good tag.
ARG DRACO_VERSION=1.5.7
# stb_image.h is a single-header library — pin to a specific commit for reproducibility.
ARG STB_IMAGE_COMMIT=f0569113c93ad095470c54bf34a17b36646bbbb5

ENV ASSIMP_VERSION=${ASSIMP_VERSION}
ENV UFG_VERSION=${UFG_VERSION}

ENV BASE_DIR=/usr/src/app

# ASSIMP env
ENV ASSIMP_BIN_PATH=${BASE_DIR}/xrutils/assimp/bin
ENV ASSIMP_LIB_PATH=${BASE_DIR}/xrutils/assimp/lib
ENV PATH=${PATH}:${ASSIMP_BIN_PATH}
ENV LD_LIBRARY_PATH=${LD_LIBRARY_PATH}:${ASSIMP_LIB_PATH}

# UFG env
ENV UFG_BIN_PATH=${BASE_DIR}/xrutils/ufg/bin
ENV UFG_LIB_PATH=${BASE_DIR}/xrutils/ufg/lib
ENV UFG_PLUGIN_PATH=${BASE_DIR}/xrutils/ufg/plugin/usd
ENV PATH=${PATH}:${UFG_BIN_PATH}
ENV LD_LIBRARY_PATH=${LD_LIBRARY_PATH}:${UFG_LIB_PATH}
# Make the glTF SdfFileFormat plugin discoverable by USD's plugin loader.
ENV PXR_PLUGINPATH_NAME=${PXR_PLUGINPATH_NAME:+${PXR_PLUGINPATH_NAME}:}${UFG_PLUGIN_PATH}

WORKDIR ${BASE_DIR}

RUN set -eux; \
	apt-get update; \
	apt-get install -y --no-install-recommends \
	git \
	ca-certificates \
	curl \
	build-essential \
	cmake \
	pkg-config \
	# UFG external deps (matches the find_package list in usd_from_gltf/CMakeLists.txt)
	libpng-dev \
	libturbojpeg0-dev \
	libgif-dev \
	zlib1g-dev \
	libtclap-dev \
	nlohmann-json3-dev; \
	rm -rf /var/lib/apt/lists/*; \
	mkdir -p xrutils; \
	# --- Assimp -----------------------------------------------------------
	git clone --branch "v${ASSIMP_VERSION}" --depth 1 https://github.com/assimp/assimp assimpsrc; \
	cmake -S assimpsrc -B assimpsrc/build \
	-DCMAKE_BUILD_TYPE=Release \
	-DCMAKE_INSTALL_PREFIX="${BASE_DIR}/xrutils/assimp" \
	-DCMAKE_INSTALL_LIBDIR=lib \
	-DBUILD_SHARED_LIBS=ON \
	-DASSIMP_BUILD_ASSIMP_TOOLS=ON \
	-DASSIMP_BUILD_TESTS=OFF \
	-DASSIMP_BUILD_SAMPLES=OFF \
	-DASSIMP_WARNINGS_AS_ERRORS=OFF \
	-DASSIMP_BUILD_ZLIB=ON \
	-DASSIMP_INSTALL=ON \
	-DASSIMP_INSTALL_PDB=OFF; \
	cmake --build assimpsrc/build -j"$(nproc)"; \
	cmake --install assimpsrc/build; \
	# Trim install footprint — keep runtime only.
	rm -rf \
	"${BASE_DIR}/xrutils/assimp/include" \
	"${BASE_DIR}/xrutils/assimp/lib/cmake" \
	"${BASE_DIR}/xrutils/assimp/lib/pkgconfig"; \
	rm -rf assimpsrc; \
	# --- stb_image.h (single header) -------------------------------------
	mkdir -p /usr/local/include/stb; \
	curl -fsSL \
	"https://raw.githubusercontent.com/nothings/stb/${STB_IMAGE_COMMIT}/stb_image.h" \
	-o /usr/local/include/stb/stb_image.h; \
	# --- Draco (built from source for reproducibility) -------------------
	# PIC is required because libdraco.a gets linked into the ufg_plugin shared
	# library; AArch64's PG_HI21 relocations can't be used in a .so otherwise.
	git clone --branch "${DRACO_VERSION}" --depth 1 https://github.com/google/draco dracosrc; \
	cmake -S dracosrc -B dracosrc/build \
	-DCMAKE_BUILD_TYPE=Release \
	-DCMAKE_INSTALL_PREFIX=/usr/local \
	-DBUILD_SHARED_LIBS=OFF \
	-DCMAKE_POSITION_INDEPENDENT_CODE=ON \
	-DDRACO_TRANSCODER_SUPPORTED=OFF; \
	cmake --build dracosrc/build -j"$(nproc)"; \
	cmake --install dracosrc/build; \
	rm -rf dracosrc; \
	# --- usd_from_gltf (Plattar fork, pinned to UFG_VERSION) --------------
	git clone https://github.com/Plattar/usd_from_gltf ufgsrc; \
	(cd ufgsrc && git checkout "${UFG_VERSION}"); \
	cmake -S ufgsrc -B ufgsrc/build \
	-DCMAKE_BUILD_TYPE=Release \
	-DUSD_DIR="${USD_BUILD_PATH}" \
	-DSTB_IMAGE_INCLUDE_DIR=/usr/local/include/stb \
	-DCMAKE_PREFIX_PATH="/usr/local;${USD_BUILD_PATH}"; \
	cmake --build ufgsrc/build -j"$(nproc)"; \
	cmake --install ufgsrc/build --prefix "${BASE_DIR}/ufg"; \
	mkdir -p xrutils/ufg; \
	mv "${BASE_DIR}/ufg/bin" "${UFG_BIN_PATH}"; \
	mv "${BASE_DIR}/ufg/lib" "${UFG_LIB_PATH}"; \
	if [ -d "${BASE_DIR}/ufg/plugin" ]; then \
	mkdir -p "${BASE_DIR}/xrutils/ufg/plugin"; \
	mv "${BASE_DIR}/ufg/plugin/usd" "${UFG_PLUGIN_PATH}"; \
	fi; \
	rm -rf ufgsrc "${BASE_DIR}/ufg"; \
	# --- cleanup ----------------------------------------------------------
	apt-get purge -y \
	git \
	curl \
	build-essential \
	cmake \
	pkg-config \
	libpng-dev \
	libturbojpeg0-dev \
	libgif-dev \
	zlib1g-dev \
	libtclap-dev \
	nlohmann-json3-dev; \
	apt-get autoremove -y; \
	apt-get autoclean -y; \
	# Reinstall the runtime shared libs that UFG was linked against.
	apt-get update; \
	apt-get install -y --no-install-recommends \
	libpng16-16 \
	libturbojpeg0 \
	libgif7 \
	zlib1g; \
	rm -rf /var/lib/apt/lists/* /usr/local/include/stb /usr/local/lib/cmake/draco /usr/local/lib/libdraco.a /usr/local/include/draco
