#!/bin/zsh
# pget.sh URL OUTFILE [PARTS] — parallel ranged download over Wi-Fi (en0).
# Each part resumes where it stopped (up to 20 tries); sizes are checked before joining.
url=$1; out=$2; n=${3:-8}
size=$(curl -sIL --interface en0 "$url" | tr -d '\r' | awk 'tolower($1)=="content-length:"{s=$2} END{print s}')
[[ -n $size && $size -gt 0 ]] || { echo "no size"; exit 1; }
chunk=$(( (size + n - 1) / n ))

fetch_part() {
  local i=$1 s e want f have tries=0
  s=$(( i * chunk )); e=$(( s + chunk - 1 )); (( e >= size )) && e=$(( size - 1 ))
  want=$(( e - s + 1 )); f="$out.part$i"
  while :; do
    have=0; [[ -f $f ]] && have=$(stat -f %z "$f")
    (( have == want )) && return 0
    (( have > want )) && { echo "part $i too big ($have > $want)"; return 1; }
    (( tries++ >= 20 )) && { echo "part $i failed after 20 tries"; return 1; }
    curl -s --interface en0 -L --connect-timeout 20 -r $(( s + have ))-$e "$url" >> "$f" || sleep 2
  done
}

for i in $(seq 0 $((n-1))); do fetch_part $i & done
wait
for i in $(seq 0 $((n-1))); do
  s=$(( i * chunk )); e=$(( s + chunk - 1 )); (( e >= size )) && e=$(( size - 1 ))
  [[ -f "$out.part$i" && $(stat -f %z "$out.part$i") -eq $(( e - s + 1 )) ]] || { echo "part $i incomplete"; exit 1; }
done
cat $(for i in $(seq 0 $((n-1))); do echo "$out.part$i"; done) > "$out" && rm -f "$out".part*
ls -l "$out"; echo "expected $size"
[[ $(stat -f %z "$out") -eq $size ]]
