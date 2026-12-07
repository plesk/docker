# Dockerfiles for Plesk

[![Test Status](https://github.com/plesk/docker/actions/workflows/test.yml/badge.svg)](https://github.com/plesk/docker/actions/workflows/test.yml)

Dockerfiles for building Plesk images.

# Ready to Use Images

Ready to use images are published at [Docker Hub](https://hub.docker.com/r/plesk/plesk/).

Create a container based on published image for evaluation purposes:

    docker run -d \
        --tmpfs /tmp \
        --tmpfs /run \
        --tmpfs /run/lock \
        -v /sys/fs/cgroup:/sys/fs/cgroup \
        --cgroupns=host \
        --cap-add SYS_ADMIN \
        --security-opt apparmor=unconfined \
        -p 8880:8880 \
        plesk/plesk

Use Docker host IP address and 8880 port for URL to open it in the browser. The following command can be used in the terminal:

    open http://localhost:8880

Default login and password: `admin` / `changeme1Q**`

## Apple Silicon

Use the host-side launcher for the AMD64 image on an ARM64 Docker host:

```sh
./run-plesk.sh
```

Open `http://localhost:8880`

On first use, a disposable compiler container prepares a small compatibility library. Subsequent launches and
restarts use cached files under `runtime/.cache/` and do not install packages in the Plesk container. Files are
mounted read-only, and systemd overrides are recreated on the `/run` tmpfs at every boot.

## Typical port mapping

Create a container with typical port mapping:

    docker run -d \
        --tmpfs /tmp \
        --tmpfs /run \
        --tmpfs /run/lock \
        -v /sys/fs/cgroup:/sys/fs/cgroup \
        --cgroupns=host \
        --cap-add SYS_ADMIN \
        --security-opt apparmor=unconfined \
        -p 80:80 \
        -p 443:443 \
        -p 8880:8880 \
        -p 8443:8443 \
        -p 8447:8447 \
        plesk/plesk

# How To Build And Test

Here is an example on how to build the image manually:

    cd latest ; docker build --no-cache --build-arg "LICENSE=A00E00-KYWP12-PJXQ79-DEJ067-ZS9P61" -t plesk/plesk .

Create a container to test the image:

    docker run -d \
        --tmpfs /tmp \
        --tmpfs /run \
        --tmpfs /run/lock \
        -v /sys/fs/cgroup:/sys/fs/cgroup \
        --cgroupns=host \
        --cap-add SYS_ADMIN \
        --security-opt apparmor=unconfined \
        -p 8880:8880 \
        plesk/plesk
