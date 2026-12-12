# dash-render.zsh — one frame of the dashboard; sourced by dashboard.zsh every 2 s (edit freely, applies live)
B=$HOME/VMs/fn-eac; S=$B/status
G=$'\e[32m'; Y=$'\e[33m'; R=$'\e[31m'; D=$'\e[90m'; C=$'\e[36m'; W=$'\e[1m'; N=$'\e[0m'

rep() { local s="" i; for ((i=0; i<$2; i++)); do s+=$1; done; print -rn -- "$s"; }
mkbar() { local p=$1 w=${2:-30} f; (( p > 100 )) && p=100; (( p < 0 )) && p=0; f=$(( p * w / 100 )); print -rn -- "$(rep █ $f)$D$(rep ░ $((w - f)))$N"; }

# ---- gather: Mac + VM
mac_free=$(df -k / | awk 'NR==2{printf "%d", $4/1048576}')
typeset -A M; M=()
if pgrep -qf 'qemu-system-aarch64 -name fn-eac'; then
  vm_state="${G}работает${N}"
  while IFS='=' read -r key val; do [[ -n $key ]] && M[$key]=$val; done < <(
    ssh -q -i $B/ssh/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=$B/ssh/known_hosts \
      -o BatchMode=yes -o ConnectTimeout=2 -p 2222 gamer@127.0.0.1 'bash -s' < $B/scripts/vm-metrics.sh 2>/dev/null)
  [[ ${M[up]} == 1 ]] && vm_state+=" ${D}(SSH ок, нагрузка ${M[load]}, занято $(( ${M[rootused]:-0} / 1024 )) ГБ)${N}" \
                      || vm_state+=" ${Y}(SSH пока не отвечает)${N}"
else
  vm_state="${D}выключена${N}"
fi

# ---- live details for running steps
live_pct=""; live_txt=""
step_live() {
  live_pct=""; live_txt=""
  case $1 in
    desktop)
      if [[ ${M[dnf]} == 1 ]]; then live_txt="скачано ${M[dnfcache]:-?} МБ пакетов · в системе ${M[rpms]:-?} пакетов"
      else live_txt="dnf закончил, ${M[rpms]:-?} пакетов"; fi ;;
    fex)
      if [[ -n ${M[pb1err]} ]]; then live_txt="${R}${M[pb1err]}${N}"
      elif [[ ${M[pb1ninja]} == */* ]]; then
        local a=${M[pb1ninja]%/*} b=${M[pb1ninja]#*/}; live_pct=$(( a * 100 / b )); live_txt="сборка: $a из $b"
      else live_txt="${M[pb1phase]:-запуск}"
        [[ -n ${M[pb1total]} ]] && live_txt+=" (пакетов ${M[pb1total]})"; fi ;;
    fortnite)
      local got=${M[fnmb]:-0} tot=${M[dltotal]:-0}
      (( tot > 0 )) && tot=$(( tot / 1048576 ))
      [[ -f $S/fn_total_mb ]] && tot=$(<$S/fn_total_mb)
      if (( tot > 0 )); then live_pct=$(( got * 100 / tot )); live_txt="скачано $(( got / 1024 )).$(( got % 1024 * 10 / 1024 )) из $(( tot / 1024 )) ГБ"
      else live_txt="скачано $(( got / 1024 )).$(( got % 1024 * 10 / 1024 )) ГБ"; fi
      # speed + ETA from a 90 s window of samples kept in globals (this file is re-sourced every frame)
      zmodload -F zsh/datetime p:EPOCHSECONDS 2>/dev/null
      (( ${+FN_T} )) || typeset -ga FN_T FN_G
      if (( got > 0 )); then FN_T+=($EPOCHSECONDS); FN_G+=($got); fi
      while (( ${#FN_T} > 2 && EPOCHSECONDS - FN_T[1] > 90 )); do shift FN_T; shift FN_G; done
      if (( ${#FN_T} > 1 && FN_T[-1] - FN_T[1] >= 10 )); then
        local r10=$(( (FN_G[-1] - FN_G[1]) * 10 / (FN_T[-1] - FN_T[1]) ))
        if (( r10 > 0 )); then
          live_txt+=" · $(( r10 / 10 )).$(( r10 % 10 )) МБ/с"
          (( tot > got )) && live_txt+=" · осталось ~$(( (tot - got) * 10 / r10 / 60 + 1 )) мин"
        fi
      fi
      [[ -n ${M[protonmb]} ]] && live_txt+=" · Proton ${M[protonmb]} МБ"
      [[ -n ${M[dlcat]} ]] && live_txt+=" ${D}(${M[dlcat]})${N}" ;;
  esac
}

# ---- frame
spin=(⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏); (( k = k % 10 + 1 ))
out=()
out+=("")
out+=("  ${W}FORTNITE НА M1 PRO — ЭТАП 1${N}  ${D}честная проверка EAC v2, без обходов${N}   $(date +%H:%M:%S)")
out+=("  ${D}$(rep ─ 74)${N}")
out+=("  Мак: свободно ${mac_free} ГБ · яркость минимум · виртуалка: $vm_state")
out+=("")
total=0; done_n=0
while IFS='|' read -r id st_ title detail; do
  [[ -z $id ]] && continue
  (( total++ ))
  case $st_ in
    done) (( done_n++ )); icon="${G}✔${N}"; line="${G}${title}${N}"; [[ -n $detail ]] && line+=" ${D}— $detail${N}" ;;
    run)  icon="${Y}${spin[k]}${N}"; line="${W}${title}${N}" ;;
    user) icon="${C}●${N}"; line="${C}${title}${N}"; [[ -n $detail ]] && line+=" ${C}— $detail${N}" ;;
    fail) icon="${R}✖${N}"; line="${R}${title}${N}"; [[ -n $detail ]] && line+=" ${R}— $detail${N}" ;;
    skip) icon="${D}–${N}"; line="${D}${title} (пропущено)${N}" ;;
    *)    icon="${D}○${N}"; line="${D}${title}${N}" ;;
  esac
  out+=("  $icon  $line")
  if [[ $st_ == run ]]; then
    step_live $id
    [[ -z $live_txt && -n $detail ]] && live_txt=$detail
    if [[ -n $live_pct ]]; then out+=("       $(mkbar $live_pct 34) ${W}${live_pct}%${N}  ${live_txt}")
    elif [[ -n $live_txt ]]; then out+=("       ${Y}…${N} ${live_txt}"); fi
  fi
done < $S/steps
out+=("")
pct=$(( total ? done_n * 100 / total : 0 ))
out+=("  Всего: $(mkbar $pct 40) ${W}${done_n}/${total}${N} шагов")
out+=("")
out+=("  ${D}✔ готово  ${Y}⠋${D} идёт  ${C}●${D} нужен ты  ○ ждёт  ${R}✖${D} ошибка   ·  выход: Ctrl-C${N}")

print -rn -- $'\e[H'
for l in "${out[@]}"; do print -r -- "$l"$'\e[K'; done
print -rn -- $'\e[J'
