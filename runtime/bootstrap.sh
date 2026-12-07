#!/bin/bash
### Copyright 1999-2026. WebPros International GmbH.

set -euo pipefail

asset_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
if [[ ! -r "$asset_dir/compat.so" ]]; then
    echo "Missing compat.so; run the host launcher to prepare runtime assets." >&2
    exit 1
fi

for unit in systemd-tmpfiles-setup.service \
    systemd-tmpfiles-setup-dev.service \
    systemd-tmpfiles-setup-dev-early.service \
    systemd-sysusers.service systemd-sysctl.service; do
    mkdir -p "/run/systemd/system/$unit.d"
    printf '[Service]\nImportCredential=\n' > "/run/systemd/system/$unit.d/90-plesk-emulation.conf"
done

for unit in systemd-journald.service systemd-logind.service; do
    mkdir -p "/run/systemd/system/$unit.d"
    printf '[Service]\nMemoryDenyWriteExecute=no\n' > "/run/systemd/system/$unit.d/90-plesk-emulation.conf"
done

export LD_PRELOAD="$asset_dir/compat.so${LD_PRELOAD:+:$LD_PRELOAD}"

exec /sbin/init
