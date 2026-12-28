# tv.sh <proje> <çıktı> <sahneler>
rm -rf /tmp/xs3; mkdir -p /tmp/xs3 "$2"; cp -r "/tmp/xisl/godot" /tmp/xs3/; D="/tmp/xs3/godot/app_userdata/SAHA Godot Deneme"; find "$D" -maxdepth 1 -type f -delete
cp -r /tmp/xs/godot/app_userdata/SAHA*/vulkan "$D/" 2>/dev/null
cd $1; XDG_DATA_HOME=/tmp/xs3 timeout ${ZS:-200} xvfb-run -a -s "-screen 0 1280x600x24" /opt/godot/Godot_v4.6.1-stable_linux.x86_64 --audio-driver Dummy --path . --rendering-method mobile --fixed-fps 15 -- --db=http://127.0.0.1:8765 --kimlik=http://127.0.0.1:8765/kimlik --profil=v_azat_aslan --menu-goster --giris-atla --ayar=kalite=dusuk --sahne=$3 --sahne-cikti=$2 > /tmp/sl.txt 2>&1
grep -E "^SAHNE|SCRIPT ERROR|at: .*gd" /tmp/sl.txt | cut -c1-260
