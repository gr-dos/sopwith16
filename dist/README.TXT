sopwith16 @VERSION@: Sopwith (The Author's Edition) for 16-bit DOS
===============================================================

Sopwith, David L. Clark's 1984 biplane shoot-'em-up, from the source he
released under the GNU General Public License in 2003, rebuilt for any
PC with an 8088 or better and a CGA, EGA or VGA display.

  https://github.com/gr-dos/sopwith16


Installing
----------

Unzip the package anywhere, such as C:\GAMES:

    C:\GAMES\SOPWITH.BAT             runs the game, from C:\GAMES
    C:\GAMES\SOPWITH\SOPWITH.EXE     the game
    C:\GAMES\SOPWITH\README.TXT      this file
    C:\GAMES\SOPWITH\COPYING.TXT     copyrights, and where the source is
    C:\GAMES\SOPWITH\SOPWITH.LIC     the license, the GNU GPL version 2

In C:\GAMES, type SOPWITH. Or run C:\GAMES\SOPWITH\SOPWITH.EXE from any
directory. It needs no PATH and nothing in the environment, writes no
files, and needs about @MEMORY@ KB of free memory.


Playing
-------

    SOPWITH            choose the game and the controls from menus
    SOPWITH -n -k      novice, keyboard: no stalling, no birds or oxen,
                       and ammunition and bombs do not run out
    SOPWITH -s -k      single player, expert
    SOPWITH -c -k      single player against computer planes
    SOPWITH -?         all the options

Add -q to start with the sound off, use -j instead of -k for joystick
and keyboard, and add -x for missiles and starbursts.

Destroy the enemy's buildings and tanks, and come home for fuel, bombs
and ammunition. Open the throttle, then pull up before the end of the
runway.

    X      accelerate              ,   pull up
    Z      slow down               /   push down
    Space  fire                    .   roll over
    B      drop a bomb             H   fly home by itself
    S      sound on or off         P   pause (any key goes on)
    V      fire a missile (-x)     C   drop a starburst (-x)
    Ctrl-Break  leave the game

The bars beside the map are, from the left: planes, fuel, bombs,
ammunition, missiles and starbursts.


What is different from the 2003 release
---------------------------------------

The game is the same, frame for frame, but for three repairs:

- When the ammunition is gone the guns stop. In the 2003 SWAUTH.EXE they
  go on firing, by a slip in the source.
- However long the title screen is left up, the game then plays at its
  normal speed. It used to race, and after three minutes it froze.
- For the same reason, a PC too slow to keep up no longer falls further
  and further behind: the game just runs slower.

"2 players on asynchronous line" is there, as it was, but needs BMB
Compuscience's own serial drivers (NAME$BMB, SER$BMB) and stops with an
error without them.


License
-------

Copyright (C) 1984-2003 David L. Clark, and the sopwith16 authors. This
program is free software under the GNU General Public License, version 2
or any later version, with no warranty: see SOPWITH.LIC and COPYING.TXT.
The complete source of this version is at
https://github.com/gr-dos/sopwith16/releases/tag/v@VERSION@
