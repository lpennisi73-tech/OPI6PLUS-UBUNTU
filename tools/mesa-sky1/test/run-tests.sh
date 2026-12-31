#!/bin/bash
# Simulation de la perte du groupe GPU, Mesa d'Ubuntu contre Mesa corrigé.
# Tous les cas en parallèle, ~20 s. Le GPU n'est jamais bloqué.
cd "$(dirname "$0")" || exit 1
W=$(mktemp -d); T0=$(date '+%F %T'); ulimit -c 0
P=/usr/src/build/sky1-kernel/mesa-test/run-patched.sh
one(){ # nom mode panne durée départ enveloppe
  FS_MODE=$2 FS_SECS=$3 FS_AT=$5 timeout 40 $6 env LD_PRELOAD=$PWD/faultshim.so ./glloop $4 >$W/$1 2>&1; echo "code=$?" >>$W/$1; }
timeout 40 env ./glloop 5 >$W/0-temoin-ubuntu 2>&1 & timeout 40 $P ./glloop 5 >$W/0-temoin-corrige 2>&1 &
for m in create heap submit; do
  one 1-ubuntu-$m $m 2 6 100 env & one 2-corrige-$m $m 2 6 100 $P &
done
# panne plus longue que les nouvelles tentatives, départs différents (lot en cours différent)
for a in 100 101 102 103; do one 3-corrige-long-$a create 8 12 $a $P & done
wait
for f in $W/*; do printf '%-24s %s %s | sh=%s\n' "$(basename $f)" "$(grep -o 'code=.*' $f)" "$(grep '^images' $f || echo 'PLANTAGE (pas de fin)')" "$(grep -c 'dropping batch' $f)"; done
echo "fautes GPU du noyau : $(journalctl -k --since "$T0" --no-pager | grep -cE 'CS_FAULT: pid|CS_FATAL|timedout')"
rm -rf "$W"
