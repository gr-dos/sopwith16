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

# The addresses the scripts poke and read. A wrong one would damage the
# game, so nothing runs without all of them.
explseed=$(sh "$here/addr" "$map" explseed) &&
  nobjects=$(sh "$here/addr" "$map" nobjects) &&
  countmove=$(sh "$here/addr" "$map" countmove) || exit 2
for g in "$here"/games/*.game; do
  sed "s/@explseed@/$explseed/; s/@nobjects@/$nobjects/; s/@countmove@/$countmove/" \
    "$g" > "$run/scripts/$(basename "$g")"
done
printf '# args: -?\n' > "$run/scripts/help.game"
# -p is not an option (docs/PROVENANCE.md); -j, -q and -x are.
printf '# args: -p1\n' > "$run/scripts/badopt.game"
printf '# args: -s -j -q -x\n20 quit\n' > "$run/scripts/options.game"
# 4 KB more than it takes to load the program, by its MZ header: not
# enough for the objects, which are 11,800 bytes.
u16() { od -A n -t u2 -j "$1" -N 2 "$exe" | tr -d ' '; }
load=$(($(u16 4) * 32 - $(u16 8) + $(u16 10) + 16))
printf '# args: -s -k\n0 memory %x\n20 quit\n' $((load + 256)) > "$run/scripts/nomem.game"

# NAME MACHINE, longest first
{ for g in $games; do echo "$g cga"; done
  for m in ega vgaonly tandy; do echo "single $m"; done
  for g in rounds menu wait help badopt options nomem; do echo "$g cga"; done; } |
xargs -P "$jobs" -L 1 sh -c 'MACHINE=$5 sh "$0/play.sh" "$1" "$2" "$3/scripts/$4.game" "$3/$4-$5"' \
  "$here" "$play" "$exe" "$run"

text()  { tr -d '\r' < "$run/$1/TEXT.TXT" 2>/dev/null; }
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

# The help, which must list the options getflags is given, and no others.
opts=$(sed -n 's/^[[:space:]]*"\([a-z&]*\)&:",$/\1/p' build/src/swinit.c |
  tail -1 | tr '&' '\n' | sort | tr -d '\n')
listed=$(text help-cga | sed -n 's/^ *-\([a-z]\)[^ ]* *: .*/\1/p' | sort | tr -d '\n')
check "help: lists '$listed', the game takes '$opts'" [ -n "$opts" -a "$listed" = "$opts" ]
for g in help badopt; do
  check "$g: exit status" has $g-cga "exit 1"
  check "$g: text mode" has $g-cga "mode 3"
  check "$g: no help" grep -q "^Usage:  sopwith" "$run/$g-cga/TEXT.TXT"
done
check "options: -s -j -q -x not taken" has options-cga "exit 255"

# No memory for the objects: a message and status 1, with no video mode
# set and the clock (the second interrupt the game takes) never taken.
check "nomem: says '$(text nomem-cga)'" [ "$(text nomem-cga)" = "SOPWITH: not enough memory" ]
for l in "end 0" "exit 1" "mode 3" "vectors ok"; do
  check "nomem: not '$l'" has nomem-cga "$l"
done

# tests/addr takes one good address and nothing else.
bad() {
  printf "$1" > "$run/bad.map"
  ! sh "$here/addr" "$run/bad.map" x > "$run/bad.out" 2>&1 &&
    grep -q "bad.map: _x: " "$run/bad.out"
}
printf '05fd:4dfe*     _x\n05fd:4e00      _xx\n' > "$run/good.map"
check "addr: a good map" [ "$(sh "$here/addr" "$run/good.map" x)" = 4dfe ]
check "addr: missing" bad '05fd:4e00      _xx\n'
check "addr: twice" bad '05fd:4dfe      _x\n05fd:4e00      _x\n'
check "addr: not hexadecimal" bad '05fd:4dzz      _x\n'
check "addr: short" bad '05fd:4d      _x\n'

echo "$pass passed, $fail failed"
[ "$fail" -ne 0 ] || [ "${KEEP:-0}" = 1 ] || rm -rf "$run"
[ "$fail" -eq 0 ]
