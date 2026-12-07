#!/bin/bash
### Copyright 1999-2026. WebPros International GmbH.

set -euo pipefail

src=$(cd "$(dirname "$0")" && pwd)
out="$src/.cache"

if [[ ! "$out/compat.so" -nt "$src/compat.c" ]]; then
    echo "Building the Plesk compatibility library..." >&2
    mkdir -p "$out"
    docker run --rm --platform linux/amd64 --entrypoint /bin/sh \
        -v "$src:/src:ro" -v "$out:/out" plesk/plesk -ec '
            apt-get update -qq
            DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends tcc libc6-dev
            tcc -Wall -Werror -shared -o /out/compat.so.tmp /src/compat.c -ldl
            LD_PRELOAD=/out/compat.so.tmp /bin/true
            mv /out/compat.so.tmp /out/compat.so
        ' >&2
fi
cp "$src/bootstrap.sh" "$out/"
echo "$out"
