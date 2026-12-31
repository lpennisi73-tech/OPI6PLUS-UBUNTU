#!/bin/bash
[ "${1:-}" = interne ] || exec unshare -m --propagation private "$0" interne
set -eu
W=/usr/src/build/sky1-kernel/mesa-deb-resolute; C=$W/chroot; H=/usr/src/build/sky1-kernel/heckel-26.04.1
mount -t proc proc $C/proc; mount -t sysfs -o ro sys $C/sys; mount --bind /dev $C/dev; mount -t tmpfs t $C/dev/shm
mkdir -p $C/t $C/h; mount -t tmpfs t $C/t; mount -t tmpfs t $C/h
cp /usr/src/build/sky1-kernel/mesa-panfrost-reinit/tools/*.c $C/t/
cp $W/out/*.deb $H/installer.sh $C/h/; (cd $C/h; sha256sum *.deb installer.sh > SHA256SUMS)
cat > $C/t/in.sh <<'EOF'
set -e
export LC_ALL=C.UTF-8 HOME=/root; cd /t; ulimit -c 0
gcc -O1 -o glloop glloop.c -lEGL -lGLESv2 -lm
gcc -shared -fPIC -I/build/mesa-26.2.4/include -o faultshim.so faultshim.c -ldl
mkdir u; for p in libegl-mesa0 libgbm1 libgl1-mesa-dri mesa-libgallium; do
  dpkg-deb -x "$(ls /var/cache/apt/archives/${p}_26.2.4-1ubuntu1~26.04.1_arm64.deb)" u; done
cat > ubuntu.sh <<'X'
#!/bin/sh
export __EGL_VENDOR_LIBRARY_FILENAMES=/t/u/usr/share/glvnd/egl_vendor.d/50_mesa.json LD_LIBRARY_PATH=/t/u/usr/lib/aarch64-linux-gnu LIBGL_DRIVERS_PATH=/t/u/usr/lib/aarch64-linux-gnu/dri
exec "$@"
X
chmod +x ubuntu.sh; set +e
one(){ FS_MODE=$2 FS_SECS=$3 FS_AT=$5 timeout 40 $6 env LD_PRELOAD=/t/faultshim.so ./glloop $4 >r-$1 2>&1; echo "code=$?" >>r-$1; }
for m in create heap submit; do one ubuntu-$m $m 2 6 100 ./ubuntu.sh & one corrige-$m $m 2 6 100 env & done
for a in 100 101 102; do one corrige-long-$a create 8 12 $a env & done; wait
for f in r-*; do printf '%-20s %s %s | reprises=%s abandonnés=%s | %s\n' $f "$(grep -ao 'code=.*' $f)" "$(grep -a '^images' $f || echo PLANTAGE)" "$(grep -ac 're-initialization failed' $f)" "$(grep -ac 'dropping batch' $f)" "$(grep -aom1 'Mesa 26.*' $f)"; done
EOF
chroot $C bash /t/in.sh
