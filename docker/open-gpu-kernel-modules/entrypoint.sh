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
    TARGET=$(stat -c %u:%g /open-gpu-kernel-modules)
    chown "$TARGET" /out
    if [ "${TARGET%%:*}" != "0" ]; then
        exec gosu "$TARGET" "$0" "$@"
    fi
    echo "entrypoint: /open-gpu-kernel-modules is owned by root; building and indexing it as root" >&2
fi

cd /open-gpu-kernel-modules

# Debian splits kernel headers: source headers in -common, generated
# files (.config, include/generated) in the arch dir that
# /lib/modules/<ver>/build points to. conftest.sh needs both.
SYSOUT=$(readlink -f /lib/modules/*/build)
SYSSRC=$(ls -d /usr/src/linux-headers-*-common | head -n 1)
export SYSSRC SYSOUT

make clean
bear -- make modules -j"$(nproc)"

exec askl-clang-indexer /open-gpu-kernel-modules \
  --project open-gpu-kernel-modules \
  -j "$(nproc)" \
  --progress \
  --modules kbuild \
  -o /out \
  "$@"
