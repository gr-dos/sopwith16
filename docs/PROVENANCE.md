# Provenance

sopwith16 is Sopwith, The Author's Edition, as its author released it
under the GPL in 2003, changed only by `patches/`, with two modules of
sopwith16's own in `src/`.

## The upstream

| | |
|---|---|
| Release | Sopwith, The Author's Edition, David L. Clark, GPL re-release of 2003 |
| Archive | `gplsrc.zip` |
| SHA-256 | `8d007dc92073a60db6242c92736637dc8ae3111c4646f5f1083f42b2d96b1678` |
| Fetched from | <https://fragglet.github.io/sdl-sopwith/original-files/gplsrc.zip> |
| Vendored as | `vendor/sopwith/`, 36 of its 38 files, byte for byte |
| Manifest | `vendor/sopwith.sha256` |
| License | GNU GPL, version 2 or any later version |

The two files left out are not source: a saved web page of the GPL, and
the picture on it. `LICENSE` is the FSF's own text of the GPL, version 2.
`scripts/check-vendor` checks the vendored files against the manifest (CI
runs it); with `--zip` it also downloads the archive, checks it, and
compares every file.

The archive is the only copy found: there is no known repository with the
DOS source's history, so the archive's checksum stands for a revision.
It comes from the site of SDL Sopwith, not from the author's own.

Other files there, not used in the build:

- `origsrc.zip` (SHA-256 `e9be6de5…5a04`): the same game's source as first
  released in 2000, under a license that forbids commercial use.
- `swauth.zip` (`e8a14791…6035`): `SWAUTH.EXE`, the author's build.
  `make golden` downloads it to check the tests. It is not in this
  repository or the package.

## Licensing

- Every vendored file but one has the notice "Copyright (C) 1984-2003
  David L. Clark" and the GPL, version 2 or later. The exception is
  `SYSINT.H`, which has no notice at all; it is part of the same GPL
  release and is taken to be under its terms.
- `BMBLIB.C` credits Jack Cole for `getflags`. The title screen also shows
  BMB Compuscience Canada's copyright of 1984-1987. Both are kept.
- sopwith16's patches, `src/` and the rest: GPL, version 2 or later. As
  the GPL asks, each changed file says so, with the date, in its
  Modification History.
- Scripts that come from hello16 and rogue16 are MIT (`NOTICE`). That file is not
  named as a license: with two, GitHub finds no license at a release's
  commit (`NOASSERTION`), and GR-DOS does not take the release.
- libc16, linked into `SOPWITH.EXE`, is MIT; its notice is in the
  package's `COPYING.TXT`.

## The changes

`make` copies the vendored files to `build/src` with lower case names and
Unix line ends, then applies:

| Patch | Files | What and why |
|---|---|---|
| `0001-wasm.patch` | `sw.ha`, `_inta.asm`, `swgrph.asm`, `swutil.asm` | Written for MASM; Open Watcom's assembler wants operand sizes stated and no symbol defined twice |
| `0002-watcom-libc16.patch` | several `.c` | Counters changed by the timer interrupt are `volatile`; `main` and library functions are declared as libc16 has them; a missing return value; three helpers move to `src/port16.asm` |
| `0003-fixes.patch` | `swinit.c`, `swmain.c`, `swtitle.c` | The repairs below |
| `0004-version.patch` | `swinit.c` | The help (`-?`) names sopwith16 and its version, and lists `-x`, which the game takes, in place of `-p#`, which it does not |

`src/port16.asm` has port input and output and a far copy. `src/swmult.c`
replaces `SWMULTIO.C`, the network game, which the 2003 release's own
options no longer offer. The Atari files are not built.

### Repairs

These are the only intended differences in play.

- **Ammunition.** `initshot` tested the rounds left through a pointer it
  had not yet set, so the guns of the 2003 `SWAUTH.EXE` go on firing with
  none: the count was seen to go to 0, then -1, -2, -3. Here they stop.
- **The clock.** Every tick adds to the moves the game owes, at the title
  and menus too. The original then races to play them all,
  and after about three minutes the 16-bit count overflows and
  the game does not move at all. Here a tick adds nothing once two moves
  are owed, so it never owes more than two and a remainder (35 units, at
  15 a move and 10 a tick). A PC too slow to keep up plays slower, where the original
  tries to catch up.
- **Objects.** The table of objects, from `malloc`, is cleared before it
  is used. If there is no memory for it, the game says so and ends with
  status 1, before it sets the video mode or any interrupt; the original
  does not check.
