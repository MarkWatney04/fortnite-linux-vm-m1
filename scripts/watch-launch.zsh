#!/bin/zsh
# watch-launch.zsh [MAX_MIN] — follow the launcher log in the VM during a game launch; print the interesting
# events; exit as soon as something needs a look (a prompt, a spawned/ended game, a failure) or after MAX_MIN.
B=~/VMs/fn-eac; V=$B/scripts/vssh; max=${1:-45}
show='(Launch|Compat|Eula|Proton)\.'
skip='ProcessTableRefreshed|ExternalScan|RowsServed|Settings\.App\.Loaded'
stop='Launch\.(PromptHeld|Spawned|GameSpawning|ProcessHandedOff|ChildExitedEarly|ChildReaped|SessionEnded|SpawnFailed|ElevationDeclined|ElevationHandedOff|AlreadyRunning)|Compat\.(FortniteEacWarningHeld|RuntimeInstallFailed|ProtonHashMismatch|ProtonUnpackIoFailed|LaunchRefused)|Download\.FailureShown|Eula\.(Prompt|Decision)'
zmodload zsh/datetime; n=$($V "wc -l < ~/logs/epic.log"); t0=$EPOCHSECONDS
while (( EPOCHSECONDS - t0 < max * 60 )); do
  sleep 10
  out=$($V "tail -n +$((n+1)) ~/logs/epic.log | head -n 5000; echo \"#LINES \$(wc -l < ~/logs/epic.log)\"; ps -eo comm= | grep -c '^EpicGamesLaunc'; du -sm ~/.local/share/com.epicgames.eglv2/compat 2>/dev/null | cut -f1") || { echo "$(date +%T) VM unreachable"; exit 2; }
  lines=$(print -r -- "$out" | grep -a '^#LINES' | awk '{print $2}'); [[ -n $lines ]] && n=$lines
  tail2=("${(@f)$(print -r -- "$out" | sed -n '/^#LINES/,$p' | tail -n +2)}")
  ev=$(print -r -- "$out" | grep -aE "category=$show" | grep -avE "$skip" | sed -E 's/^[0-9-]+T([0-9:.]+)Z.*category=/\1 /' | cut -c1-300)
  [[ -n $ev ]] && print -r -- "$ev"
  echo "$(date +%T) launcher=${tail2[1]} compatMB=${tail2[2]}"
  (( ${tail2[1]:-0} == 0 )) && { echo "launcher exited"; exit 3; }
  print -r -- "$ev" | grep -qE "$stop" && { echo "STOP on event"; exit 0; }
done
echo "timeout after ${max} min"; exit 4
