#!/bin/bash
# Compare le Mesa d'Ubuntu à la version sur laquelle notre correctif panfrost est construit,
# et affiche une notification quand le paquet « +sky1 » est à refaire. Ne modifie rien.
# Code de sortie : 0 = à jour, 1 = paquet à refaire, 2 = contrôle impossible.
# À changer après chaque nouveau paquet :
declare -A NOTRE=(
  [stonking]='26.2.4-1ubuntu1+sky1'
  [resolute]='26.2.4-1ubuntu1~26.04.1+sky1'
)
MIROIR=${MIROIR:-http://ports.ubuntu.com/ubuntu-ports}
ETAT=0; MSG=""
for d in stonking resolute; do
  for poche in "" -security -updates -proposed; do
    p=$(curl -sfm 60 --retry 2 "$MIROIR/dists/$d$poche/main/binary-arm64/Packages.xz" | xz -dc 2>/dev/null; exit "${PIPESTATUS[0]}") ||
      { echo "$d$poche : lecture impossible"; [ $ETAT = 1 ] || ETAT=2; continue; }
    v=$(awk '/^Package: /{p=$2} /^Version: /&&p=="mesa-libgallium"{print $2;exit}' <<<"$p")
    [ -n "$v" ] || { echo "$d$poche : pas de Mesa"; continue; }
    if dpkg --compare-versions "$v" gt "${NOTRE[$d]}"; then
      echo "$d$poche : $v  -> PLUS RÉCENT que ${NOTRE[$d]}"
      MSG+="$d$poche : $v"$'\n'; ETAT=1
    else echo "$d$poche : $v (rien à faire)"; fi
  done
done
if [ $ETAT = 1 ]; then
  notify-send -u critical -a "Surveillance Mesa" "Nouveau Mesa Ubuntu : correctif Sky1 à refaire" "${MSG}(-proposed = pas encore publié pour tous)"
elif [ $ETAT = 2 ]; then
  notify-send -a "Surveillance Mesa" "Contrôle de Mesa impossible" "Serveur Ubuntu injoignable ou incomplet, nouvel essai demain."
fi
exit $ETAT
