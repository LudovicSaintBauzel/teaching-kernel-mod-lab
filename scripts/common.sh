# Variables communes (sourcé par les autres scripts)
set -euo pipefail

KVER="${KVER:-6.12.10}"
KROOT="${KROOT:-/kernel}"          # volume Docker : sources + build du noyau
KDIR="$KROOT/linux"                # lien vers linux-$KVER
WORK="${WORK:-/work}"              # dossier du projet (monté depuis l'hôte)

case "$(uname -m)" in
  x86_64)        KARCH=x86_64; KIMAGE=arch/x86/boot/bzImage
                 QEMU=qemu-system-x86_64; QMACHINE=""; CONSOLE=ttyS0 ;;
  aarch64|arm64) KARCH=arm64;  KIMAGE=arch/arm64/boot/Image
                 QEMU=qemu-system-aarch64; QMACHINE="-M virt -cpu max"; CONSOLE=ttyAMA0 ;;
  *) echo "Architecture non supportée : $(uname -m)" >&2; exit 1 ;;
esac

# Redonne les fichiers générés à l'utilisateur de l'hôte (utile sous Linux)
fix_owner() { chown -R "$(stat -c %u:%g "$WORK")" "$@" 2>/dev/null || true; }
