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
    TARGET=$(stat -c %u:%g /ucx)
    chown "$TARGET" /out
    if [ "${TARGET%%:*}" != "0" ]; then
        exec gosu "$TARGET" "$0" "$@"
    fi
    echo "entrypoint: /ucx is owned by root; building and indexing it as root" >&2
fi

cd /ucx

./autogen.sh

./contrib/configure-release \
  --enable-cma \
  --enable-mt \
  --enable-experimental-api \
  --enable-devel-headers \
  --enable-examples \
  --enable-test-apps \
  --with-valgrind \
  --with-verbs \
  --with-rdmacm \
  --with-rc \
  --with-ud \
  --with-dc \
  --with-mlx5 \
  --with-ib-hw-tm \
  --with-dm \
  --with-devx \
  --with-fuse3 \
  --with-bfd \
  --with-efa \
  --with-cuda=/usr \
  --with-rocm=/usr \
  --with-gdrcopy=/usr/local

bear -- make -j"$(nproc)"

exec askl-clang-indexer /ucx \
  --project ucx \
  -j "$(nproc)" \
  --progress \
  -o /out \
  "$@"
