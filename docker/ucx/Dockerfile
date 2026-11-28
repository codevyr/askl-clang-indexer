# syntax=docker/dockerfile:1.7

ARG BASE_IMAGE=askl-clang-indexer:latest

FROM ${BASE_IMAGE}

USER root

# Enable non-free for CUDA packages
RUN sed -i 's/Components: main/Components: main contrib non-free non-free-firmware/' \
    /etc/apt/sources.list.d/debian.sources

RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    make gcc g++ automake autoconf libtool pkg-config \
    bear git ca-certificates \
    libibverbs-dev librdmacm-dev \
    libnuma-dev \
    libfuse3-dev \
    libbfd-dev libiberty-dev \
    valgrind \
    nvidia-cuda-dev \
    libamdhip64-dev hipcc \
    && rm -rf /var/lib/apt/lists/*

# gdrcopy - no Debian package, build lib + headers from source.
# Pinned by full commit hash, not by tag: its makefile runs as root here, and
# a tag is a name the upstream owner can move. The checkout is compared with
# the pin, so a tag or branch name in its place fails the build.
# c91ad9f178e5fb729fc5b6dc62a77c3bb364d6c9 is what tag v2.5.2 points at.
ARG GDRCOPY_COMMIT=c91ad9f178e5fb729fc5b6dc62a77c3bb364d6c9
RUN git init -q /tmp/gdrcopy && \
    cd /tmp/gdrcopy && \
    git fetch -q --depth 1 https://github.com/NVIDIA/gdrcopy.git "${GDRCOPY_COMMIT}" && \
    git checkout -q FETCH_HEAD && \
    if [ "$(git rev-parse HEAD)" != "${GDRCOPY_COMMIT}" ]; then \
        echo "gdrcopy: checked out $(git rev-parse HEAD), not the pinned ${GDRCOPY_COMMIT}" >&2; \
        exit 1; \
    fi && \
    make CUDA=/usr prefix=/usr/local lib lib_install && \
    ldconfig && \
    rm -rf /tmp/gdrcopy

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

ENV HOME=/tmp
WORKDIR /ucx

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
