#!/bin/bash
### Copyright 1999-2026. WebPros International GmbH.

set -euo pipefail

image=plesk/plesk
run=(docker run --platform linux/amd64 -d
    --name plesk
    --tmpfs /tmp --tmpfs /run --tmpfs /run/lock
    -v /sys/fs/cgroup:/sys/fs/cgroup
    --cgroupns=host --cap-add SYS_ADMIN
    --security-opt apparmor=unconfined
    -p 127.0.0.1:8880:8880)

case "$(docker info --format '{{.Architecture}}')" in
    amd64|x86_64) exec "${run[@]}" "$image" /sbin/init ;;
esac

asset_dir=$("$(dirname "$0")/runtime/prepare.sh")

exec "${run[@]}" \
    --mount "type=bind,source=$asset_dir,target=/opt/plesk-runtime,readonly" \
    "$image" /bin/bash /opt/plesk-runtime/bootstrap.sh
