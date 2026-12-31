#!/bin/sh
#
# make test (tests/README.md): play tests/games under DOSBox-X's 8086 and
# check the logs: the scripted games frame for frame against
# tests/golden, which are the original SWAUTH.EXE's (tests/golden.sh),
# and the ones sopwith16 changes by what they must show.
#
# usage: tests/run.sh SOPWITH.EXE SOPWITH.MAP PLAY.EXE
# Environment: tests/play.sh's, JOBS (games at a time; default the number
# of CPUs, at most 12), KEEP=1 to keep build/run.
set -u
exe=$1 map=$2 play=$3
here=$(dirname "$0")
run=build/run
pass=0 fail=0
ok()     { pass=$((pass + 1)); }
not_ok() { echo "FAIL: $*"; fail=$((fail + 1)); }
check()  { what=$1; shift; if "$@"; then ok; else not_ok "$what"; fi; }
command -v "${DOSBOX:-dosbox-x}" > /dev/null || { echo "dosbox-x not found" >&2; exit 2; }

games="single single2 novice missile fight fight2"
jobs=${JOBS:-$(nproc)}
[ "$jobs" -le 12 ] || jobs=12
rm -rf "$run"
mkdir -p "$run/scripts"

# addr NAME: a variable's offset in DGROUP, from the map
addr() { awk -v n="_$1" '$2 == n { sub(/.*:/, "", $1); print substr($1, 1, 4) }' "$map"; }
for g in "$here"/games/*.game; do
  sed "s/@explseed@/$(addr explseed)/; s/@nobjects@/$(addr nobjects)/; s/@countmove@/$(addr countmove)/" \
    "$g" > "$run/scripts/$(basename "$g")"
done
printf '# args: -?\n' > "$run/scripts/help.game"

# NAME MACHINE, longest first
{ for g in $games; do echo "$g cga"; done
  for m in ega vgaonly tandy; do echo "single $m"; done
  for g in rounds menu wait help; do echo "$g cga"; done; } |
xargs -P "$jobs" -L 1 sh -c 'MACHINE=$5 sh "$0/play.sh" "$1" "$2" "$3/scripts/$4.game" "$3/$4-$5"' \
  "$here" "$play" "$exe" "$run"

log()   { cat "$run/$1/LOG.TXT" 2>/dev/null; }
has()   { log "$1" | grep -qx "$2"; }
same()  { log "$1" | cmp -s - "$here/golden/$2.log"; }
for g in $games; do
  check "$g: not the original's frames (diff $run/$g-cga/LOG.TXT tests/golden/$g.log)" same "$g-cga" "$g"
done
for m in ega vgaonly tandy; do
  check "single on $m: not the original's frames" same "single-$m" single
done

# The changes (docs/PROVENANCE.md, "The changes").
check "rounds: fired without ammunition ($(log rounds-cga | grep left))" has rounds-cga "left 75 0"
for g in menu wait; do
  # 180 ticks are 120 moves, however long the title was up
  n=$(log $g-cga | awk '/^moves/ { m[++i] = $3 } END { print m[2] - m[1] }')
  check "$g: $n moves in 180 ticks, not 120" [ "$n" -ge 119 -a "$n" -le 121 ]
  # Break ends the game and puts everything back
  check "$g: exit status" has $g-cga "exit 0"
  check "$g: text mode" has $g-cga "mode 3"
  check "$g: interrupt vectors" has $g-cga "vectors ok"
done
check "help: exit status" has help-cga "exit 1"
check "help: text mode" has help-cga "mode 3"

echo "$pass passed, $fail failed"
[ "$fail" -ne 0 ] || [ "${KEEP:-0}" = 1 ] || rm -rf "$run"
[ "$fail" -eq 0 ]
