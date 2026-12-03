// SPDX-License-Identifier: GPL-2.0
/*
 * chardev – un périphérique caractère (char device)
 *
 * Le module réserve un numéro majeur et garde en mémoire le dernier
 * texte écrit (au plus 256 octets).  Le fichier spécial dans /dev n'est
 * PAS créé par le module : on le crée à la main avec mknod.
 *
 * Pour tester dans la VM :
 *   insmod chardev.ko
 *   cat /proc/devices                   # trouver la ligne "<majeur> chardev"
 *   mknod /dev/chardev c <majeur> 0
 *   echo bonjour > /dev/chardev
 *   cat /dev/chardev                    # -> bonjour
 *   rm /dev/chardev ; rmmod chardev ; dmesg | tail
 */
#include <linux/module.h>
#include <linux/init.h>
#include <linux/fs.h>
#include <linux/uaccess.h>
#include <linux/mutex.h>

#define DEV_NAME "chardev"
#define BUF_SIZE 256

static int major;               /* numéro majeur obtenu à l'enregistrement */
static char buf[BUF_SIZE];      /* dernier texte écrit */
static size_t buf_len;          /* nombre d'octets valides dans buf */
static DEFINE_MUTEX(buf_lock);  /* protège buf et buf_len */

/*
 * Appelée à chaque open() sur /dev/chardev.
 * A FAIRE : afficher un message avec le numéro mineur (iminor).
 */
static int chardev_open(struct inode *inode, struct file *f)
{
	/* A FAIRE */
	return 0;
}

/*
 * Appelée au close() du dernier descripteur.
 * A FAIRE : afficher un message.
 */
static int chardev_release(struct inode *inode, struct file *f)
{
	/* A FAIRE */
	return 0;
}

/*
 * read() : copier vers l'espace utilisateur (ubuf) au plus count octets
 * de buf, à partir de la position *ppos, puis avancer *ppos.
 * Renvoyer le nombre d'octets copiés, 0 en fin de fichier.
 * A FAIRE : prendre le verrou, copier (simple_read_from_buffer, ou
 *           copy_to_user à la main), relâcher le verrou.
 * Attention : on ne peut PAS lire ubuf ou y écrire directement.
 */
static ssize_t chardev_read(struct file *f, char __user *ubuf,
			    size_t count, loff_t *ppos)
{
	/* A FAIRE */
	return 0;
}

/*
 * write() : copier depuis l'espace utilisateur au plus BUF_SIZE octets
 * dans buf, et mettre à jour buf_len.
 * Renvoyer le nombre d'octets « consommés » (count), ou -EFAULT si la
 * copie échoue.
 * A FAIRE : prendre le verrou, copier (copy_from_user), relâcher le verrou.
 * Attention : renvoyer 0 ici ferait boucler « echo » indéfiniment.
 */
static ssize_t chardev_write(struct file *f, const char __user *ubuf,
			     size_t count, loff_t *ppos)
{
	/* A FAIRE */
	return -EINVAL;
}

/*
 * Table des opérations : relie les appels système aux fonctions ci-dessus.
 * A FAIRE : remplir les champs .owner, .open, .release, .read, .write
 */
static const struct file_operations chardev_fops = {
	/* A FAIRE */
};

/*
 * Chargement : enregistrer le char device auprès du noyau.
 * A FAIRE : - appeler register_chrdev (majeur 0 = attribution dynamique)
 *           - si le résultat est négatif, le renvoyer (erreur)
 *           - sinon le garder dans major et l'afficher (pr_info), pour
 *             savoir quoi passer à mknod
 */
static int __init chardev_init(void)
{
	/* A FAIRE */
	return 0;
}

/*
 * Déchargement : libérer le numéro majeur (unregister_chrdev).
 */
static void __exit chardev_exit(void)
{
	/* A FAIRE */
}

/* A FAIRE : module_init / module_exit */

/* A FAIRE : MODULE_LICENSE, MODULE_AUTHOR, MODULE_DESCRIPTION */
