# ISO Ubuntu Sky1 pour Orange Pi 6 Plus : quoi de neuf

🇫🇷 Français | 🇬🇧 [English](changelog-iso.en.md)

ISO non officielles, construites à partir des ISO officielles d'Ubuntu par BOOKWORM.
Projet, documentation et sources : https://github.com/lpennisi73-tech/OPI6PLUS-UBUNTU

## Version 20261231 (recommandée)

| ISO | Ubuntu | SHA256 |
|---|---|---|
| `ubuntu-26.10-bookworm-sky1-orangepi6plus-arm64-20261231.iso` | 26.10 | `cc2861243be2119aeefc5baa6d43f26b562863b227dc3ef132426b3b39e12bdb` |
| `ubuntu-26.04.1-bookworm-sky1-orangepi6plus-arm64-20261231.iso` | 26.04.1 LTS | `7f017ff44b393ec017028356c6b66b7f2d401cbe6d7454da3c9644ae66e917d4` |

| Composant | Avant (20261112) | Maintenant |
|---|---|---|
| Noyau | Linux 7.3.1 (7.3.1-2) | **Linux 7.4** (7.4-4) |
| Réglages `bookworm-sky1-settings` | 1.1.39 | **1.1.42** |
| Mesa | celui d'Ubuntu | **26.2.4 avec correctif Sky1** |
| Firmwares vidéo `cix-vpu-firmware` | 1.0.1-3 | 1.0.1-3 |

### Corrigé
- **Compteur « Unsafe Shutdowns » du SSD** : il augmentait à chaque démarrage, car le SSD était réinitialisé sans
  être arrêté. Il est maintenant arrêté proprement (10 redémarrages de suite sans hausse).
- **Plantages du noyau** : le pilote du GPU écrivait par erreur dans la mémoire du noyau à chaque allumage du
  GPU. C'est très probablement la cause de plusieurs plantages, au démarrage ou en cours d'usage. Ce défaut
  existe dans toutes nos ISO précédentes : **mise à jour conseillée à tout le monde**.
- **Session perdue après un blocage du GPU** : quand le noyau relance le GPU, les applications pouvaient
  planter, et parfois toute la session. Avec Mesa corrigé, elles reprennent après quelques secondes d'arrêt.
- **Bureau figé** : si GNOME reste bloqué après la perte d'Xwayland, la session est fermée automatiquement au
  bout d'environ 40 secondes et l'écran de connexion revient, au lieu de devoir couper le courant.
- **Pas de son avec un écran en DisplayPort** : le son sort maintenant tout seul sur l'écran branché. Un choix
  fait dans les paramètres de GNOME reste prioritaire.

### Bon à savoir
- **Clé USB avec Ventoy : utiliser la version 1.1.17.** Sur cette carte, la 1.1.18 bloque l'installateur et la
  1.1.19 donne un écran noir.
- **Certaines cartes redémarrent toutes seules**, quel que soit le système. Le réglage `cpuidle.off=1` semble
  l'éviter ; il est en cours d'essai et n'est pas activé par défaut (voir le README).
- **Prise HDMI de la carte** : pas encore testée avec Linux 7.4. Le DisplayPort est testé.
- Les blocages du GPU sont rares mais toujours possibles. La mise en veille et le HDR restent désactivés.
- Les applications snap (Firefox par exemple) utilisent leur propre Mesa, sans le correctif.

### Testé
Installation complète et premier démarrage des deux versions sur une Orange Pi 6 Plus 16 Go : bureau, son,
vidéo, réveil de l'écran, réseau par câble et Wi-Fi (carte M.2 Intel BE200).

### Déjà installé ?
Pas besoin de réinstaller. Avec le dépôt APT BOOKWORM (voir « Rester à jour » dans le README) :

```bash
sudo apt update && sudo apt upgrade
sudo reboot
```

## Version 20261112
- Linux 7.3.1 (7.3.1-2), réglages 1.1.39.
- Son absent avec certains boîtiers de capture HDMI (Elgato 4K S) : corrigé.
- Ubuntu 26.04.1 : écran qui clignotait dans les jeux en plein écran, corrigé.

## Version 20261101
- Linux 7.3.1 (7.3.1-1), réglages 1.1.38.
