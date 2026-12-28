cd /home/claude/saha/godot; for f in main.gd scripts/duran_test.gd; do r=$(/tmp/gt/derle.sh $f 2>&1 | head -4); [ "$r" = TAMAM ] || { echo "$r"; exit 1; }; done
python3 /tmp/gt/tohum_uret.py; bash /tmp/gt/kt.sh /tmp/gt/tohum_calis.json; rm -rf /tmp/xd
XDG_DATA_HOME=/tmp/xd timeout ${ZS:-580} /opt/godot/Godot_v4.6.1-stable_linux.x86_64 --headless --fixed-fps 60 --path . -- --db=http://127.0.0.1:8765 --kimlik=http://127.0.0.1:8765/kimlik --menu-goster --duran-test 2>&1 | grep -E "^DURAN|^DENET|SCRIPT ERROR|at: .*gd" | grep -v "gol t=" | awk '!g[$0]++' | cut -c1-700 | head -50
