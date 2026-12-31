# sopwith16: Sopwith (The Author's Edition) for 16-bit DOS (README.md).
#
#   make              build/SOPWITH.EXE
#   make test         the tests (tests/README.md)
#   make dist         build/dist/sopwith16-VERSION-dos.zip, the source,
#                     sopwith16-VERSION-src.tar.gz, and their .sha256
#   make test-dist    make dist, then check the package, that it builds
#                     the same, and run it from C:\GAMES under DOSBox-X
#   make golden       the original SWAUTH.EXE against tests/golden
#   make check-vendor vendor/sopwith against its manifest
#   make clean
#
# The 2003 GPL source is vendored, unmodified, in vendor/sopwith
# (docs/PROVENANCE.md). build/src is its files, with lower case names and
# Unix line ends, and patches/*.patch applied in order; src/ holds
# sopwith16's own modules.
#
# SOPWITH.EXE is a small-model, 8086-only DOS .EXE linked with libc16 and
# no other runtime, with the Open Watcom snapshot libc16 pins; make
# fetches both (scripts/fetch-libc16). Needs make, curl, unzip, xz,
# patch, sha256sum, perl and zip; the tests need dosbox-x.

VERSION     := $(shell cat VERSION)

VENDOR      := vendor/sopwith
SRC         := build/src
OBJ         := build/obj
TEST        := build/test

LIBC16_ROOT ?= build/libc16
LIBC16_DIR  := $(if $(wildcard $(LIBC16_ROOT)/build/stage/VERSION),$(LIBC16_ROOT)/build/stage,$(LIBC16_ROOT))
LIBC16      := $(LIBC16_DIR)/lib/LIBC16.LIB
TOOLS_ENV   := build/tools.env
WATCOM_ENV   = . ./$(TOOLS_ENV) && PATH=$$WATCOM/binl64:$$PATH

# SW.MAK's modules, less _dkio and swmultio, the BMB network, which
# src/swmult.c replaces.
ASM_NAMES   = _ints swcomm _inta swgrph swutil swhist
C_NAMES     = _intc swasynio swmain swmove swinit swauto swdisp swcollsn \
              swplanes swsymbol swend swgames swground swmisc swobject \
              swsound swtitle bmblib
OBJS        = $(ASM_NAMES:%=$(OBJ)/%.obj) $(C_NAMES:%=$(OBJ)/%.obj) \
              $(OBJ)/swmult.obj $(OBJ)/port16.obj

# libc16's consumer flags (its docs/ABI.md), small model.
CFLAGS      = -q -zq -zl -zld -x -ms -0 -s -os -bt=dos -fr -I$(LIBC16_DIR)/include
# The game's C is K&R C of 1984, written for Microsoft C: -ecc makes
# every function cdecl, which its assembler expects and which its calls
# with missing arguments rely on (main alone is declared otherwise, for
# libc16's startup); -j makes char signed. -w0: undeclared functions and
# missing return values are its style.
SW_CFLAGS   = $(CFLAGS) -ecc -j -w0 '-DSOPWITH16_VERSION="$(VERSION)"' -I$(SRC)
AFLAGS      = -q -zq -0 -ms -wx -we
# SW.LNK's stack size.
LDOPTS      = option quiet, nodefaultlibs, stack=4096

all: build/SOPWITH.EXE

build/SOPWITH.EXE build/sopwith.map &: $(OBJS) $(LIBC16) $(TOOLS_ENV)
	$(WATCOM_ENV) && wlink $(LDOPTS), map=build/sopwith.map \
	  format dos name build/SOPWITH.EXE $(OBJS:%=file %) library $(LIBC16)

# mixed.inc, a Microsoft macro file the game includes but does not use,
# is empty.
$(ASM_NAMES:%=$(OBJ)/%.obj): $(OBJ)/%.obj: $(SRC)/.stamp $(TOOLS_ENV)
	@mkdir -p $(OBJ)
	$(WATCOM_ENV) && wasm $(AFLAGS) -dmodel=small -dlang=c -i=$(SRC) -fo=$@ $(SRC)/$*.asm

$(C_NAMES:%=$(OBJ)/%.obj): $(OBJ)/%.obj: $(SRC)/.stamp VERSION $(LIBC16) $(TOOLS_ENV)
	@mkdir -p $(OBJ)
	$(WATCOM_ENV) && wcc $(SW_CFLAGS) -fo=$@ $(SRC)/$*.c

$(OBJ)/swmult.obj: src/swmult.c $(SRC)/.stamp $(LIBC16) $(TOOLS_ENV)
	@mkdir -p $(OBJ)
	$(WATCOM_ENV) && wcc $(SW_CFLAGS) -fo=$@ $<

$(OBJ)/port16.obj: src/port16.asm $(TOOLS_ENV)
	@mkdir -p $(OBJ)
	$(WATCOM_ENV) && wasm $(AFLAGS) -fo=$@ $<

# The patched source tree: upstream's files, renamed to lower case, with
# no CRs and no Ctrl-Z, then the patches, with no fuzz.
PATCHES     = $(sort $(wildcard patches/*.patch))
$(SRC)/.stamp: $(wildcard $(VENDOR)/*) $(PATCHES)
	rm -rf $(SRC) $(SRC).tmp
	mkdir -p $(SRC).tmp
	for f in $(VENDOR)/*; do \
	  tr -d '\r\032' < $$f > $(SRC).tmp/$$(basename $$f | tr A-Z a-z) || exit 1; done
	: > $(SRC).tmp/mixed.inc
	for p in $(PATCHES); do \
	  patch -s -p1 -F0 -d $(SRC).tmp < $$p || exit 1; done
	mv $(SRC).tmp $(SRC)
	touch $@

# The pinned libc16 release. A LIBC16_ROOT given on the command line must
# already be built.
ifeq ($(LIBC16_ROOT),build/libc16)
$(LIBC16): scripts/fetch-libc16
	sh scripts/fetch-libc16 $(LIBC16_ROOT)
endif

# The Open Watcom snapshot libc16 names, as shell assignments.
$(TOOLS_ENV): $(LIBC16)
	mkdir -p build
	watcom=$$(sh $(LIBC16_DIR)/tools/fetch-watcom $(CURDIR)/build/tools) \
	  && printf 'WATCOM=%s\nexport WATCOM\n' "$$watcom" > $@

# tests/dos/play.c, which plays a script and logs the screen.
$(TEST)/PLAY.EXE: tests/dos/play.c tests/dos/video.asm $(LIBC16) $(TOOLS_ENV)
	@mkdir -p $(TEST)
	$(WATCOM_ENV) && wcc $(CFLAGS) -wx -we -fo=$(TEST)/play.obj $<
	$(WATCOM_ENV) && wasm $(AFLAGS) -fo=$(TEST)/video.obj tests/dos/video.asm
	$(WATCOM_ENV) && wlink $(LDOPTS) format dos name $@ \
	  file $(TEST)/play.obj file $(TEST)/video.obj library $(LIBC16)

test: check-8086 build/SOPWITH.EXE $(TEST)/PLAY.EXE
	sh tests/run.sh build/SOPWITH.EXE build/sopwith.map $(TEST)/PLAY.EXE

check-8086: $(OBJS)
	$(WATCOM_ENV) && perl scripts/check-8086 $(OBJS)

golden: $(TEST)/PLAY.EXE
	sh tests/golden.sh $(TEST)/PLAY.EXE

# The DOS package (scripts/dist), checked (tests/check-dist), and built a
# second time to see it is the same bytes.
ZIP          = build/dist/sopwith16-$(VERSION)-dos.zip
SRCTAR       = build/dist/sopwith16-$(VERSION)-src.tar.gz

dist: build/SOPWITH.EXE
	sh scripts/dist build/SOPWITH.EXE $(LIBC16_DIR)

test-dist: dist $(TEST)/PLAY.EXE
	cp $(ZIP) build/first.zip && cp $(SRCTAR) build/first.tar.gz
	sh scripts/dist build/SOPWITH.EXE $(LIBC16_DIR) > /dev/null
	cmp build/first.zip $(ZIP) && rm build/first.zip
	cmp build/first.tar.gz $(SRCTAR) && rm build/first.tar.gz
	sh tests/check-dist build/SOPWITH.EXE $(LIBC16_DIR) $(TEST)/PLAY.EXE

check-vendor:
	sh scripts/check-vendor

clean:
	rm -rf $(SRC) $(OBJ) $(TEST) build/SOPWITH.EXE build/sopwith.map build/dist

.PHONY: all clean check-vendor test check-8086 golden dist test-dist
