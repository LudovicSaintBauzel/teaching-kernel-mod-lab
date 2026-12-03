#!/bin/bash
# Crée un nouveau module vide : new-module.sh <nom>  ->  modules/<nom>.c
source "$(dirname "$0")/common.sh"
NAME="${1:?Usage : new <nom_du_module>}"
[[ "$NAME" =~ ^[a-z_][a-z0-9_]*$ ]] || { echo "Nom invalide (lettres minuscules, chiffres, _)"; exit 1; }
DEST="$WORK/modules/$NAME.c"
[ -e "$DEST" ] && { echo "$DEST existe déjà"; exit 1; }
cat > "$DEST" <<C
// SPDX-License-Identifier: GPL-2.0
#include <linux/module.h>
#include <linux/init.h>

static int __init ${NAME}_init(void)
{
	pr_info("$NAME: chargé\n");
	return 0;
}

static void __exit ${NAME}_exit(void)
{
	pr_info("$NAME: déchargé\n");
}

module_init(${NAME}_init);
module_exit(${NAME}_exit);

MODULE_LICENSE("GPL");
C
fix_owner "$DEST"
echo ">> Module créé : modules/$NAME.c"
echo ">> Ajoute $NAME.o à obj-m dans modules/Makefile pour le compiler"
