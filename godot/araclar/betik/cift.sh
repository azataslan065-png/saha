#!/bin/bash
# cift.sh "<host ek>" "<konuk ek>"  (konuk ekranlı)
pkill -f sahte_firebase; cd /home/claude/saha/godot; (python3 araclar/sahte_firebase.py 8765 ${TOHUM:-/tmp/gt/tohum_h.json} > /tmp/gt/fb.txt 2>&1 &); sleep 1
(XDG_DATA_HOME=/tmp/xh T=${S:-70} /tmp/gt/net.sh 90000 --oda-kur=Saha-1234 $1 > /tmp/gt/h.txt &)
XDG_DATA_HOME=/tmp/xk PR=v_test T=${S:-70} /tmp/gt/netx.sh --oda-gir=Saha-1234 $2 > /tmp/gt/k.txt
