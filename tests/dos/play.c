/*
 * play - run the game from a script and log its screen at every clock tick
 *
 * Copyright (C) 2026 The sopwith16 authors.  GNU General Public License,
 * version 2 or (at your option) any later version; see LICENSE.
 *
 *   PLAY PROGRAM SCRIPT LOG [ARGUMENTS]
 *
 * Runs PROGRAM with ARGUMENTS and hooks the timer interrupt (INT 8). Ticks
 * are numbered from the one after PROGRAM hooks INT 1Ch, which starts the
 * game's own clock, so a script does the same thing to every build. At
 * each tick, before PROGRAM's clock runs (so it is idle, waiting for it),
 * the CGA's 16 KB are summed. SCRIPT has a line for each action:
 *
 *   TICK key HEX    the keyboard sends scan code HEX (at most one a tick)
 *   TICK bios HEX   HEX (scan code, character) goes in the BIOS's buffer
 *   TICK dump N     the screen is saved, to be written as SCREENN.BIN
 *   TICK poke OFF   the word at OFF in the game's DGROUP is set to 1D43h:
 *                   the explosions' random seed, else taken from the timer
 *   TICK rounds P   the player's plane has 3 rounds left; P is the offset
 *                   of nobjects, the pointer to the objects
 *   TICK left P     "left TICK N": that plane has N rounds left
 *   TICK moves P    "moves TICK N": N is the word at P, countmove, the
 *                   number of moves the game has made
 *   TICK light      from now on the screen is not summed, which takes an
 *                   8088 longer than a tick
 *   0 memory PARAS  PROGRAM is run with PARAS (hex) paragraphs of memory free
 *   TICK quit       PROGRAM is ended from outside, with exit status 255
 *
 * LOG gets a line "TICK SUM SPEAKER" for every tick on which either
 * changed (SUM in hex, SPEAKER 1 when the timer drives it), then the exit
 * status, the video mode and "vectors ok" if INT 5, 9, 1Bh and 1Ch are
 * what they were.
 *
 * TEXT.TXT gets what PROGRAM writes through the BIOS (INT 10h, function
 * 0Eh), as the game does, so it cannot be redirected; "{mode N}" is where
 * it set video mode N.
 *
 * Keys go through the keyboard controller's "write output buffer" command
 * (D2h), so the game reads them from port 60h in its own INT 9 handler.
 */
#include <conio.h>
#include <dos.h>
#include <libc16.h>
#include <process.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define MAXTICK 4000
#define MAXACT  600
#define DUMPS   3
#define MOVES   8

extern int inb(unsigned port);
#pragma aux inb = "in al,dx" "xor ah,ah" parm [dx] value [ax];
extern void outb(unsigned port, int v);
#pragma aux outb = "out dx,al" parm [dx] [ax];
extern unsigned long sum16(void);
#pragma aux sum16 = "push ds" "push si" "mov ax,0B800h" "mov ds,ax" \
    "xor si,si" "xor bx,bx" "xor dx,dx" "mov cx,8192" "cld" \
    "again: lodsw" "add bx,ax" "add dx,bx" "loop again" \
    "mov ax,bx" "pop si" "pop ds" value [dx ax] modify [bx cx];
extern void copy16(unsigned seg, unsigned off);
#pragma aux copy16 = "push ds" "push si" "mov ax,0B800h" "mov ds,ax" \
    "xor si,si" "mov cx,8192" "cld" "rep movsw" "pop si" "pop ds" \
    parm [es] [di] modify [ax cx di];

static struct { unsigned long sum; char spk; } __far ring[MAXTICK];
static struct { unsigned tick; char what; unsigned arg; } act[MAXACT];
static int nact, next;
static char __far dump0[16384];
static char __far dump1[16384];
static char __far dump2[16384];
static char __far *dumps[DUMPS];
static char dumped[DUMPS];
static struct { char what; unsigned tick, n; } moves[MOVES];
static int nmoves;
static char light;
static unsigned tick;
static int started;
static void __far *clock0;
static int ints[4] = { 5, 9, 0x1b, 0x1c };
static void __far *vec[4];
static void (__interrupt __far *old8)();
/* video.asm */
extern void __interrupt __far video();
extern void (__interrupt __far * __far old10)();
extern char said[];
extern int nsaid;
static unsigned paras;

#define VECTOR(n) (*(void __far * __far *)MK_FP(0, (n) * 4))
#define BIOSW(o)  (*(unsigned __far *)MK_FP(0x40, (o)))

/* A word of the game's DGROUP, whose segment is in its interrupt entry
 * code (_INTA.ASM): mov bx,DGROUP / mov ds,bx. */
static unsigned __far *word(unsigned off)
{
    unsigned char __far *p = VECTOR(0x1c);
    int i;

    for (i = 0; i < 200; i++)
        if (p[i] == 0xbb && p[i + 3] == 0x8e && p[i + 4] == 0xdb)
            return MK_FP(p[i + 1] | (p[i + 2] << 8), off);
    return (unsigned __far *)0;
}

/* Ends PROGRAM from the timer interrupt: it is waiting for the clock, not
 * in DOS, so DOS can be called. */
static void stop(void)
{
    int i;

    for (i = 0; i < 4; i++)
        VECTOR(ints[i]) = vec[i];
    started = 0;
    clock0 = VECTOR(0x1c);
    outb(0x20, 0x20);
    bdos(0x4c, 0, 0xff);
}

static void __interrupt __far timer(void)
{
    if (!started && VECTOR(0x1c) != clock0)
        started = 1;
    else if (started && VECTOR(0x1c) == clock0)
        started = 0, clock0 = (void __far *)0;  /* the game has ended */
    if (started && tick < MAXTICK) {
        ring[tick].sum = light ? 0 : sum16();
        ring[tick].spk = (inb(0x61) & 3) == 3;
        while (next < nact && act[next].tick <= tick) {
            unsigned a = act[next].arg;

            if (act[next].what == 'k') {
                while (inb(0x64) & 2)
                    ;
                outb(0x64, 0xd2);
                while (inb(0x64) & 2)
                    ;
                outb(0x60, a);
            } else if (act[next].what == 'b') {
                unsigned t = BIOSW(0x1c);

                BIOSW(t) = a;
                t += 2;
                BIOSW(0x1c) = t == 0x3e ? 0x1e : t;
            } else if (act[next].what == 'p') {
                *word(a) = 0x1d43;
            } else if ((act[next].what == 'm' || act[next].what == 'L') && nmoves < MOVES) {
                moves[nmoves].what = act[next].what;
                moves[nmoves].tick = tick;
                moves[nmoves++].n = act[next].what == 'm' ? *word(a) : *word(*word(a) + 24);
            } else if (act[next].what == 'l') {
                light = 1;
            } else if (act[next].what == 'r') {
                *word(*word(a) + 24) = 3;       /* ob_rounds */
            } else if (act[next].what == 'q') {
                stop();
            } else if (a < DUMPS) {
                copy16(FP_SEG(dumps[a]), FP_OFF(dumps[a]));
                dumped[a] = 1;
            }
            next++;
        }
        if (++tick == MAXTICK)
            stop();
    }
    (*old8)();
}


/* Takes all the memory but PARAS paragraphs of the largest free block. */
static unsigned take(unsigned paras)
{
    union REGS r;

    r.h.ah = 0x48;
    r.x.bx = 0xffff;
    intdos(&r, &r);
    if (r.x.bx <= paras + 1)
        return 0;
    r.x.bx -= paras + 1;
    r.h.ah = 0x48;
    intdos(&r, &r);
    return r.x.cflag ? 0 : r.x.ax;
}

static void give(unsigned seg)
{
    union REGS r;
    struct SREGS s;

    segread(&s);
    s.es = seg;
    r.h.ah = 0x49;
    intdosx(&r, &r, &s);
}

static void die(const char *what, const char *arg)
{
    fputs("play: ", stdout);
    fputs(what, stdout);
    fputs(arg, stdout);
    fputs("\n", stdout);
    exit(2);
}

static void num(unsigned long v, int radix, FILE *f)
{
    char b[12];

    fputs(libc16_ultoa(v, b, radix), f);
}

static void script(const char *name)
{
    static char line[80];
    char *p;
    FILE *f = fopen(name, "r");

    if (!f)
        die("cannot open ", name);
    while (fgets(line, sizeof line, f)) {
        if (line[0] < '0' || line[0] > '9')
            continue;
        if (nact == MAXACT)
            die("too many actions in ", name);
        act[nact].tick = (unsigned)strtol(line, &p, 10);
        while (*p == ' ')
            p++;
        act[nact].what = *p;
        if (p[0] == 'l' && p[1] == 'e')
            act[nact].what = 'L';               /* left, not light */
        if (p[0] == 'm' && p[1] == 'e')
            act[nact].what = 'M';               /* memory, not moves */
        while (*p > ' ')
            p++;
        act[nact].arg = (unsigned)strtoul(p, &p, 16);
        if (act[nact].what == 'M') {
            paras = act[nact].arg;
            if (!paras)
                die("memory 0 or no number in ", name);
            continue;
        }
        nact++;
    }
    fclose(f);
}

int main(int argc, char **argv)
{
    static char dname[] = "SCREEN0.BIN";
    static char buf[512];
    union REGS r;
    int i, rc, ok;
    unsigned n, taken = 0;
    FILE *f;

    if (argc < 4)
        die("usage: PLAY PROGRAM SCRIPT LOG [ARGUMENTS]", "");
    script(argv[2]);
    dumps[0] = dump0;
    dumps[1] = dump1;
    dumps[2] = dump2;
    for (i = 0; i < 4; i++)
        vec[i] = VECTOR(ints[i]);
    clock0 = VECTOR(0x1c);
    old8 = _dos_getvect(8);
    if (paras && !(taken = take(paras)))
        die("cannot limit the memory", "");
    old10 = _dos_getvect(0x10);
    _dos_setvect(0x10, video);
    _dos_setvect(8, timer);
    {
        char *log = argv[3];

        argv[3] = argv[1];
        rc = spawnv(P_WAIT, argv[1], argv + 3);
        argv[3] = log;
    }
    _dos_setvect(8, old8);
    _dos_setvect(0x10, old10);
    if (taken)
        give(taken);
    ok = 1;
    for (i = 0; i < 4; i++)
        if (vec[i] != VECTOR(ints[i]))
            ok = 0;
    r.h.ah = 15;
    int86(0x10, &r, &r);

    f = fopen(argv[3], "w");
    if (!f)
        die("cannot create ", argv[3]);
    for (n = 0; n < tick; n++) {
        if (n && ring[n].sum == ring[n - 1].sum
            && ring[n].spk == ring[n - 1].spk)
            continue;
        num(n, 10, f);
        fputs(" ", f);
        num(ring[n].sum, 16, f);
        fputs(ring[n].spk ? " 1\n" : " 0\n", f);
    }
    for (i = 0; i < nmoves; i++) {
        fputs(moves[i].what == 'm' ? "moves " : "left ", f);
        num(moves[i].tick, 10, f);
        fputs(" ", f);
        num(moves[i].n, 10, f);
        fputs("\n", f);
    }
    fputs("end ", f);
    num(tick, 10, f);
    fputs("\nexit ", f);
    num((unsigned)rc, 10, f);
    fputs("\nmode ", f);
    num(r.h.al, 10, f);
    fputs(ok ? "\nvectors ok\n" : "\nvectors changed\n", f);
    fclose(f);

    f = fopen("TEXT.TXT", "wb");
    if (f) {
        for (i = 0; i < nsaid; i++)
            if (said[i] == 1) {
                fputs("{mode ", f);
                num(said[++i], 10, f);
                fputs("}", f);
            } else {
                fputc(said[i], f);
            }
        fclose(f);
    }
    for (i = 0; i < DUMPS; i++)
        if (dumped[i]) {
            dname[6] = (char)('0' + i);
            f = fopen(dname, "wb");
            for (n = 0; f && n < 16384; n += sizeof buf) {
                int k;

                for (k = 0; k < sizeof buf; k++)
                    buf[k] = dumps[i][n + k];
                fwrite(buf, 1, sizeof buf, f);
            }
            if (f)
                fclose(f);
        }
    return rc < 0 ? 3 : 0;
}
