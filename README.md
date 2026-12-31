# sopwith16

Sopwith (The Author's Edition) for 16-bit DOS: David L. Clark's biplane
game of 1984, from the source he released under the GNU GPL in 2003,
built as `SOPWITH.EXE`, a small-model, real-mode 8086 program for any PC
with an 8088 or better and a CGA, EGA or VGA display. It is a port, not
a new game: the same graphics, keys, sound and play.

Built with Open Watcom and [libc16](https://github.com/gr-dos/libc16)
and nothing else, following
[hello16](https://github.com/gr-dos/hello16)'s conventions.

## Installing and playing

Download `sopwith16-VERSION-dos.zip` from the
[releases](https://github.com/gr-dos/sopwith16/releases) and unzip it
anywhere, `C:\GAMES` say. It has the layout of a
[GR-DOS](https://github.com/gr-dos/gr-dos) game package:

    SOPWITH.BAT            runs SOPWITH\SOPWITH.EXE from C:\GAMES
    SOPWITH\SOPWITH.EXE    the game
    SOPWITH\README.TXT     installing, playing, the keys
    SOPWITH\COPYING.TXT    copyrights, and where the source is
    SOPWITH\SOPWITH.LIC    the GNU GPL, version 2

Type `SOPWITH` in `C:\GAMES`. It needs no `PATH`, reads nothing from the
environment and writes no files. [dist/README.TXT](dist/README.TXT) has
the keys and options, and what differs from the 2003 release.

The directory is `SOPWITH`, not `SOPWITH16`, because DOS names have at
most 8 characters.

## Documents

- [docs/PROVENANCE.md](docs/PROVENANCE.md): the upstream, its archive and
  checksum, the licenses, and every change.
- [docs/VERIFICATION.md](docs/VERIFICATION.md): what has been tested,
  under emulation only so far, and what has not.
- [tests/README.md](tests/README.md): how the tests work.

## Building

On Linux, with GNU make, `curl`, `unzip`, `xz`, `patch`, `sha256sum`,
`zip` and Perl 5.36 or later; the tests need `dosbox-x`:

    make                # build/SOPWITH.EXE
    make test           # 8086 opcodes, and scripted games compared with
                        # the original's, frame for frame
    make dist           # build/dist/sopwith16-VERSION-dos.zip, its source
                        # sopwith16-VERSION-src.tar.gz, and their .sha256
    make test-dist      # the package checked, rebuilt identically, and
                        # run from C:\GAMES under DOSBox-X
    make golden         # tests/golden against the original SWAUTH.EXE
    make check-vendor   # vendor/sopwith against its manifest
    make clean

`make` fetches the pinned libc16 release (`scripts/fetch-libc16`) and the
Open Watcom snapshot it names, each checked by SHA-256, into `build/`.

| | |
|---|---|
| `vendor/sopwith/` | the 2003 GPL source, unmodified, with `vendor/sopwith.sha256` |
| `patches/` | the changes to it, applied in order into `build/src` |
| `src/` | sopwith16's own modules |
| `dist/` | the package's launcher and texts |
| `tests/`, `scripts/` | tests; fetching, packaging, checks, releasing |

## Contributing and releases

`main` changes only through a pull request, and `ci.yml`'s `test` check
must pass, for administrators too; the same protection as hello16.

A merge to `main` whose `VERSION` has no release yet is built, tested,
tagged and published by `release.yml`; so a pull request that should
release raises `VERSION`. If a release fails, re-run the workflow: it
carries on from where it stopped (hello16's README, "Releases").

Each release has its source, `sopwith16-VERSION-src.tar.gz`, as the GPL
asks. [dist16.source](dist16.source) names it, and libc16's, for GR-DOS,
which ships both with the game. `make dist` fails unless it names this
`VERSION` and the pinned libc16.

## License

GNU GPL, version 2 or any later version: [LICENSE](LICENSE). Sopwith is
Copyright (C) 1984-2003 David L. Clark. The scripts that come from
hello16 and rogue16 (`scripts/release`, `scripts/fetch-libc16`,
`scripts/check-8086`, `tests/release.sh`) are MIT: [LICENSE-MIT](LICENSE-MIT).
