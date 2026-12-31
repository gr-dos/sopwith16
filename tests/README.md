# Tests

`make test` and `make test-dist` need DOSBox-X; CI runs both, and
`tests/release.sh`, on every pull request.

- **`dos/play.c`** (`PLAY.EXE`) runs a program under a script: it hooks
  the timer, presses keys at given ticks, and after each tick notes a
  checksum of the screen and the speaker's state. `video.asm` notes what
  the program writes through the BIOS, as the game does, in `TEXT.TXT`.
  The header comment of `play.c` lists the script's actions.
- **`games/*.game`** are the scripts. `@NAME@` is a variable's address,
  taken from the link map by `addr`, which refuses a map without exactly
  one good address for it; `poke @explseed@` fixes the random seed.
- **`golden/*.log`** are the logs of the author's `SWAUTH.EXE`.
  `make golden` downloads it (checked by SHA-256), plays the same games
  and compares.
- **`run.sh`** (`make test`) plays the games on `SOPWITH.EXE`, several at
  a time, against `golden`, then checks what sopwith16 repairs
  (`docs/PROVENANCE.md`). `KEEP=1` keeps the logs in `build/run`.
- **`check-dist`** (`make test-dist`) checks the package and runs it.
- **`release.sh`** tests `scripts/release` with a stand-in for `gh`.
