// SPDX-License-Identifier: GPL-2.0
/*
 * hello – premier module noyau
 *
 * Objectifs :
 *  - afficher un message au chargement (insmod) et au déchargement (rmmod)
 *  - accepter un paramètre :          insmod hello.ko who=ISIR
 *  - exposer un fichier /proc/hello :  cat /proc/hello
 *                                      -> Bonjour ISIR depuis le noyau !
 *
 * Pour tester dans la VM :  insmod hello.ko who=ISIR ; lsmod ;
 *                           cat /proc/hello ; rmmod hello ; dmesg | tail
 */
#include <linux/module.h>
#include <linux/init.h>
#include <linux/proc_fs.h>
#include <linux/seq_file.h>

/*
 * Paramètre du module : une chaîne « who », valeur par défaut "monde".
 * A FAIRE : déclarer la variable, puis la rendre réglable au chargement
 *           (module_param) et la documenter (MODULE_PARM_DESC).
 */
/* A FAIRE */


/*
 * Fonction appelée quand on lit /proc/hello.
 * A FAIRE : écrire « Bonjour <who> depuis le noyau ! » dans le seq_file m
 *           (voir seq_printf).
 */
static int hello_show(struct seq_file *m, void *v)
{
	/* A FAIRE */
	return 0;
}

/*
 * Fonction appelée au chargement du module (insmod).
 * A FAIRE : - créer l'entrée /proc/hello qui utilise hello_show
 *             (voir proc_create_single) ; en cas d'échec, renvoyer -ENOMEM
 *           - afficher un message dans le journal du noyau (pr_info)
 */
static int __init hello_init(void)
{
	/* A FAIRE */
	return 0;
}

/*
 * Fonction appelée au déchargement du module (rmmod).
 * A FAIRE : supprimer /proc/hello (remove_proc_entry) et afficher un message.
 */
static void __exit hello_exit(void)
{
	/* A FAIRE */
}

/*
 * A FAIRE : indiquer au noyau quelles fonctions appeler au chargement et
 *           au déchargement (module_init / module_exit).
 */
/* A FAIRE */

/*
 * A FAIRE : décrire le module : licence (obligatoire, sinon la compilation
 *           échoue), auteur, description  (MODULE_LICENSE, MODULE_AUTHOR,
 *           MODULE_DESCRIPTION).  Vérifier ensuite avec : modinfo hello.ko
 */
/* A FAIRE */
