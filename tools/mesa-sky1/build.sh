#!/bin/bash
# Paquet Mesa corrigé (reprise panfrost) pour Ubuntu 26.04.1, dans un chroot resolute isolé.
# Relancer dans un espace de montage privé : aucun montage ne reste sur le système.
[ "${1:-}" = interne ] || exec unshare -m --propagation private "$0" interne
set -euo pipefail
W=/usr/src/build/sky1-kernel/mesa-deb-resolute; C=$W/chroot
BASE='26.2.4-1ubuntu1~26.04.1'
if [ ! -e $W/.chroot-ok ]; then
  [ ! -e $C ] || { echo "chroot incomplet : le supprimer d'abord"; exit 1; }
  { for s in resolute resolute-updates resolute-security; do
      echo "deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://ports.ubuntu.com/ubuntu-ports $s main universe"
      echo "deb-src [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://ports.ubuntu.com/ubuntu-ports $s main universe"
    done; } | mmdebstrap --mode=root --variant=buildd --architectures=arm64 resolute $C -
  touch $W/.chroot-ok
fi
mount -t proc proc $C/proc; mount -t sysfs -o ro sys $C/sys
mount --bind /dev $C/dev; mount -t devpts -o newinstance,ptmxmode=0666 devpts $C/dev/pts
mount -t tmpfs tmpfs $C/dev/shm
cp -L /etc/resolv.conf $C/etc/resolv.conf
printf '#!/bin/sh\nexit 101\n' > $C/usr/sbin/policy-rc.d; chmod 755 $C/usr/sbin/policy-rc.d
mkdir -p $C/build; cp $W/sky1-panfrost-reinit.patch $C/build/
cat > $C/build/in.sh <<EOF
#!/bin/bash
set -euo pipefail
export HOME=/root LC_ALL=C.UTF-8 DEBIAN_FRONTEND=noninteractive
cd /build; apt-get update
apt-get build-dep -y mesa=$BASE
[ -d mesa-26.2.4 ] && rm -rf mesa-26.2.4
apt-get source mesa=$BASE
cd mesa-26.2.4
cp ../sky1-panfrost-reinit.patch debian/patches/; echo sky1-panfrost-reinit.patch >> debian/patches/series
patch -p1 --dry-run --fuzz=0 < ../sky1-panfrost-reinit.patch
patch -p1 --fuzz=0 < ../sky1-panfrost-reinit.patch
{ echo "mesa ($BASE+sky1) resolute; urgency=medium"; echo
  echo "  * panfrost: reprise du contexte après une remise à zéro du GPU (Sky1)."; echo
  echo " -- kennytech73 <contact@bookworm-mon0.org>  \$(date -R)"; echo; cat debian/changelog; } > /build/cl
cp /build/cl debian/changelog
mkdir -p .pc; ls -A .pc
DEB_BUILD_OPTIONS=parallel=6 dpkg-buildpackage -b -uc -us -nc 2>&1 || exit 1
EOF
sed -i 's/ -nc 2>&1 || exit 1/ 2>\&1/' $C/build/in.sh
chroot $C bash /build/in.sh
cp $C/build/*.deb $C/build/*.ddeb $C/build/*.buildinfo $C/build/*.changes $W/out/
echo "TERMINE"; ls -la $W/out
