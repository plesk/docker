#!/bin/bash
### Copyright 1999-2026. WebPros International GmbH.

# Container entry point: starts systemd, applying workarounds first when the AMD64 image
# runs under x86-64 emulation on an ARM64 host (Docker on Apple Silicon).

set -euo pipefail

compat_lib=/usr/local/lib/plesk-compat.so

# Rosetta reports "VirtualApple" as the CPU vendor. QEMU exposes the host ARM cpuinfo,
# which has no vendor_id at all, while a real x86-64 CPU always has one.
emulation=
if grep -qsE '^vendor_id[[:space:]]*:[[:space:]]*VirtualApple' /proc/cpuinfo; then
    emulation=Rosetta
elif [[ -r /proc/cpuinfo ]] && ! grep -qs '^vendor_id' /proc/cpuinfo; then
    emulation=QEMU
fi

if [[ -n "$emulation" ]]; then
    echo "x86-64 emulation detected ($emulation), applying systemd workarounds." >&2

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

    export LD_PRELOAD="$compat_lib${LD_PRELOAD:+:$LD_PRELOAD}"
fi

exec /sbin/init "$@"
