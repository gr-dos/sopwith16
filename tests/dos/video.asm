;
; video - play.c's INT 10h handler: notes what is written and passes it on
;
; Copyright (C) 2026 The sopwith16 authors.  GNU General Public License,
; version 2 or (at your option) any later version; see LICENSE.
;
; Function 0Eh's character is added to _said, and function 0's mode as a
; byte 1 and the mode. Every register is as it was for the old handler.
;
	.MODEL	small

TEXTMAX	equ	4096

	.DATA
	public	_said, _nsaid
_nsaid	dw	0
_said	db	TEXTMAX dup (0)

	.CODE
	public	video_, _old10
_old10	dd	0

video_:
	pushf
	cmp	AH,0EH
	je	note
	or	AH,AH
	jne	pass
note:	push	DS
	push	BX
	mov	BX,DGROUP
	mov	DS,BX
	mov	BX,_nsaid
	cmp	BX,TEXTMAX-2
	ja	full
	or	AH,AH
	jne	char
	mov	byte ptr _said[BX],1
	inc	BX
char:	mov	_said[BX],AL
	inc	BX
	mov	_nsaid,BX
full:	pop	BX
	pop	DS
pass:	popf
	jmp	dword ptr CS:_old10

	end
