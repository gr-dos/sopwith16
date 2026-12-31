# Verification

**Everything here was done under an emulator, DOSBox-X. sopwith16 has not
been run on real hardware, or on GR-DOS.**

## Against the original

`make test` plays six scripted games, 2,500 to 3,500 timer ticks each
(2.3 to 3.2 minutes of play), with random keys, on an emulated 8086 with
CGA. After every tick it records a checksum of the screen's memory and
whether the speaker is on. All six logs are the same, line for line, as
those of the author's `SWAUTH.EXE` (`tests/golden`):

| game | options |
|---|---|
| `single`, `single2` | `-s -k` |
| `novice` | `-n -k` |
| `missile` | `-s -x -k` |
| `fight`, `fight2` | `-c -k`, `-c -x -k` |

`single` is also played with EGA, VGA and Tandy emulated, with the same
result.

## The rest

| what | how | result |
|---|---|---|
| 8086 code only | `scripts/check-8086` disassembles every object of the game; libc16's own build checks its | none newer |
| Title and menus | S, E, K typed at the title | a game starts |
| Leaving with Break | the enhanced keyboard's `E0 46` | status 0, text mode, interrupts 5, 9, 1Bh and 1Ch restored |
| Ammunition | 3 rounds, 6 shots | stops at 0; the original goes to -3 |
| A wait at the title | 3,400 ticks (3.1 minutes) | 120 moves in the next 180 ticks, as without; the original's screen does not change again |
| Too little memory | 4 KB more free than it takes to load the program | a message and status 1; no video mode set, no interrupt taken |
| Options | `-?`, `-p1`, `-s -j -q -x` | the help lists exactly the options the game takes; an unknown one shows the help, status 1 |
| The package | `make test-dist` | complete, builds to the same bytes twice; `SOPWITH.BAT -?` in `C:\GAMES` shows this version's help, status 1; runs in the memory `README.TXT` asks for |

Speed, measured once by hand on DOSBox-X's 8086, computer game: at 20,000
cycles both programs make 364 moves in 546 ticks. At 300 cycles, a rough
stand-in for a 4.77 MHz 8088, sopwith16 makes 224 and the original 245.

## Not tested

- Any real PC: an XT with a real CGA (flicker, snow, speed), its keyboard
  and its speaker.
- An XT keyboard's Break, scan code 46h without E0. Sent to the emulator
  it did nothing, in the original too; whether that is the game or the
  way the test sends it is not known.
- The joystick.
- What the speaker plays: only whether it is on is compared.
- A game played to its end (won, or five planes lost) on purpose.
- "2 players on asynchronous line": it needs BMB Compuscience's drivers,
  which were not found.
- GR-DOS.
