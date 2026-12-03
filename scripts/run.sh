#!/bin/bash
# Compile les modules puis démarre la VM QEMU avec ces modules.
#   run.sh [--test] [module ...]   (par défaut : tous les modules de obj-m)
source "$(dirname "$0")/common.sh"

MODE=shell
if [ "${1:-}" = "--test" ]; then MODE=test; shift; fi

[ -e "$KDIR/$KIMAGE" ] || bash "$(dirname "$0")/build-kernel.sh"

# Dossier des modules : modules/ (TP) ou solutions/ (corrigé, KMOD_DIR=solutions)
SRCDIR="$WORK/${KMOD_DIR:-modules}"
[ -f "$SRCDIR/Makefile" ] || { echo "Pas de Makefile dans $SRCDIR" >&2; exit 1; }

# --- Compilation : tous les modules listés dans obj-m du Makefile ---
ROOT=$(mktemp -d)
mkdir -p "$ROOT"/{bin,proc,sys,dev,tmp,modules}
echo ">> Compilation de ${KMOD_DIR:-modules}/ (obj-m du Makefile)"
rm -f "$SRCDIR"/*.ko
if ! make -s -C "$KDIR" M="$SRCDIR" modules; then
  echo "Échec de compilation" >&2; fix_owner "$SRCDIR"; exit 1
fi
fix_owner "$SRCDIR"
shopt -s nullglob
KOS=("$SRCDIR"/*.ko)
[ ${#KOS[@]} -gt 0 ] || { echo "Aucun module compilé : remplis obj-m dans ${KMOD_DIR:-modules}/Makefile (ex. obj-m := hello.o)" >&2; exit 1; }

# Sans argument : tous les .ko ; sinon seulement ceux demandés
if [ $# -eq 0 ]; then
  cp "${KOS[@]}" "$ROOT/modules/"
else
  for m in "$@"; do
    [ -f "$SRCDIR/$m.ko" ] || { echo "$m.ko introuvable : $m.o est-il dans obj-m ?" >&2; exit 1; }
    cp "$SRCDIR/$m.ko" "$ROOT/modules/"
  done
fi
echo ">> Modules : $(cd "$ROOT/modules" && ls)"

# --- Programmes utilisateur : user/*.c -> exécutables statiques dans la VM ---
for c in "$SRCDIR"/user/*.c; do
  p=$(basename "$c" .c)
  echo ">> Compilation du programme utilisateur $p"
  gcc -static -O2 -Wall -I"$SRCDIR" -o "$ROOT/modules/$p" "$c" \
    || { echo "Échec de compilation de user/$p.c" >&2; exit 1; }
done

# --- initramfs : busybox + modules + script d'init ---
cp "$(command -v busybox)" "$ROOT/bin/busybox"
cp "$(dirname "$0")/init" "$ROOT/init"; chmod +x "$ROOT/init"
(cd "$ROOT" && find . | cpio -o -H newc --quiet) > /tmp/initramfs.cpio
rm -rf "$ROOT"

# --- Lancement de QEMU ---
ACCEL="-accel tcg"
if [ -w /dev/kvm ]; then ACCEL="-accel kvm"; [ "$KARCH" = x86_64 ] && ACCEL="$ACCEL -cpu host"; fi
[ "$MODE" = shell ] && echo ">> Démarrage de la VM (quitter : 'exit' ou Ctrl-A puis X)"
exec $QEMU $QMACHINE $ACCEL -m 256M -smp 2 -nographic -no-reboot \
  -kernel "$KDIR/$KIMAGE" -initrd /tmp/initramfs.cpio \
  -append "console=$CONSOLE loglevel=7 panic=-1 oops=panic KMOD_MODE=$MODE"
