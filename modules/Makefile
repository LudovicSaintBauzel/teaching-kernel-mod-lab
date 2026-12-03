# Makefile des modules du TP (compilation « hors arbre » du noyau)
#
# obj-m liste les modules à construire : pour chaque fichier toto.c,
# on ajoute toto.o, et le noyau produira toto.ko.
#
#   Étape 1 : compiler seulement hello
#   Étape 2 : compiler hello ET chardev
#
# (Un module en plusieurs fichiers : obj-m := toto.o  puis  toto-y := a.o b.o)

obj-m :=    # A FAIRE

KDIR ?= /kernel/linux

all:
	$(MAKE) -C $(KDIR) M=$(CURDIR) modules

clean:
	$(MAKE) -C $(KDIR) M=$(CURDIR) clean
