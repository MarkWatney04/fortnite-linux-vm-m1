# runs inside the VM (bash -s); prints key=value lines for the dashboard
echo "up=1"
if pgrep -x dnf5 >/dev/null; then   # heavy probes only while dnf runs (rpm -qa costs ~1 s CPU)
  echo "dnf=1"; echo "dnfcache=$(sudo -n du -sm /var/cache/libdnf5 2>/dev/null | cut -f1)"; echo "rpms=$(rpm -qa 2>/dev/null | wc -l)"
else echo "dnf=0"; fi
echo "rootused=$(df -BM --output=used / | tail -1 | tr -d ' M')"
echo "load=$(cut -d' ' -f1 /proc/loadavg)"
f=$HOME/logs/partb1.log
if [ -f "$f" ]; then
  echo "pb1phase=$(grep -aE '^== ' "$f" | tail -1 | sed 's/^== //')"
  echo "pb1ninja=$(tail -c 6000 "$f" | tr '\r' '\n' | grep -aoE '^\[[0-9]+/[0-9]+\]' | tail -1 | tr -d '[]')"
  echo "pb1total=$(grep -aoE 'Total size of inbound packages is [0-9.]+ [KMG]iB' "$f" | tail -1 | awk '{print $(NF-1), $NF}')"
  echo "pb1exit=$(grep -aoE '^EXIT=[0-9]+' "$f" | tail -1 | cut -d= -f2)"
  echo "pb1err=$(grep -a -m1 -E '(^|: )error:|CMake Error|FAILED:' "$f" | cut -c1-110)"
fi
# Fortnite / Proton download probes (launcher installs to ~/Games, Proton to eglv2/compat)
[ -d "$HOME/Games" ] && echo "fnmb=$(du -sm "$HOME/Games" 2>/dev/null | cut -f1)"
[ -d "$HOME/.local/share/com.epicgames.eglv2/compat" ] && echo "protonmb=$(du -sm "$HOME/.local/share/com.epicgames.eglv2/compat" 2>/dev/null | cut -f1)"
L=$HOME/logs/epic.log
if [ -f "$L" ]; then
  echo "dlcat=$(grep -aoE 'category=(Download|Install|Compat)\.[A-Za-z.]+' "$L" | tail -1 | cut -d= -f2)"
  echo "dltotal=$(grep -aoE '(total_?[Dd]ownload_?[Bb]ytes|download_size|total_bytes)[=:]"?[0-9]+' "$L" | tail -1 | grep -oE '[0-9]+$')"
fi
