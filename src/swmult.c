/*
	swmult	 -	sopwith16: multiple players, without the network

	Copyright (C) 1984-2003 David L. Clark.
	Copyright (C) 2026 The sopwith16 authors.
	This program is free software; you can redistribute it and/or modify it under
	the terms of the GNU General Public License as published by the Free Software
	Foundation; either version 2 of the License, or (at your option) any later
	version.  See the file COPYING.

	In place of SWMULTIO.C, SWNETIO.C and _DKIO.ASM, which drove BMB's
	Imaginet network through a diskette controller.  The Author's Edition
	cannot select that mode (playmode is never MULTIPLE: its -m option and
	menu entry are commented out in SWINIT.C), and the routines call BMB
	library functions that are not in the source release.

	movemult, which the two player asynchronous mode uses, is SWMULTIO.C's
	without its network case.  The network's entry points remain for the
	calls in the other modules, and end the game if ever reached.
*/
#include	"sw.h"


extern	BOOL	compplane;		/* Moving computer plane flag	   */
extern	BOOL	plyrplane;		/* Moving player plane flag	   */
extern	int	currobx;		/* Current object index 	    */
extern	int	endsts[];		/* End of game status and move count*/
extern	int	dispcnt;		/* Displays to delay keyboard	    */
extern	int	endstat;		/* End of game status for curr. move*/

extern	OBJECTS *initpln();




movemult( obp )
OBJECTS *obp;
{
register OBJECTS *ob;

	plyrplane = compplane = FALSE;

	endstat = endsts[currobx = ( ob = obp )->ob_index];

	if ( !dispcnt )
		interpret( ob, asynget( ob ) );
	else {
		ob->ob_flaps = 0;
		ob->ob_bombing = FALSE;
	}
	if ( ( ( ob->ob_state == CRASHED ) || ( ob->ob_state == GHOSTCRASHED ))
		&& ( ob->ob_hitcount <= 0 ) )
		if ( ob->ob_life > QUIT ) {
			++ob->ob_crashcnt;
			initpln( ob );
		}
	return( movepln( ob ) );
}




static	nonet()
{
	swend( "No network support", NO );
}



init1mul()
{
	nonet();
}



init2mul()
{
	nonet();
}



multget()
{
	nonet();
	return( 0 );
}



multput()
{
	nonet();
}



char	*multclos()
{
	return( NULL );
}
