#!/bin/bash
timeout ${T:-60} /opt/godot/Godot_v4.6.1-stable_linux.x86_64 --headless --max-fps 60 --quit-after $1 --path /home/claude/saha/godot -- --db=http://127.0.0.1:8765 --profil=${PR:-v_azat_aslan} --menu-goster "${@:2}" 2>&1 | grep --line-buffered -v "^Godot\|^$\|at: \|resources still"
