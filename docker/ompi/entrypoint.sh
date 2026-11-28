#!/bin/sh
set -eu

# Started as root: hand /out to the owner of the mounted source and become
# that owner, so that what the build writes belongs to them. Step down only
# when the owner is not root. A root-owned source (a checkout made by root, or
# any bind mount under rootless Docker or Podman, where the host user is uid 0
# in here) has no one to step down to, and re-executing as root would arrive
# at this test again, forever; so it is built as root, said once on stderr.
# The project's own build scripts run below either way, as whoever this is.
if [ "$(id -u)" = "0" ]; then
    TARGET=$(stat -c %u:%g /ompi)
    chown "$TARGET" /out
    if [ "${TARGET%%:*}" != "0" ]; then
        exec gosu "$TARGET" "$0" "$@"
    fi
    echo "entrypoint: /ompi is owned by root; building and indexing it as root" >&2
fi

cd /ompi

perl autogen.pl

./configure \
  --enable-debug \
  --enable-mem-debug \
  --enable-heterogeneous \
  --enable-ipv6 \
  --enable-mpi-fortran \
  --enable-mpi1-compatibility \
  --enable-oshmem \
  --enable-oshmem-fortran \
  --enable-spc \
  --enable-devel-headers \
  --with-devel-headers \
  --with-cuda=/usr \
  --with-rocm=/usr \
  --with-ucx \
  --with-ofi \
  --with-libnl \
  --with-valgrind \
  --with-cma \
  --with-libevent \
  --with-hwloc \
  --with-pmix=internal

bear -- make -j"$(nproc)"

exec askl-clang-indexer /ompi \
  --project ompi \
  -j "$(nproc)" \
  --progress \
  -o /out \
  "$@"
