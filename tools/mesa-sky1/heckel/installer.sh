#!/bin/bash
# Installe sur une Ubuntu 26.04.1 : noyau Sky1 7.4-2, réglages 1.1.41 et Mesa corrigé.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
[ "$(id -u)" = 0 ] || { echo "À lancer avec sudo."; exit 1; }
. /etc/os-release
[ "$VERSION_ID" = 26.04 ] || { echo "Ce dossier est pour Ubuntu 26.04 ; ici : $PRETTY_NAME. Rien n'a été fait."; exit 1; }
sha256sum -c --quiet SHA256SUMS || { echo "Fichier abîmé pendant la copie. Rien n'a été fait."; exit 1; }
MESA='26.2.4-1ubuntu1~26.04.1'
apt-get update
# Seulement les paquets Mesa déjà présents ; les autres ne sont pas ajoutés.
debs=()
for f in ./*.deb; do
  p=$(dpkg-deb -f "$f" Package)
  case "$(dpkg-deb -f "$f" Version)" in
    "$MESA+sky1")
      v=$(dpkg-query -W -f='${db:Status-Abbrev}${Version}' "$p" 2>/dev/null || true)
      [[ $v == ii* ]] || continue
      v=${v#ii }
      if dpkg --compare-versions "$v" gt "$MESA+sky1"; then
        echo "Mesa déjà plus récent ici ($p $v). Rien n'a été fait."; exit 1; fi ;;
  esac
  debs+=("$f")
done
apt-get install "${debs[@]}"
echo; echo "Terminé. Redémarre, puis lance : bash $PWD/verifier.sh"
