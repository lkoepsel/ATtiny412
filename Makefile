##########------------------------------------------------------##########
##########  System-specific Details                             ##########
########## 	are contained in root-level file: env.make          ##########
########## 	edit to change local/board/project parameters       ##########
##########------------------------------------------------------##########
include $(DEPTH)env.make

## Repo-relative paths (not per-developer). Kept here so every machine sees
## the same layout — env.make is for things that genuinely vary by machine.
LIBDIR = $(DEPTH)Library

##########------------------------------------------------------##########
##########                  Program Locations                   ##########
##########------------------------------------------------------##########

CC = avr-gcc
OBJCOPY = avr-objcopy
OBJDUMP = avr-objdump
AVRSIZE = avr-size
AVRDUDE = avrdude
AVRDUDECONF =

##########------------------------------------------------------##########
##########                   Makefile Magic!                    ##########
##########         Summary:                                     ##########
##########             We want a .hex file                      ##########
##########        Compile source files into .elf                ##########
##########        Convert .elf file into .hex                   ##########
##########        You shouldn't need to edit below.             ##########
##########------------------------------------------------------##########

## The name of your project (without the .c)
TARGET = main
## Or name it automatically after the enclosing directory
# TARGET = $(lastword $(subst /, ,$(CURDIR)))

# Sources: assembly code in .S files in the current directory
# (typically a shared assembly source from $(LIBDIR), e.g. serial.S).
ASM_SOURCES = $(wildcard *.S)
CPPFLAGS    = -DF_CPU=$(F_CPU) -DUSB_BAUD=$(USB_BAUD) -I. -I$(LIBDIR)

OBJECTS= $(ASM_SOURCES:.S=.o)
DEPS=$(ASM_SOURCES:.S=.d)

## Compilation options, type man avr-gcc if you're curious.
LDFLAGS = -nostartfiles -nostdlib
DEVICEINFO_CRT := $(shell $(CC) -mmcu=$(MCU) -print-file-name=crt$(MCU).o)


## A modern avr-gcc/avr-libc (>= ~14) ships the AVR-Dx device specs, io
## headers, and libs, so -mmcu=$(MCU) is all that's needed. (Older toolchains
## that don't know these parts would require an in-repo DFP; not supported.)
TARGET_ARCH = -mmcu=$(MCU)

## Assemble .S files (uppercase S runs the C preprocessor first).
## -MMD -MP generate per-object header dependencies (was Makefile.asm).
%.o: %.S Makefile
	$(CC) $(CPPFLAGS) $(TARGET_ARCH) -g -Wa,--gdwarf-2 -MMD -MP -c -o $@ $<

## For freestanding builds, extract the device-info note from the device's crt
## and link it in (so the ELF advertises its device for objdump/size/debuggers).
## Done inside this recipe rather than as a separate prerequisite, so GNU Make
## 4.4 doesn't classify the generated object as an intermediate and delete it
## mid-build. The note isn't loadable, so the flashed .hex is unchanged.
$(TARGET).elf: $(OBJECTS)
	$(OBJCOPY) -j .note.gnu.avr.deviceinfo $(DEVICEINFO_CRT) deviceinfo.o
	$(CC) $(LDFLAGS) $(TARGET_ARCH) $(OBJECTS) deviceinfo.o $(LDLIBS) -o $@

%.hex: %.elf
	 $(OBJCOPY) -j .text -j .data -O ihex $< $@

%.eeprom: %.elf
	$(OBJCOPY) -j .eeprom --change-section-lma .eeprom=0 -O ihex $< $@

%.lst: %.elf
	$(OBJDUMP) -S $< > $@

## Auto-generated header dependencies for .S files (from -MMD -MP). Leading
## dash stays silent before the .d files exist on a first build.
-include $(DEPS)

## These targets don't have files named after them
.PHONY: all disassemble disasm eeprom size clean clean_all build_all squeaky_clean flash fuses

.PHONY: functions
functions: main.elf
	@avr-readelf --debug-dump=info $< | awk ' \
	    /DW_TAG_subprogram/  { f = 1 } \
	    f && /DW_AT_name/    { n = $$NF } \
	    f && /DW_AT_low_pc/  { lo = $$NF } \
	    f && /DW_AT_high_pc/ { printf "%8s %8s  %s\n", lo, $$NF, n; f = 0 }' \
	    | LC_ALL=C sort

complete: clean_all compile size

compile: $(TARGET).hex

env:
	@echo "MCU:"  $(MCU)
	@echo "SERIAL:"  $(SERIAL)
	@echo "F_CPU:" $(F_CPU)
	@echo "USB_BAUD:"  $(USB_BAUD)
	@echo "LIB_DIR:"  $(LIBDIR)
	@echo "PROGRAMMER_TYPE:"  $(PROGRAMMER_TYPE)
	@echo "PROGRAMMER_ARGS:"  $(PROGRAMMER_ARGS)
	@echo
	@echo "Source files:"   $(ASM_SOURCES)
	@echo

help:
	@echo "make compile - compile only (Arduino verify)"
	@echo "make flash - show program size and flash to board (Arduino upload)"
	@echo "make clean - delete all non-source files in folder"
	@echo "make clean_all - delete all non-source files including in Library"
	@echo "make clean_examples - delete all non-source example files"
	@echo "make build_all - build every examples/ folder and report failures"
	@echo "make complete - delete all .o files in folder & Library then compile, for complete rebuild/upload"
	@echo "make verbose - make flash with more programming information for debugging upload"
	@echo "make env - print active env.make variables"
	@echo "make functions - print functions found in file main.S"
	@echo "make size - print size information of elf file"
	@echo "make help - print this message"

# Optionally create listing file from .elf
# This creates approximate assembly-language equivalent of your code.
# Useful for debugging time-sensitive bits,
# or making sure the compiler does what you want.
disassemble: $(TARGET).lst

disasm: disassemble

# Optionally show how big the resulting program is.
## Both link models now carry the .note.gnu.avr.deviceinfo section (runtime from
## the crt, freestanding from the note extracted above), so objdump's mem-usage
## report knows the device and prints "% Full". (The old freestanding path,
## avr-size -C --mcu, has no AVR-Dx parts in its device table -> "Unknown".)
size:  $(TARGET).elf
	$(OBJDUMP) -Pmem-usage $(TARGET).elf
clean:
	rm -f $(TARGET).elf $(TARGET).hex $(TARGET).obj \
	$(TARGET).o $(TARGET).d $(TARGET).eep $(TARGET).lst \
	$(TARGET).lss $(TARGET).sym $(TARGET).map $(TARGET)~ \
	$(TARGET).eeprom *.o *.d cppcheck.txt $(DEPS)

clean_all:
	rm -f *.elf *.hex *.obj *.o *.d *.eep *.lst *.lss *.sym *.map *~ *.eeprom core $(LIBDIR)/*.o

## Run clean in every example folder under examples/
clean_examples:
	@for d in $(DEPTH)examples/*/; do \
		if [ -f "$$d"Makefile ] || [ -f "$$d"makefile ]; then \
			$(MAKE) --no-print-directory -C "$$d" clean; \
		else \
			echo "skipping $$d (no makefile)"; \
		fi; \
	done

## Build (clean + compile) every example under examples/ and report failures.
## Catches breakage across the whole tree — C, C+asm, and freestanding asm.
build_all:
	@fail=""; \
	for d in $(DEPTH)examples/*/; do \
		[ -f "$$d"Makefile ] || { echo "skip : $$d (no makefile)"; continue; }; \
		if $(MAKE) --no-print-directory -C "$$d" complete >/dev/null 2>&1; then \
			echo "ok   : $$d"; \
		else \
			echo "FAIL : $$d"; fail="$$fail $$d"; \
		fi; \
	done; \
	if [ -n "$$fail" ]; then echo "FAILED:$$fail"; exit 1; else echo "all examples built"; fi

##########------------------------------------------------------##########
##########              Programmer-specific details             ##########
##########           Flashing code to AVR using avrdude         ##########
##########------------------------------------------------------##########

flash: $(TARGET).hex $(TARGET).lst size
	@echo "use make verbose to see complete programming information"
	$(AVRDUDE) -q -q $(AVRDUDECONF) -c $(PROGRAMMER_TYPE) -p $(MCU) $(PROGRAMMER_ARGS) -U flash:w:$<

verbose: $(TARGET).hex $(TARGET).lst size
	$(AVRDUDE) -v -v $(AVRDUDECONF) -c $(PROGRAMMER_TYPE) -p $(MCU) $(PROGRAMMER_ARGS) -U flash:w:$<

## An alias
program: flash

flash_eeprom: $(TARGET).eeprom
	$(AVRDUDE) $(AVRDUDECONF) -c $(PROGRAMMER_TYPE) -p $(MCU) $(PROGRAMMER_ARGS) -U eeprom:w:$<

avrdude_terminal:
	$(AVRDUDE) -c $(PROGRAMMER_TYPE) -p $(MCU) $(PROGRAMMER_ARGS) -nt

##########------------------------------------------------------##########
##########       Fuse settings and suitable defaults            ##########
##########------------------------------------------------------##########

## Mega 48, 88, 168, 328 default values
LFUSE = 0x62
HFUSE = 0xdf
EFUSE = 0x00

## Generic
FUSE_STRING = -U lfuse:w:$(LFUSE):m -U hfuse:w:$(HFUSE):m -U efuse:w:$(EFUSE):m

fuses:
	$(AVRDUDE) -c $(PROGRAMMER_TYPE) -p $(MCU) \
	           $(PROGRAMMER_ARGS) $(FUSE_STRING)
show_fuses:
	$(AVRDUDE) -c $(PROGRAMMER_TYPE) -p $(MCU) $(PROGRAMMER_ARGS) -nv

## Called with no extra definitions, sets to defaults
set_default_fuses:  FUSE_STRING = -U lfuse:w:$(LFUSE):m -U hfuse:w:$(HFUSE):m -U efuse:w:$(EFUSE):m
set_default_fuses:  fuses

## Set the fuse byte for full-speed mode
## Note: can also be set in firmware for modern chips
set_fast_fuse: LFUSE = 0xE2
set_fast_fuse: FUSE_STRING = -U lfuse:w:$(LFUSE):m
set_fast_fuse: fuses

## Set the EESAVE fuse byte to preserve EEPROM across flashes
set_eeprom_save_fuse: HFUSE = 0xD7
set_eeprom_save_fuse: FUSE_STRING = -U hfuse:w:$(HFUSE):m
set_eeprom_save_fuse: fuses

## Clear the EESAVE fuse byte
clear_eeprom_save_fuse: FUSE_STRING = -U hfuse:w:$(HFUSE):m
clear_eeprom_save_fuse: fuses
