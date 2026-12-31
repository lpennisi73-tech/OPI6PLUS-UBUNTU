#!/bin/bash
# Contrôle après redémarrage (sans sudo, dans la session GNOME).
ok(){ if [ "$2" = "$3" ]; then echo "OK     $1 : $2"; else echo "ERREUR $1 : « $2 » au lieu de « $3 »"; fi; }
v(){ dpkg-query -W -f='${Version}' "$1" 2>/dev/null; }
ok "noyau" "$(uname -r)" 7.4.0-sky1-custom
ok "paquet noyau" "$(v linux-image-7.4.0-sky1-custom)" 7.4-2
ok "réglages" "$(v bookworm-sky1-settings)" 1.1.41
ok "Mesa" "$(v mesa-libgallium)" '26.2.4-1ubuntu1~26.04.1+sky1'
p=$(pgrep -u "$(id -u)" -x gnome-shell | head -1)
ok "Mesa du bureau" "$(grep -o 'libgallium-.*\.so' "/proc/$p/maps" 2>/dev/null | sort -u)" 'libgallium-26.2.4-1ubuntu1~26.04.1+sky1.so'
ok "surveillance du bureau" "$(systemctl --user is-active bookworm-sky1-shell-watchdog)" active
ok "GPU, fréquence mini" "$(cat /sys/class/devfreq/15000000.gpu/min_freq)" 350000000
n=0; for h in /sys/class/hwmon/hwmon*; do [ "$(cat "$h/name")" = scmi_sensors ] && n=$(ls "$h"/temp*_input | wc -l); done
ok "températures" "$n" 20
ok "unités en échec" "$(systemctl --failed --no-legend | wc -l)" 0
