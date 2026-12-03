<!--
This document is available under the Creative Commons Attribution-ShareAlike
License; additional terms may apply. See
  * http://creativecommons.org/licenses/by-sa/3.0/
  * http://creativecommons.org/licenses/by-sa/3.0/legalcode

Copyright 2017-2026 Ludovic Saint-Bauzel <saintbauzel@isir.upmc.fr>
-->

# TP — Modules dans le noyau Linux

Ce TP porte sur l'écriture et la manipulation de modules du noyau : d'abord un module simple
(`hello`), puis un pilote de périphérique caractère (`chardev`).

Tout se passe dans **kmod-lab** : vos modules sont compilés dans un conteneur Docker, puis chargés
dans une **machine virtuelle** (QEMU) qui a son propre noyau. Vous ne touchez jamais au noyau de votre
machine. Si un module plante, seule la VM s'arrête, et on la relance en quelques secondes.

---

## 0. Prise en main de kmod-lab

### Installation (une seule fois)

Prérequis : Docker (Docker Desktop sous macOS et Windows). Dans le dossier `kmod-lab` :

```bash
./kmod.sh setup          # construit l'image et compile le noyau de la VM (5 à 15 min)
```

Sous Windows, remplacez `./kmod.sh` par `.\kmod.ps1` partout dans ce sujet.

### Les fichiers sur lesquels vous travaillez

```
modules/
  Makefile           la variable obj-m : la liste des modules à compiler
  hello.c            partie 1
  chardev.c          partie 2
  user/              programmes « utilisateur » en C (partie 2)
    test_chardev.c
```

Tout ce qui est à écrire est marqué `/* A FAIRE */` dans les fichiers.

### Le cycle de travail

1. Modifier les fichiers de `modules/` avec votre éditeur habituel, sur votre machine.
2. Lancer :
   ```bash
   ./kmod.sh shell
   ```
   Cette commande compile les modules listés dans `obj-m`, compile les programmes de `modules/user/`,
   démarre la VM et vous donne un shell **root** dans le dossier `/modules`, qui contient vos `.ko`
   et vos programmes.
3. Tester dans la VM (`insmod`, `lsmod`, `rmmod`, `dmesg`, `mknod`…).
4. Quitter la VM avec `exit` (ou `Ctrl-A` puis `X`), puis revenir à l'étape 1.

La VM démarre en mémoire : **tout ce que vous y créez disparaît en la quittant** (fichiers dans `/dev`,
modules chargés…). C'est voulu : chaque essai repart d'un système propre.

Si votre module provoque une erreur grave (un *oops*), la VM affiche la trace (avec les noms des
fonctions) puis s'arrête. Lisez la trace : la première ligne indique la fonction fautive.

### Documentation

- Les fonctions du noyau : <https://elixir.bootlin.com/linux/v6.12.10/source> (moteur de recherche
  sur les sources du noyau utilisé dans la VM).
- Les appels système (`open`, `read`, `ioctl`…) : `man 2 open` sur votre machine, ou
  <https://man7.org/linux/man-pages/>.
- Dans chaque question, la ligne **Outils** liste les commandes et fonctions à regarder.

---

## 1. Un premier module : `hello`

### Question 1 — Compiler et charger

Ouvrez `modules/Makefile`. La variable `obj-m` liste les modules à compiler : pour un fichier `toto.c`,
on écrit `toto.o` et le noyau produit `toto.ko`.

1. Écrivez `obj-m := hello.o`, puis lancez `./kmod.sh shell`.
2. La compilation échoue avec `missing MODULE_LICENSE()`. Recherchez à quoi sert cette macro et
   pourquoi le noyau l'exige.
3. Dans `hello.c`, ajoutez la licence (`"GPL"`), puis indiquez au noyau les fonctions à appeler au
   chargement et au déchargement. Laissez pour l'instant ces fonctions vides.
4. Relancez `./kmod.sh shell`. Dans la VM, chargez le module, vérifiez qu'il est présent, puis
   déchargez-le. Que dit `dmesg | tail` ?

**Outils :** `insmod`, `rmmod`, `lsmod`, `dmesg`, `MODULE_LICENSE`, `module_init`, `module_exit`

### Question 2 — « Hello World! »

Modifiez le code pour afficher `Hello World!` dans le journal du noyau au chargement du module, et un
autre message au déchargement. Vérifiez avec `dmesg`.

Pourquoi le message apparaît-il aussi directement dans la console de la VM ?
(indice : niveau de priorité du message, et option `loglevel` du noyau)

**Outils :** `printk`, `pr_info`, `dmesg`

### Question 3 — Méta-informations

Un module peut décrire son auteur, sa licence ou son rôle : ce sont des **méta-informations**.
On les déclare avec des macros qui n'ont **pas besoin d'être dans une fonction**. Le programme
`modinfo` les affiche.

Ajoutez l'auteur et une description à votre module, puis dans la VM :

```
modinfo hello.ko
```

**Outils :** `modinfo`, `MODULE_AUTHOR`, `MODULE_DESCRIPTION`, `MODULE_LICENSE`

### Question 4 — Paramètres de chargement

Un module peut recevoir des paramètres au moment de son chargement.

1. Déclarez une chaîne `who` (valeur par défaut `"monde"`) réglable au chargement, et affichez
   `Bonjour <who>` au chargement :
   ```
   insmod hello.ko who=ISIR
   ```
2. Ajoutez un paramètre entier `static int parm` et affichez sa valeur dans le même message.
3. Regardez `modinfo hello.ko` : qu'est-ce qui a changé ?
4. Avec le module chargé, regardez le contenu de `/sys/module/hello/parameters/`. À quoi correspond
   le troisième argument de `module_param` ?

**Outils :** `module_param`, `MODULE_PARM_DESC`

### Question 5 — Un fichier dans `/proc`

Le module doit maintenant créer un fichier `/proc/hello` qui affiche `Bonjour <who> depuis le noyau !`
quand on le lit :

```
insmod hello.ko who=ISIR
cat /proc/hello
```

1. Complétez `hello_show`, puis créez l'entrée au chargement et supprimez-la au déchargement.
2. Que se passe-t-il si vous oubliez de supprimer l'entrée, puis déchargez le module et relisez
   `/proc/hello` ? (vous pouvez essayer : seule la VM est touchée)

**Outils :** `proc_create_single`, `seq_printf`, `remove_proc_entry`

---

## 2. Un périphérique caractère : `chardev`

Un *char device* est un pilote que l'on utilise à travers un fichier spécial (dans `/dev`), avec les
appels système habituels : `open`, `read`, `write`, `close`, `ioctl`. Le noyau retrouve le bon pilote
grâce à deux numéros : le **majeur** (quel pilote) et le **mineur** (quel périphérique pour ce pilote).

### Question 6 — Enregistrer le pilote

1. Dans `modules/Makefile`, passez à `obj-m := hello.o chardev.o` : les deux modules sont alors
   compilés.
2. Dans `chardev.c`, complétez `chardev_init` et `chardev_exit` pour enregistrer et libérer le
   pilote. Ajoutez `module_init`, `module_exit` et la licence.
3. Chargez le module. Retrouvez son numéro de majeur dans `/proc/devices`. Quelle ligne du code
   choisit ce numéro ? Que signifie le `0` passé en premier argument ?
4. Regardez `/dev` : un fichier `chardev` est-il apparu ? Pourquoi ?
5. Créez vous-même le fichier spécial, puis observez-le :
   ```
   mknod /dev/chardev c <majeur> 0
   ls -l /dev/chardev
   ```
   Que signifient le `c` en début de ligne et les deux nombres affichés à la place de la taille ?

**Outils :** `register_chrdev`, `unregister_chrdev`, `/proc/devices`, `mknod`, `ls -l`

### Question 7 — Les opérations sur le fichier

1. Remplissez la structure `chardev_fops` (`.owner`, `.open`, `.release`, `.read`, `.write`).
2. Rendez le pilote bavard : chaque fonction (`chardev_open`, `chardev_release`, `chardev_read`,
   `chardev_write`) doit afficher un message. Dans `open`, affichez aussi le numéro de mineur.
3. Testez, puis observez les messages dans la console :
   ```
   cat /dev/chardev
   echo bonjour > /dev/chardev
   ```
   Dans quel ordre les fonctions sont-elles appelées ? Que répond `echo`, et pourquoi ?

Dans la VM vous êtes root, donc les droits du fichier ne vous bloquent pas. Sur une vraie machine,
un utilisateur normal ne pourrait pas forcément ouvrir le fichier. On peut fixer les droits à la
création avec `mknod -m 666 /dev/chardev c <majeur> 0` : comparez le résultat de `ls -l`.

**Outils :** `struct file_operations`, `pr_info`, `iminor`

### Question 8 — `ioctl` depuis un programme utilisateur

`ioctl` permet d'envoyer au pilote des commandes qui ne sont ni des lectures ni des écritures.

1. Créez un fichier `modules/chardev.h`, partagé par le pilote et les programmes utilisateur, qui
   définit un numéro de commande avec la macro `_IO` (par exemple `_IO('k', 1)`).
2. Dans le pilote, ajoutez une fonction `chardev_ioctl` (champ `.unlocked_ioctl` de
   `chardev_fops`) qui affiche un message quand elle reçoit cette commande, et renvoie `-ENOTTY`
   pour une commande inconnue.
3. Complétez `modules/user/test_chardev.c` : ouvrir `/dev/chardev`, appeler `ioctl` avec votre
   commande, fermer.

Chaque fichier `.c` du dossier `modules/user/` est compilé automatiquement par `./kmod.sh shell`
(avec `-I modules/`, donc `#include "chardev.h"` fonctionne) et se retrouve dans `/modules` :

```
./test_chardev
```

Le message de `ioctl` doit apparaître dans le journal du noyau.

**Outils :** `open(2)`, `ioctl(2)`, `_IO`, `unlocked_ioctl`

### Question 9 — `write` puis `read`

Dans `test_chardev.c`, écrivez `hello world!` dans le fichier, puis relisez-le et affichez le
résultat. Que renvoient `write` et `read` avec les fonctions actuelles du pilote ? Expliquez.

**Outils :** `read(2)`, `write(2)`

### Question 10 — Mémoriser les données

À l'aide du tampon `buf` du pilote, faites en sorte que le pilote retienne les données reçues par
`write`, et que `read` renvoie ce qui a été écrit :

```
echo bonjour > /dev/chardev
cat /dev/chardev            # -> bonjour
./test_chardev              # -> lu : hello world!
```

1. Pourquoi ne peut-on pas utiliser `memcpy` ou lire directement le pointeur `ubuf` ?
2. À quoi sert `*ppos` dans `read` ? Que se passe-t-il pour `cat` si `read` ne renvoie jamais 0 ?
3. Pourquoi protéger `buf` par un verrou ?

**Outils :** `copy_from_user`, `copy_to_user`, `simple_read_from_buffer`, `mutex_lock`

### Question 11 — Lecture bloquante

La lecture doit maintenant **bloquer** tant que le tampon est vide, et se débloquer dès qu'un
`write` apporte des données.

1. Écrivez deux programmes dans `modules/user/` : `lecteur.c`, qui lit et affiche, et `ecrivain.c`,
   qui écrit un message.
2. Ajoutez au pilote une file d'attente : `read` s'endort tant qu'il n'y a pas de données, et `write`
   réveille les lecteurs. Après une lecture, le tampon est vidé.
3. Testez dans la VM :
   ```
   ./lecteur &        # reste bloqué
   ./ecrivain         # le lecteur se réveille et affiche le message
   ```
4. Que doit renvoyer `read` si le lecteur est interrompu par `Ctrl-C` pendant son attente ?

**Outils :** `DECLARE_WAIT_QUEUE_HEAD`, `wait_event_interruptible`, `wake_up_interruptible`

### Question 12 — Tampon dynamique

Remplacez le tableau statique `buf` par un tampon alloué dynamiquement, dont la taille est un
paramètre du module (`insmod chardev.ko buf_size=1024`). N'oubliez pas de traiter l'échec de
l'allocation et de libérer la mémoire.

**Outils :** `kmalloc`, `kfree`, `GFP_KERNEL`, `module_param`

### Question 13 — Plusieurs mineurs

Le mineur permet à un même pilote de gérer plusieurs périphériques. Faites en sorte que le pilote
gère **deux** mineurs (0 et 1), chacun avec son propre tampon :

```
mknod /dev/chardev0 c <majeur> 0
mknod /dev/chardev1 c <majeur> 1
echo un   > /dev/chardev0
echo deux > /dev/chardev1
cat /dev/chardev0 /dev/chardev1
```

Le pilote doit vérifier le mineur à l'ouverture et refuser les autres (essayez avec un mineur 2).

**Outils :** `iminor`, `MINOR`, `file_inode`, `file->private_data`

---

## Pour aller plus loin

- **Faire apparaître `/dev/chardev` tout seul.** Avec `class_create` et `device_create`, le noyau
  crée lui-même le fichier dans `/dev` (et une entrée dans `/sys/class/`) : plus besoin de `mknod`.
- **L'interface moderne.** `register_chrdev` réserve d'un coup 256 mineurs. Réécrivez
  l'enregistrement avec `alloc_chrdev_region`, `cdev_init` et `cdev_add`.

---

## Annexe — Aide-mémoire

| Sur votre machine | Effet |
|---|---|
| `./kmod.sh shell` | compile (`obj-m` + `modules/user/`) et ouvre un shell dans la VM |
| `./kmod.sh shell hello` | idem, mais seul `hello.ko` est copié dans la VM |
| `./kmod.sh test` | charge puis décharge chaque module automatiquement |
| `./kmod.sh clear-all` | supprime les fichiers de compilation |

| Dans la VM | Effet |
|---|---|
| `insmod hello.ko who=ISIR` | charge un module (avec un paramètre) |
| `lsmod` | liste les modules chargés |
| `rmmod hello` | décharge un module |
| `modinfo hello.ko` | affiche les méta-informations |
| `dmesg \| tail` | dernières lignes du journal du noyau |
| `cat /proc/devices` | numéros majeurs des pilotes enregistrés |
| `mknod /dev/nom c <majeur> <mineur>` | crée un fichier spécial de type caractère |
| `exit` ou `Ctrl-A` puis `X` | quitter la VM |
