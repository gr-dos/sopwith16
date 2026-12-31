#!/bin/sh
#
# Check tests/golden against the original game: download the 2003 GPL
# release's own SWAUTH.EXE, play tests/games on it and compare. With
# --update, replace tests/golden with what it does.
#
# usage: tests/golden.sh PLAY.EXE [--update]     (make golden)
# Environment: tests/play.sh's, and JOBS (default the CPUs, at most 12).
set -eu
play=$1
here=$(dirname "$0")
url=https://fragglet.github.io/sdl-sopwith/original-files/swauth.zip
sha256=e8a147911e3f0a1ed70e7914a4a48837a4f42ac3ae99d3c0c5d3a49eafcf6035
# explseed's offset in SWAUTH.EXE's DGROUP, found by disassembling it
explseed=6b1a
run=build/golden
games="single single2 novice missile fight fight2"
jobs=${JOBS:-$(nproc)}
[ "$jobs" -le 12 ] || jobs=12

rm -rf "$run"
mkdir -p "$run"
curl -fsSL -o "$run/swauth.zip" "$url"
echo "$sha256  $run/swauth.zip" | sha256sum -c --quiet
unzip -q -j "$run/swauth.zip" '*swauth.exe' -d "$run"
for g in $games; do
  sed "s/@explseed@/$explseed/" "$here/games/$g.game" > "$run/$g.game"
done
echo "$games" | tr ' ' '\n' | xargs -P "$jobs" -I{} \
  sh "$here/play.sh" "$play" "$run/swauth.exe" "$run/{}.game" "$run/{}"
rc=0
for g in $games; do
  if [ "${2:-}" = --update ]; then
    cp "$run/$g/LOG.TXT" "$here/golden/$g.log"
  elif cmp "$run/$g/LOG.TXT" "$here/golden/$g.log"; then
    echo "$g: SWAUTH.EXE's"
  else
    rc=1
  fi
done
exit $rc
