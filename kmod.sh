#!/usr/bin/env bash
# Lanceur pour Linux et macOS.  Usage : ./kmod.sh <commande> [arguments]
set -euo pipefail
cd "$(dirname "$0")"

IMAGE=kmod-lab
VOLUME=kmod-lab-kernel

usage() {
  cat <<U
Commandes :
  setup              construit l'image Docker et compile le noyau (une fois, ~5-15 min)
  run  [module…]     compile les modules et ouvre un shell dans la VM de test
  test [module…]     compile, charge puis décharge chaque module automatiquement
  new  <nom>         crée modules/<nom>.c (module minimal) à ajouter dans obj-m
  shell [module…]    démarre la VM de test et ouvre un shell root dedans
                     (insmod, rmmod, lsmod, mknod… ; modules dans /modules)
  container          shell dans le conteneur Docker (make, outils…)
  clean              supprime l'image et le noyau compilé
  clear-all          supprime les fichiers de compilation des modules (dossier prêt à zipper)

Pour tester le corrigé : KMOD_DIR=solutions ./kmod.sh shell
U
}

ensure_image() {
  docker image inspect "$IMAGE" >/dev/null 2>&1 || docker build -t "$IMAGE" .
}

drun() {
  local opts=(--rm -v "$PWD":/work -v "$VOLUME":/kernel -e KMOD_DIR="${KMOD_DIR:-modules}")
  [ -t 0 ] && opts+=(-it)
  [ -e /dev/kvm ] && [ "$(uname -s)" = Linux ] && opts+=(--device /dev/kvm)
  docker run "${opts[@]}" "$IMAGE" "$@"
}

# Fichiers générés par la compilation des modules (cf. .gitignore)
clear_all() {
  local dirs=(); for d in modules solutions; do [ -d "$d" ] && dirs+=("$d"); done
  find "${dirs[@]}" \( -name '*.o' -o -name '*.ko' -o -name '*.mod' -o -name '*.mod.c' \
       -o -name '*.cmd' -o -name Module.symvers -o -name modules.order \) -type f -print -delete
  find "${dirs[@]}" -name .tmp_versions -type d -prune -print -exec rm -rf {} +
  echo ">> Dossier nettoyé : il ne reste que les sources"
}

cmd="${1:-help}"; shift || true
case "$cmd" in
  setup) docker build -t "$IMAGE" . && drun bash scripts/build-kernel.sh ;;
  run)   ensure_image; drun bash scripts/run.sh "$@" ;;
  test)  ensure_image; drun bash scripts/run.sh --test "$@" ;;
  new)   ensure_image; drun bash scripts/new-module.sh "$@" ;;
  shell) ensure_image; drun bash scripts/run.sh "$@" ;;
  container) ensure_image; drun bash ;;
  clear-all) clear_all ;;
  clean) docker rmi "$IMAGE" 2>/dev/null || true; docker volume rm "$VOLUME" 2>/dev/null || true ;;
  *)     usage ;;
esac
