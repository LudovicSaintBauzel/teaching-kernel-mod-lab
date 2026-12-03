# Environnement de développement de modules noyau Linux
# Fonctionne sur hôtes Linux, macOS (Intel / Apple Silicon) et Windows.
FROM debian:bookworm-slim

RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        build-essential bc bison flex libelf-dev libssl-dev \
        cpio xz-utils bzip2 wget ca-certificates kmod \
        busybox-static qemu-system-x86 qemu-system-arm \
    && rm -rf /var/lib/apt/lists/*

# Version du noyau compilé pour la VM de test (modifiable : --build-arg KVER=...)
ARG KVER=6.12.10
ENV KVER=${KVER}

WORKDIR /work
CMD ["bash"]
