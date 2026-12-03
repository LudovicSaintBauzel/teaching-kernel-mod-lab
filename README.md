# kmod-lab — développer des modules noyau Linux sur Linux, macOS et Windows

Un seul prérequis : **Docker** (Docker Desktop sous macOS/Windows, Docker Engine sous Linux).

Le conteneur compile un petit noyau Linux, puis le démarre dans une **VM QEMU** avec tes modules.
Tu ne charges donc jamais de module dans le noyau de ta machine : un module qui plante fait seulement
redémarrer la VM, en quelques secondes.

| Hôte | Noyau de la VM | Accélération |
|---|---|---|
| Linux x86_64 | x86_64 | KVM si `/dev/kvm` existe (sinon émulation) |
| macOS Intel / Windows | x86_64 | émulation (TCG), suffisant pour des modules |
| macOS Apple Silicon | arm64 | émulation (TCG) |

## Démarrage

```bash
./kmod.sh setup          # une seule fois : image Docker + noyau (≈ 4 à 15 min)
./kmod.sh shell          # compile les modules de obj-m et ouvre un shell root dans la VM
```
Sous Windows, utilise `.\kmod.ps1` à la place de `./kmod.sh`.
Si PowerShell bloque le script : `powershell -ExecutionPolicy Bypass -File .\kmod.ps1 setup`.

## Le TP

Le sujet complet est dans **[SUJET.md](SUJET.md)**. Les fichiers de `modules/` sont des squelettes : tout ce qui est à écrire est marqué `/* A FAIRE */`.
Les programmes utilisateur en C placés dans `modules/user/` sont compilés automatiquement et copiés dans la VM.

**Étape 1 – compiler `hello`.** Dans `modules/Makefile`, remplir `obj-m := hello.o`, puis lancer `./kmod.sh shell`.
La première erreur (`missing MODULE_LICENSE()`) est normale : il faut compléter `modules/hello.c`.
Une fois le module complété, dans la VM :
```
insmod hello.ko who=ISIR
cat /proc/hello          # -> Bonjour ISIR depuis le noyau !
lsmod
rmmod hello
dmesg | tail
exit                     # ou Ctrl-A puis X
```

**Étape 2 – le char device.** Passer à `obj-m := hello.o chardev.o` (les deux modules sont alors compilés),
compléter `modules/chardev.c`, puis dans la VM :
```
insmod chardev.ko
cat /proc/devices                        # -> 254 chardev  (majeur dynamique)
mknod /dev/chardev c 254 0
echo bonjour > /dev/chardev
cat /dev/chardev                         # -> bonjour
rm /dev/chardev; rmmod chardev
```

**Corrigé** : dans `solutions/` (code + réponses dans `solutions/CORRIGE.md`). Pour le tester : `KMOD_DIR=solutions ./kmod.sh shell`
(PowerShell : `$env:KMOD_DIR="solutions"; .\kmod.ps1 shell`).
**Avant de distribuer le dossier aux étudiants : `./kmod.sh clear-all`, puis supprimer `solutions/`.**

## Commandes

| Commande | Effet |
|---|---|
| `setup` | construit l'image et compile le noyau |
| `shell [module…]` | compile les modules listés dans `obj-m`, démarre la VM et ouvre un shell root dedans (avec des noms : seulement ces `.ko` dans la VM) |
| `run [module…]` | identique à `shell` |
| `test [module…]` | compile, puis `insmod`/`rmmod` automatique de chaque module ; affiche `TEST OK` ou `TEST ÉCHOUÉ` |
| `new <nom>` | crée `modules/<nom>.c`, un module minimal ; ajouter ensuite `<nom>.o` à `obj-m` |
| `container` | shell dans le conteneur Docker (pour lancer `make` à la main, etc.) ; **pas** de `insmod` ici |
| `clean` | supprime l'image et le noyau compilé |
| `clear-all` | supprime les fichiers de compilation (`.o`, `.ko`, `.cmd`…) dans `modules/` et `solutions/` : il ne reste que les sources, prêt à zipper |

Le cycle habituel : éditer `modules/<nom>.c` avec ton éditeur sur ta machine, puis `./kmod.sh shell`.
La recompilation et le redémarrage de la VM prennent quelques secondes.

## Organisation

```
kmod.sh / kmod.ps1     lanceurs côté hôte
Dockerfile             outils : gcc, make, QEMU, busybox
scripts/               scripts exécutés dans le conteneur
  build-kernel.sh      téléchargement + config minimale + compilation du noyau
  run.sh               compilation des modules, initramfs, lancement QEMU
  init                 init de la VM (busybox)
modules/               le TP (squelettes à compléter)
  Makefile             obj-m : la liste des modules à compiler
  hello.c              premier module (paramètre + fichier /proc)
  chardev.c            char device à créer avec mknod
  user/                programmes utilisateur (compilés en statique, copiés dans la VM)
SUJET.md               le sujet du TP
solutions/             corrigé (même organisation)
```
Le noyau est stocké dans le volume Docker `kmod-lab-kernel` et non dans le dossier du projet.
C'est nettement plus rapide sous macOS et Windows.

## Personnaliser

- **Version du noyau** : `KVER` dans le `Dockerfile` (défaut 6.12.10, LTS), puis `./kmod.sh clean && ./kmod.sh setup`.
- **Options du noyau** : ajouter des `scripts/config -e OPTION` dans `scripts/build-kernel.sh`
  (par ex. `-e KASAN` pour détecter les accès mémoire invalides, `-e PROVE_LOCKING` pour les verrous).
  Après modification : `./kmod.sh container`, puis `rm /kernel/linux/.config && bash scripts/build-kernel.sh`.
- **Un module en plusieurs fichiers** : voir le commentaire dans `modules/Makefile`.

## Bon à savoir

- Le noyau de la VM est configuré avec `oops=panic` : au premier oops, la trace s'affiche (avec le nom
  des fonctions) puis la VM s'arrête. Pour laisser la VM tourner après un oops, retirer `oops=panic` dans `scripts/run.sh`.
- Sous Windows, garde des fins de ligne LF pour les scripts ; le `.gitattributes` fourni s'en charge.
- Sous Linux, les fichiers générés sont rendus à ton utilisateur (le conteneur tourne en root).
