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
    TARGET=$(stat -c %u:%g /rdma-core)
    chown "$TARGET" /out
    if [ "${TARGET%%:*}" != "0" ]; then
        exec gosu "$TARGET" "$0" "$@"
    fi
    echo "entrypoint: /rdma-core is owned by root; building and indexing it as root" >&2
fi

cd /rdma-core

rm -rf build

cmake -B build -GNinja \
  -DCMAKE_EXPORT_COMPILE_COMMANDS=1 \
  -DCMAKE_BUILD_TYPE=RelWithDebInfo \
  -DENABLE_RESOLVE_NEIGH=1 \
  -DENABLE_VALGRIND=1 \
  -DENABLE_IBDIAGS_COMPAT=True \
  -DIN_PLACE=1

ninja -C build -j"$(nproc)"

exec askl-clang-indexer /rdma-core/build \
  --project rdma-core \
  -j "$(nproc)" \
  --progress \
  --git-root /rdma-core \
  -o /out \
  "$@"
