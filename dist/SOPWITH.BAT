@ECHO OFF
REM sopwith16 @VERSION@: Sopwith. Run from the directory that holds SOPWITH.
IF NOT EXIST SOPWITH\SOPWITH.EXE GOTO MISSING
SOPWITH\SOPWITH.EXE %1 %2 %3 %4 %5 %6 %7 %8 %9
GOTO END
:MISSING
ECHO SOPWITH\SOPWITH.EXE not found.
ECHO Run this SOPWITH.BAT from the directory that holds SOPWITH.
:END
