;
;	port16	 -	sopwith16: port I/O and far block moves
;
;	Copyright (C) 2026 The sopwith16 authors.
;	This program is free software; you can redistribute it and/or modify it under
;	the terms of the GNU General Public License as published by the Free Software
;	Foundation; either version 2 of the License, or (at your option) any later
;	version.  See the file COPYING.
;
;	In place of BMBLIB.C's inportb, outportb and movblock, which called
;	Microsoft C's inp, outp and movedata; libc16 has none of the three.
;	Like the game's own assembler, they are called with C's (cdecl)
;	convention and keep SI, DI, BP and DS.
;

	.MODEL	small,c

	.CODE

	public	inportb
	public	outportb
	public	movblock

;	int inportb( unsigned port )

inportb:
	mov	BX,SP
	mov	DX,SS:[BX+2]
	in	AL,DX
	xor	AH,AH
	ret

;	int outportb( unsigned port, int data )

outportb:
	mov	BX,SP
	mov	DX,SS:[BX+2]
	mov	AX,SS:[BX+4]
	out	DX,AL
	xor	AH,AH
	ret

;	void movblock( unsigned srcoff, unsigned srcseg,
;		       unsigned destoff, unsigned destseg, unsigned count )

movblock:
	push	BP
	mov	BP,SP
	push	SI
	push	DI
	push	DS
	mov	SI,[BP+4]
	mov	DI,[BP+8]
	mov	ES,[BP+10]
	mov	CX,[BP+12]
	mov	DS,[BP+6]
	cld
	shr	CX,1
	rep	movsw
	adc	CX,CX			; the odd byte, if any
	rep	movsb
	pop	DS
	pop	DI
	pop	SI
	pop	BP
	ret

	end
