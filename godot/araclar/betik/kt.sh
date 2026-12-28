cd /home/claude/saha/godot; pkill -f "[s]ahte_firebase"; sleep 1; (python3 araclar/sahte_firebase.py 8765 ${1:-/tmp/gt/tohum_kimlik.json} > /tmp/gt/fb.txt 2>&1 &); sleep 1
