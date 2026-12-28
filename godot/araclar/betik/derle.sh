#!/bin/bash
# derle.sh <script> : ayrıştırma hatasını ve satırı gösterir
cd /home/claude/saha/godot
cat > /tmp/gt/c.gd <<EOF
extends SceneTree
func _init():
	var sc = load("res://$1")
	print("TAMAM" if sc != null and sc.can_instantiate() else "HATA")
	quit()
EOF
timeout 120 /opt/godot/Godot_v4.6.1-stable_linux.x86_64 --headless --path . -s /tmp/gt/c.gd > /tmp/gt/c.txt 2>&1
grep -m1 -E "TAMAM|Parse Error" /tmp/gt/c.txt
L=$(grep -o "$(basename $1):[0-9]*" /tmp/gt/c.txt | head -1 | cut -d: -f2)
[ -n "$L" ] && echo "satır $L:" && sed -n "${L}p" $1
