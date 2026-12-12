#!/bin/zsh
# dashboard.zsh — live progress of the Fortnite-on-M1 experiment (Ctrl-C to quit)
export LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8
k=0
tput civis 2>/dev/null; print -rn -- $'\e[2J'
trap 'tput cnorm 2>/dev/null; print; exit 0' INT TERM
while :; do
  source $HOME/VMs/fn-eac/scripts/dash-render.zsh 2>/dev/null || print -r -- "render error"
  sleep 2
done
