/*
 * Programme utilisateur pour tester le driver chardev.
 * Tout fichier .c du dossier user/ est compilé automatiquement par ./kmod.sh shell
 * et se retrouve dans /modules de la VM :   ./test_chardev
 */
#include <stdio.h>
#include <string.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/ioctl.h>

/* A FAIRE (question ioctl) : inclure l'en-tête partagé avec le driver */

int main(int argc, char *argv[])
{
	const char *path = argc > 1 ? argv[1] : "/dev/chardev";

	/* A FAIRE : ouvrir path (open), vérifier l'erreur (perror) */

	/* A FAIRE : appeler ioctl avec votre commande */

	/* A FAIRE : écrire "hello world!" (write), puis relire (read) et afficher */

	/* A FAIRE : fermer (close) */
	printf("test_chardev : %s\n", path);
	return 0;
}
