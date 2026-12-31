# Mesa corrigé pour Sky1 (reprise de panfrost après une remise à zéro du GPU)

Copie de sauvegarde des sources ; les fichiers de travail sont dans `/usr/src/build/sky1-kernel/`.

- `sky1-panfrost-reinit.patch` : le correctif (v2), pour Mesa 26.2.4.
- `build.sh` : construit le paquet `26.2.4-1ubuntu1~26.04.1+sky1` dans un chroot 26.04.1. Il attend
  le patch dans `/usr/src/build/sky1-kernel/mesa-deb-resolute/` (chemins en dur).
- `test.sh`, `test/` : panne simulée (`faultshim.c`), programme de dessin (`glloop.c`) et essais.
- `heckel/` : installation et contrôle sur une 26.04.1 (les `.deb` ne sont pas dans le dépôt).

Un paquet par version d'Ubuntu : ne jamais mélanger celui de la 26.04.1 et celui de la 26.10.
