#!/bin/bash
# guest-epic-restart.sh — runs INSIDE the VM: (re)start the Epic Games Launcher in gamer's X session
for p in $(ps -eo pid=,comm= | awk '$2 ~ /^EpicGamesLaunc/ {print $1}'); do kill "$p"; done
for i in $(seq 1 30); do ps -eo comm= | grep -q '^EpicGamesLaunc' || break; sleep 0.5; done
export DISPLAY=:0 XAUTHORITY=/run/lightdm/gamer/xauthority DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus \
       XDG_RUNTIME_DIR=/run/user/1000 XDG_CURRENT_DESKTOP=XFCE PROTON_LOG=1 PROTON_LOG_DIR=$HOME/logs
[ -s ~/logs/epic.log ] && mv ~/logs/epic.log ~/logs/epic-$(date +%H%M%S).log
cd ~ && setsid -f nohup ~/apps/epic/AppRun > ~/logs/epic.log 2>&1 < /dev/null
for i in $(seq 1 90); do grep -aq "Startup.Completed" ~/logs/epic.log 2>/dev/null && break; sleep 1; done
sleep 3; echo "launcher up after ${i}s"
