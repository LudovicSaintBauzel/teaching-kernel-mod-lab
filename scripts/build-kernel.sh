#!/bin/bash
# Télécharge et compile un noyau minimal pour la VM de test (une seule fois).
source "$(dirname "$0")/common.sh"

SRC="$KROOT/linux-$KVER"
if [ ! -d "$SRC" ]; then
  mkdir -p "$KROOT/tmp" && cd "$KROOT/tmp"
  if [ -n "${KERNEL_TARBALL:-}" ]; then
    echo ">> Extraction de $KERNEL_TARBALL"
    tar xf "$KERNEL_TARBALL"
  else
    URL="https://cdn.kernel.org/pub/linux/kernel/v${KVER%%.*}.x/linux-$KVER.tar.xz"
    echo ">> Téléchargement de $URL"
    wget -q --show-progress -O - "$URL" | tar xJ
  fi
  mv "$KROOT"/tmp/*/ "$SRC" && rm -rf "$KROOT/tmp"
fi
ln -sfn "$SRC" "$KDIR"
cd "$SRC"

if [ ! -f .config ]; then
  echo ">> Configuration minimale (tinyconfig + options utiles)"
  make ARCH=$KARCH tinyconfig >/dev/null
  # Socle : 64 bits, console série, initramfs, exécutables, modules
  scripts/config -e 64BIT -e PRINTK -e PRINTK_TIME -e EARLY_PRINTK -e BUG \
    -e TTY -e UNIX98_PTYS -e SERIAL_8250 -e SERIAL_8250_CONSOLE \
    -e SERIAL_AMBA_PL011 -e SERIAL_AMBA_PL011_CONSOLE \
    -e BLK_DEV_INITRD -e BINFMT_ELF -e BINFMT_SCRIPT \
    -e PROC_FS -e SYSFS -e DEVTMPFS -e DEVTMPFS_MOUNT -e TMPFS -e SHMEM \
    -e FUTEX -e EPOLL -e SIGNALFD -e TIMERFD -e EVENTFD -e FILE_LOCKING \
    -e MULTIUSER -e POSIX_TIMERS -e MODULES -e MODULE_UNLOAD -e MODULE_FORCE_UNLOAD
  # Confort de débogage : symboles dans les oops, debugfs, détection de bugs courants
  scripts/config -e DEBUG_KERNEL -e KALLSYMS -e KALLSYMS_ALL -e DEBUG_FS -e DEBUG_FS_ALLOW_ALL \
    -e MAGIC_SYSRQ -e DEBUG_BUGVERBOSE -e STACKTRACE -e DETECT_HUNG_TASK -e SOFTLOCKUP_DETECTOR
  # Options souvent utilisées dans les TPs (char devices, timers, workqueues sont déjà là)
  scripts/config -e HIGH_RES_TIMERS -e PROC_SYSCTL -e SYSFS_SYSCALL
  make ARCH=$KARCH olddefconfig >/dev/null
fi

echo ">> Compilation du noyau $KVER ($KARCH) avec $(nproc) cœurs…"
make ARCH=$KARCH -j"$(nproc)" >/dev/null
make ARCH=$KARCH modules_prepare >/dev/null
echo ">> Noyau prêt : $SRC/$KIMAGE"
