#!/bin/sh
#
# Play one scripted game under DOSBox-X, headless, as an 8086.
#
# usage: tests/play.sh PLAY.EXE PROGRAM SCRIPT OUTDIR [ARGS]
#
# OUTDIR is replaced; it gets LOG.TXT (tests/dos/play.c) and any screen
# dumps. ARGS override those of SCRIPT's "# args:" line. SCRIPT's @NAME@s
# must have been replaced by addresses.
# Environment: DOSBOX (default dosbox-x), MACHINE (default cga), CYCLES
# (default 20000), LIMIT (seconds, default 240).
set -u
play=$1 exe=$2 script=$3 out=$4
args=${5-$(sed -n 's/^# args: *//p' "$script")}
rm -rf "$out"
mkdir -p "$out" && cp "$play" "$out/PLAY.EXE" && cp "$exe" "$out/GAME.EXE" &&
  cp "$script" "$out/SCRIPT.TXT" && cd "$out" || exit 2
SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout "${LIMIT:-240}" \
  "${DOSBOX:-dosbox-x}" -defaultconf -silent -nogui -nomenu -fastlaunch \
  -set "dosbox machine=${MACHINE:-cga}" \
  -set "cpu cputype=8086" -set "cpu core=normal" \
  -set "cpu cycles=fixed ${CYCLES:-20000}" -set "cpu turbo=true" \
  -c "mount c \"$PWD\"" -c "c:" \
  -c "PLAY GAME.EXE SCRIPT.TXT LOG.TXT $args >OUT.TXT" -c "exit" \
  > dosbox.log 2>&1
[ -s LOG.TXT ] || { echo "$out: no log (timed out?)" >&2; exit 1; }
tr -d '\r' < LOG.TXT > log && mv log LOG.TXT
