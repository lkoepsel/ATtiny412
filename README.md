# Developing for the ATtiny412 Using Assembly Language 

## ATtiny412 pinout (part used: ATTINY412-SSF)

```
                   ATtiny412
                 ┌───────────┐
         VDD ──1─┤           ├─8── GND
     PA6/TxD ──2─┤           ├─7── PA3/SCK/EXTCLK
     PA7/RxD ──3─┤           ├─6── PA0/UPDI/RESET
PA1/MOSI/SDA ──4─┤           ├─5── PA2/MISO/SCL
                 └───────────┘
```

Pin numbers and functions are from the SOIC-8 multiplexing table in the datasheet (DS40002287A-page 18).

## Wiring Diagrams and Tables

```
                           ATtiny412
                         ┌───────────┐
  +3.3 V / probe VTG ──1─┤ VDD   GND ├─8── GND (adapter, cable black, probe)
    cable white (RX) ──2─┤ PA6   PA3 ├─7── spare
    cable green (TX) ──3─┤ PA7   PA0 ├─6── probe UPDI
               spare ──4─┤ PA1   PA2 ├─5── spare
                         └───────────┘

  C1 100 nF between pin 1 and pin 8, close to the chip
  Cable red (5 V): not connected
```

### Debugging Connections

| Signal | ATtiny412 pin | Snap | Atmel-ICE AVR port |
|---|---|---|---|
| VTG | 1 (VDD) | 2 | 4 |
| UPDI | 6 (PA0) | 4 | 3 |
| GND | 8 | 3 | 2 |

### ATtiny13A Connections for ATMEL-ICE Connector

```
                ISP Header (2x3)
              +-------+-------+
UPDI/BLUE --| 1  ●     ●  2 |--- VTG/RED
            |         |       |
       N/C -| 3    ●     ●  4 |--- N/C
            |         |       |
        N/C --| 5  ●     ●  6 |--- GND/BLACK
              +-------+-------+
                  |||||||
                  ||||||+-- Pin 6: GND
                  |||||+--- Pin 5: N/C
                  ||||+---- Pin 4: N/C
                  |||+----- Pin 3: N/C
                  ||+------ Pin 2: VTG (+3.3V)
                  |+------- Pin 1: UPDI Data
                  +-------- Notch/Key (orientation)
```


### Serial Connections

[Adafruit USB to TTL Serial Cable](https://www.adafruit.com/product/954?gad_source=1)

| Signal | ATtiny412 pin | USB/Serial |
|---|---|---|
| TxD | 2 (PA6) | white (Rx) |
| RxD | 3 (PA7) | green (TX) |
| GND | 8 (GND) | black (GND) |

### Spares

| Signal | ATtiny412 pin | Description |
|---|---|---|
| PA1 | 4  | Spare |
| PA2 | 5  | Spare |
| PA3 | 7 | Spare |

## Introduction
This repository provides examples in [*AVR assembly language*](https://ww1.microchip.com/downloads/en/DeviceDoc/AVR-Instruction-Set-Manual-DS40002198A.pdf) for the Microchip **ATtiny412**. Programs are in the folder [*examples*](./examples). Each subfolder is an *assembly language* example, with a *main.S* file. The `Makefile` builds an executable with standard *make* targets (`make`, `make flash`, `make size`, …). The ATtiny412 is a bare **SOIC** chip which will require an external debugger such as the  [*Atmel-ICE*](https://www.microchip.com/en-us/development-tool/atatmel-ice) or [*Microchip SNAP*](https://www.microchip.com/en-us/development-tool/pg164100).

## Overview of Steps to Use
1. Install the AVR toolchain which consists of *avr-gcc*, *avr-gdb*, and *avrdude* as well as *make* and *git*. A **great** method is to use a [Raspberry Pi as your development platform](./docs/RPi_build.md). If you wish to use *Windows* or *macOS*, the installation is more complicated, however it is possible. *macOS* instructions are below. Out-dated, however, still valuable instructions for *Windows* are [here](https://www.wellys.com/posts/avr_c_windows/).
2. Clone this repository.
3. Open the *ATtiny412* folder and copy the *env.dev* file to *env.make* file. Modify the parameters based on your programming board and system (*see below*).
4. Navigate to *examples/blink* in your CLI and run:
  * *make* to compile, link and create an executable file
  * *make flash* to upload executable file to your board.
5. Look at the other examples to better understand how to use the code.
6. Debugging assembly code without a debugger is difficult, I recommend using **PyAvrOCD**. *See **Debugging Setup** below.*

## Local Documentation (in [documentation](./documentation))

### ATtiny412 
* [ATtiny412 Datasheet](./documentation/ATtiny212-214-412-414-416-DataSheet-DS40002287A.pdf)
* [AVR Instruction Set](./documentation/AVR-InstructionSet-Manual-DS40002198.pdf)
* [AVR C Library User Manual](./documentation/avr-libc-user-manual-2.3.0.pdf)

### Compilers, Debuggers
* [GNU gcc User Manual (C Compiler)](./documentation/gcc_15.pdf)
* [GNU gdb User Manual (Debugger)](./documentation/gdb_17.0.50.20250617-git.pdf)
* [GNU as User Manual (Assembler)](./documentation/gnu_as.pdf)

### Chip Programming
* [avrdude - AVR Downloader Uploader](./documentation/avrdude.pdf)
* [Atmel ICE User Guide](./documentation/Atmel-ICE_UserGuide.pdf)
* [Microchip SNAP User Guide](./documentation/SNAPUsersGuide.pdf)

### Tutorials
* [Beginners Introduction to the Assembly Language of AVR Microprocessors](./documentation/BeginnersIntroductiontotheAssemblyLanguageofAVRMicroprocessors)
* [Microcontrollers for Beginners](./documentation/Microcontrollers_for_Beginners.pdf)
* [AVR Assembler by example](./documentation/AVRAssemblerbyexample.pdf)
* [AVR Inline Assembly](./documentation/arduinoinlineassembly.pdf)

### Application Notes
* [AVR Accessing the EEPROM](./AVR100_doc0932.pdf)

## Online Documentation

* [*C* (ANSI C99) AVR-LibC](https://github.com/avrdudes/avr-libc)
* [GDB Online Manual](https://sourceware.org/gdb/current/onlinedocs/gdb.html/index.html#Top) 
* [PyAvrOCD Documentation](https://pyavrocd.io)

## Local Detailed Documentation ( in [docs](./docs/))

Explanations of various aspects of using the AVR/ATtiny family of microcontrollers. Some of it AI generated to provide additional guidance. 

### Table of Contents

#### [asm group codes](./docs/asm-group-codes.md)
A description as to why *assembly* code register references differ from *C* and how to deal with it.

#### [ATtiny412: Circuit Diagrams](./docs/ATtiny412_Circuit_Diagrams.md)
Circuit diagrams and explanations for attaching debugger and serial cable.

#### [ATtiny412 vs ATtiny13A](./docs/ATtiny412_vs_ATtiny13A.md)
A comparison of the ATtiny412 and the ATtiny13A, as the latter is similar in programming and debugging. [Repo](https://github.com/lkoepsel/ATtiny)

#### [ATtiny412: AVR64DD32 Software Migration](./docs/ATtiny412_AVR64DD32_Software_Migration.md)
A comparison of the ATtiny412 and the AVR64DD32, as the latter is similar in instruction set and was used the create SMC. [Repo](https://github.com/lkoepsel/AVR64DD32)

#### [bit set](./docs/bit_set.md)
A gentle reminder as to how to set bits dynamically in assembly code as well as enhancements in the new ATtiny family.

#### [Changing the Clock Frequency](./docs/ChangingClockFrequency.md)
Instructions as to how to change the clock frequency in software.

#### [Writing Definitions](./docs/definitions.md)
How to write definitions in assembly language, given the *make* process uses the *C* preprocessor. 

#### [GDB Dashboard](./docs/gdb-dashboard.md)
Headless terminal debugging (written for the AVR64DD32, however germaine to ATtiny412) with *gdb-dashboard* +  *PyAvrOCD* — the SSH/Raspberry-Pi. Curated AVR register view, centered disassembly, auto-connect. Config files in [`docs/dashboard/`](./docs/dashboard).

#### [ATtiny412 Header file](./docs/iotn412.md)
Contains all of the symbolic names for registers on the ATtiny412, very important for debugging. 

#### [Vector Table](./docs/vector_table.md)
As the ATtiny412 is using an 8-pin SOIC chip, there is only one port. The vector table shows 3 port vector addresses. How to deal with it.

#### [VS Code AVR Setup](./docs/VSCodeAVRSetup.md)
This page contains the files needed to be more efficient with VS Code. Install them in the .vscode folder. **They are not tracked by git.**

## Debugging Setup

### Atmel-ICE

Atmel-ICE works well, no resistor issues. Used Adafruit 6-pin adapter for connecting and used the connections above for the Atmel-ICE.

Command required:
```
pyavrocd --device attiny412 --tool atmelice
```

### MPLAB SNAP 
MPLAB SNAP will program an ATtiny412 over UPDI. Avrdude supports it as `snap_updi` ([MPLAB Snap User's Guide](https://ww1.microchip.com/downloads/en/DeviceDoc/50002787C.pdf); [avrdude manual](https://avrdudes.github.io/avrdude/8.3/avrdude.pdf)).

## Limitations to check

- **Reset/GPIO on PA0:** The ATtiny412 shares PA0 between RESET and UPDI. If your code (or fuses) turns PA0 into a GPIO or RESET pin, UPDI stops responding. Recovering it requires a high-voltage pulse, and the SNAP cannot generate one ([MPLAB Snap User's Guide](https://ww1.microchip.com/downloads/aemDocuments/documents/DEV/ProductDocuments/UserGuides/MPLAB-Snap-In-Circuit-Debugger-User-Guide-50002787.pdf)). Use a new chip or a different programmer to recover it.
- **Pull-up resistor:** UPDI needs its line held high when idle. Some SNAP boards need an external pull-up (about 1 kΩ to 10 kΩ from VDD to the UPDI line). On some boards, Microchip's ETN #36 says to remove the 4.7 kΩ pull-down, R48 ([ETN #36](https://ww1.microchip.com/downloads/en/DeviceDoc/ETN36_MPLAB%20Snap%20AVR%20Interface%20Modification.pdf)). The SNAP's PGD pin is the UPDI data line, so connect PGD to PA0, plus VDD and GND.

### Fish shell commands to confirm chip is programmable

```fish
# interactive terminal to check out chip (see commands below)
avrdude -p t412 -P usb -c snap_updi -t

# Read the chip signature first to confirm the connection:
avrdude -c snap_updi -P usb -p t412 -n

# program the chip, with avrdude and the SNAP
avrdude -c snap_updi -P usb -p t412 -U flash:w:main.hex:i
```

Interactive commands:
* *?* for help
* *part* for confirming chip
* *parms* for showing target voltage
* *q* to quit

**If the signature check fails, check the pull-up resistor and wiring first.**

### Make Commands

* `complete`: Cleans out all .o files and recompiles
* `size`: Shows the size of program and memory
* `flash`: Uploads program to *ATtiny412*
* `help`: View all **make** commands

## *pyavrocd* and *gdb-dashboard* terminal-based approach

While `make flash` will write code to the *ATtiny412*, chances are you are going to need to debug the code. The method I use is [*pyavrocd*](https://pyavrocd.io) along with [*gdb-dashboard*](https://github.com/cyrus-and/gdb-dashboard).

See [gdb-dashboard](./docs/gdb-dashboard.md) for detailed instructions to setup. 

This provides the ability to customize each debugging window to the programming problem at hand, quite valuable. For simple programs, the debugging information can be 2 or 3 registers, while programs which use the stack, RAM and many registers can have a specific window showing these aspects. To perform in this manner, a *gdb-server* is required. Use [**PyAvrOCD**](https://pyavrocd.io/). The server provides the necessary connection to the board, for [**gdb-dashboard**](./docs/gdb-dashboard.md).

* **Headless Rasperry Pi** - This setup works well using  *SSH* to connect to the *RPi*, *VS Code Remote* to edit code and *avr-gdb/pyavrocd* to load code.

* **macOS** - This is my setup, and I use *Sublime Text* to edit the code, **PyAvrOCD** as the *GDB server* along with *avr-gdb*/*gdb-dashboard*. See [macOS: PyAvrOCD and avr-gdb](#3-macos-debugging-with-pyavrocd-and-avr-gdb). (*This approach probably works with Windows as well, I haven't tested it.*)


This terminal-based approach of *gdb-dashboard* is powerful, as it is customizable to the specific registers being used. Very nice output, for example:
```
─── Output/messages ──────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
^C
Program received signal SIGINT, Interrupt.
0x0000001a in reset_handler () at main.S:28
28          delay_16   0                    ; @0 delay maximum, 65536 ticks
─── Source ───────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
 16  __vectors:
 17      jmp     reset_handler           ; vector 0  RESET
 18
 19  .section .text
 20
 21  .type   reset_handler, @function
 22  reset_handler:                      ; serves as main_setup
 23      sbi     VPF_DIR, LED            ; set PF5 as output
 24
 25  main_loop:
 26      sbi     VPF_IN, LED             ; toggle PF5
 27      delay_16   0                    ; @0 delay maximum, 65536 ticks
 28      delay_16   0                    ; @0 delay maximum, 65536 ticks
 29      rjmp    main_loop
 30  .size   reset_handler, .-reset_handler
 31
 32  .section .data
 33  .section .bss
─── Assembly ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
 0x00000010   brne      .-6             ;  0xc <reset_handler+8>
 0x00000012   ldi       r18, 0x00       ; 0
 0x00000014   ldi       r19, 0x00       ; 0
 0x00000016   subi      r18, 0x01       ; 1
 0x00000018   sbci      r19, 0x00       ; 0
 0x0000001a   brne      .-6             ;  0x16 <reset_handler+18>
 0x0000001c   rjmp      .-24            ;  0x6 <reset_handler+2>
─── AVR Registers ────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
r18=0xA0  r19=0x5C
SREG = 0x00  [ i t h s v n z c ]
SP   = 0x7FFF
PC   = 0x001A
─── AVR Peripherals ──────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
VPORTF.DIR @0x0014 = 0x20
VPORTF.OUT @0x0015 = 0x00
VPORTF.IN  @0x0016 = 0x81
──────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
```

### macOS: Debugging with *PyAvrOCD* and *avr-gdb*

Use [**PyAvrOCD**](https://pyavrocd.io/), a cross-platform AVR GDB server (MIT,
Python) that speaks *debugWIRE*, *JTAG* and *UPDI*. It supports the Nano's
on-board **nEDBG** and the **Atmel-ICE**, so both of this repo's `env.make`
configurations work. The front end is unchanged: the same *avr-gdb* and the same
*gdb-dashboard* setup from [docs/gdb-dashboard.md](./docs/gdb-dashboard.md).

**Install** (tested on macOS 26.6, Apple Silicon):

```bash
uv tool install pyavrocd                              # the GDB server
brew tap osx-cross/avr
brew trust osx-cross/avr                           # Homebrew gates third-party taps
brew install avr-gdb                               # GDB 17.2, WITH Python support
```

To upgrade
```bash
uv tool upgrade pyavrocd
```

> ⚠️ **avr-gdb must have Python support.** *gdb-dashboard* is a Python script,
> and so are the `AvrRegs` / `AvrPeripheral` / `AvrSram` modules. PyAvrOCD ships
> prebuilt macOS `avr-gdb` binaries, but they are built **without** Python
> (`Python scripting is not supported in this copy of GDB`) — the dashboard will
> not run on them. The `osx-cross/avr` tap's build does have it.

> Installing `avr-gdb` from the tap does **not** install *avr-gcc*: the formula
> declares `avr-gcc@15` as a `=> :test` dependency, so a hand-built toolchain in
> `/usr/local/avr` is left untouched.

**Use** — two terminals:

```bash
# terminal 1 -- the GDB server (default port 2000)
pyavrocd --device attiny412 --tool atmelice
# terminal 2 -- the debugger (auto-connects, flashes, halts at the reset vector)
cd examples/blink && avr-gdb
```

For a bare **AVR64DD28** with an *Atmel-ICE*, swap the tool: `-t atmelice`.

> **C-only caveat:** *avr-gcc 15.1* emits buggy debug information for **local
> variables** (see PyAvrOCD's *Limitations* page). The `osx-cross/avr` tap ships
> *15.2.0*, which is the documented remedy. Assembly examples are unaffected —
> they have no C locals.

## Typical gdb commands
Assuming you have setup ~/.gdbinit from above, once gdb has started, there will be six windows (*top to bottom*):
1. Output/messages - line stopped or error messages
2. Source listing with line to execute in green
3. Assembly code, with actual instructions (dissassmbled macros, etc)
4. Registers, must be specified in the avr_dashboard.py file in the current folder
5. SRAM, must be specified in the avr_dashboard.py file in the current folder
6. Command window, *see below*

At this point, the program has been loaded into the *ATtiny412* and it is ready to run:

* `c` to run
* *Ctrl-c* to stop, once running
* `mon reset` to reset PC to *0x0000*
* or shortcut `mrc` to reset PC and run
* `br lineno` to set a *breakpoint* on a line number

* `mon ior *` to list ALL registers
* `mon ior porta*` to show contents of *PORTA*
* `mon ior porta.dir 0x80` to set dir register to 128, bit 7 to output

* Edit your program and save it
* `cll` to compile, link and load the program

### PyAvrOCD and using register commands

To get register names [docs/iotn412.md](./docs/iotn412.md)

To query specific registers dynamically in *avr-gdb*, use the PyAvrOCD `monitor` command. You might need to use the "\*" wildcard. See below for examples:


#### Example: Setting Pins
```bash
# to get all port names
mon ior *

# use wildcard to query port names
>>> mon ior portf*
PORTF.DIR (@0x8004A0, 8-bits) = 0x20, 0b100000, 32 (Data Direction)
PORTF.DIRCLR (@0x8004A2, 8-bits) = 0x20, 0b100000, 32 (Data Direction Clear)
PORTF.DIRSET (@0x8004A1, 8-bits) = 0x20, 0b100000, 32 (Data Direction Set)
PORTF.DIRTGL (@0x8004A3, 8-bits) = 0x20, 0b100000, 32 (Data Direction Toggle)
PORTF.IN (@0x8004A8, 8-bits) = 0xBF, 0b10111111, 191 (Input Value)
PORTF.INTFLAGS (@0x8004A9, 8-bits) = 0x0, 0b0, 0 (Interrupt Flags)
PORTF.OUT (@0x8004A4, 8-bits) = 0x20, 0b100000, 32 (Output Value)
PORTF.OUTCLR (@0x8004A6, 8-bits) = 0x20, 0b100000, 32 (Output Value Clear)
PORTF.OUTSET (@0x8004A5, 8-bits) = 0x20, 0b100000, 32 (Output Value Set)
PORTF.OUTTGL (@0x8004A7, 8-bits) = 0x20, 0b100000, 32 (Output Value Toggle)
PORTF.PIN0CTRL (@0x8004B0, 8-bits) = 0x0, 0b0, 0 (Pin 0 Control)
PORTF.PIN1CTRL (@0x8004B1, 8-bits) = 0x0, 0b0, 0 (Pin 1 Control)
PORTF.PIN2CTRL (@0x8004B2, 8-bits) = 0x0, 0b0, 0 (Pin 2 Control)
PORTF.PIN3CTRL (@0x8004B3, 8-bits) = 0x0, 0b0, 0 (Pin 3 Control)
PORTF.PIN4CTRL (@0x8004B4, 8-bits) = 0x0, 0b0, 0 (Pin 4 Control)
PORTF.PIN5CTRL (@0x8004B5, 8-bits) = 0x0, 0b0, 0 (Pin 5 Control)
PORTF.PIN6CTRL (@0x8004B6, 8-bits) = 0x0, 0b0, 0 (Pin 6 Control)
PORTF.PIN7CTRL (@0x8004B7, 8-bits) = 0x0, 0b0, 0 (Pin 7 Control)
PORTF.PINCONFIG (@0x8004AB, 8-bits) = 0x0, 0b0, 0 (Pin Control Config)
PORTF.PINCTRLCLR (@0x8004AE, 8-bits) = 0x0, 0b0, 0 (Pin Control Clear)
PORTF.PINCTRLSET (@0x8004AD, 8-bits) = 0x0, 0b0, 0 (Pin Control Set)
PORTF.PINCTRLUPD (@0x8004AC, 8-bits) = 0x0, 0b0, 0 (Pin Control Update)
PORTF.PORTCTRL (@0x8004AA, 8-bits) = 0x0, 0b0, 0 (Port Control)

# check portf output (LED off)
>>> mon ior portf.out 0x20
PORTF.OUT = 32 (old value was: 32)

# check portf output (LED on)
>>> mon ior portf.out 0x00
PORTF.OUT = 0 (old value was: 32)

# write to control register to invert 
>>> mon ior portf.pin5ctrl 0x80
PORTF.PIN5CTRL = 128 (old value was: 0)

# check portf output (LED on)
>>> mon ior portf.out 0x20
PORTF.OUT = 32 (old value was: 0)
```

### avr-gdb commands

### avr-gdb commands (Assembly Language)

> Reference for debugging AVR `.S` assembly on the ATtiny412. In assembly there are no source
> lines-by-statement, typed variables, or C stack frames, so the
> line/variable/function commands are replaced by their instruction-,
> address-, and memory-level equivalents. Build with `-g` so avr-gdb can
> associate your `.S` labels and lines.

#### Basic Control Commands
- ```continue``` or ```c``` - Continue execution after a breakpoint
- ```stepi``` or ```si``` - Execute one machine instruction, stepping INTO calls  *(replaces ```step```)*
- ```nexti``` or ```ni``` - Execute one machine instruction, stepping OVER ```rcall```/```call```  *(replaces ```next```)*
- ```si 5``` / ```ni 5``` - Step 5 instructions at once
- ```finish``` - Run until the current subroutine returns (```ret```/```reti```)
- ```until *address``` - Run until a specific address (e.g. exit a loop without single-stepping)

#### Breakpoint Commands
- ```break *main``` or ```b *main``` - Set breakpoint at label ```main``` (note the ```*``` - break on ADDRESS, not line)
- ```break *0x0``` - Set breakpoint at the reset vector (address 0)
- ```break *update``` - Break at a label in your ```.S``` file
- ```break *update+6``` - Break at a byte offset into a label (land mid-routine)
- ```tbreak *update``` - One-shot temporary breakpoint (auto-deletes after firing)
- ```info breakpoints``` or ```i b``` - List all breakpoints
- ```delete 1``` - Delete breakpoint number 1
- ```disable 2``` - Temporarily disable breakpoint 2
- ```enable 2``` - Re-enable breakpoint 2

#### Register Inspection  *(replaces C variable inspection)*
- ```info registers``` or ```i r``` - Display all registers (r0-r31, SREG, SP, PC)
- ```print $r24``` or ```p $r24``` - Print a single register
- ```print/x $r24``` - Print register in hexadecimal
- ```print/t $r24``` - Print register in binary (handy for watching a ```(1 << pin)``` mask build)
- ```print $pc``` / ```print $sp``` - Program counter / stack pointer
- ```print/t $sreg``` - Show SREG flag bits (I-T-H-S-V-N-Z-C) - read after ```cp```/```cpc``` to reason about ```breq```/```brlo```
- ```display/x $r24``` - Auto-show a register at each stop
- ```undisplay 1``` - Remove automatic display number 1

#### Memory Inspection  *(replaces typed-variable access)*
- ```x/16xb &flashers``` - Examine 16 bytes in hex - dump a task block from SRAM
- ```x/3xh &flashers+2``` - Examine 3 words (word fields read with correct byte order)
- ```x/1xb &flashers+ELAPSED``` - Read a field by its ```.set``` offset symbol
- ```x/8xb $sp``` - Inspect the stack (verify ```push```/```pop``` pairs)
- ```x/5i $pc``` - Disassemble the next 5 instructions from the program counter
- Note: SRAM symbols carry the ```0x800000``` ELF offset. ```&label``` handles
  this automatically; raw numeric addresses do not (SRAM ```0x2800``` is
  ```0x802800``` to gdb).

#### Watchpoint Commands
- ```watch *(char*)0x802800``` - Break when an SRAM byte changes (e.g. a task's ```state```)
- ```watch *(char*)(&flashers+STATE)``` - Watch a field via its offset symbol
- ```rwatch *(char*)0x802800``` - Break on READ access
- ```awatch *(char*)0x802800``` - Break on ANY access (read or write)
- ```info watchpoints``` - List all watchpoints

### Stack and Memory Commands
- ```x/2xb $sp``` - Read the return address / saved regs off the stack directly (more reliable than ```bt``` in bare-metal ```.S```)
- ```backtrace``` or ```bt``` - Show call stack *(shallow/unreliable without ```.cfi``` directives - hand-rolled ```.S``` has no frame info)*
- ```x/10xb 0x800060``` - Examine 10 bytes in hex starting at SRAM 0x60
- ```x/5i $pc``` - Display 5 instructions starting at the program counter

### Program Flow
- ```disassemble``` or ```disas``` - Disassemble the current region
- ```disas update``` - Disassemble a named routine
- ```disas /r``` - Disassemble AND show raw opcode bytes
- ```disas /s``` - Interleave ```.S``` source lines with disassembly (needs ```-g```) - closest thing to ```list```
- ```x/10i $pc``` - Disassemble 10 instructions ahead
- ```stepi``` or ```si``` - Execute one machine instruction
- ```nexti``` or ```ni``` - Execute one instruction (skip calls)

### Miscellaneous
- ```set $r24 = 0x05``` - Change a register value live  *(replaces ```set var```)*
- ```set {char}0x802800 = 0x01``` - Write a byte directly into SRAM
- ```info all-registers``` - Registers including peripheral/IO where exposed
- ```help command``` - Get help for a specific command
- ```quit``` or ```q``` - Exit gdb

---

### C-to-assembly command map (quick reference)

| C-oriented command      | Assembly equivalent            | Why it changes                                  |
|-------------------------|--------------------------------|-------------------------------------------------|
| ```step``` / ```s```    | ```stepi``` / ```si```         | No source statements; step by instruction       |
| ```next``` / ```n```    | ```nexti``` / ```ni```         | Step over ```rcall```/```call``` at instr level |
| ```break main```        | ```break *main```              | Break on address, not line/function             |
| ```break 25```          | ```break *label``` / ```*addr```| No line-to-statement mapping                    |
| ```print variable```    | ```print $r24``` / ```x/ …```  | No typed symbols; use registers/memory          |
| ```info locals```       | ```info registers``` + ```x``` | No DWARF locals in hand-rolled ```.S```         |
| ```watch variable```    | ```watch *(char*)&sym```       | Watch an address, not a typed name              |
| ```list``` / ```l```    | ```disas /s``` / ```x/Ni $pc```| No source list; disassemble instead             |
| ```set var x = 5```     | ```set $r24 = 5```             | Set a register, not a variable                  |
| ```backtrace``` / ```bt```| ```x/2xb $sp``` (+ ```finish```)| No frame info without ```.cfi```               |

### Commands that work UNCHANGED in assembly
```continue```/```c```, ```finish```, ```info breakpoints```/```i b```,
```delete```, ```disable```, ```enable```, ```info registers```/```i r```,
```display```, ```undisplay```, ```info watchpoints```, ```x/…```,
```disassemble```, ```stepi```/```si```, ```nexti```/```ni```,
```help```, ```quit```/```q```.

## tio setup

For the ATtiny412 using hexadecimal data, use `tio cnh`, to see ASCII data, use `tio cna`

**You will need to save the contents below** in your home folder as `.tioconfig`
```
# default is for AVR_C Uno-type boards
[default]
baudrate = 250000
databits = 8
parity = none
stopbits = 1
local-echo = false
color = 11

[acm]
device = /dev/ttyACM0
color = 12

[usb]
device = /dev/ttyUSB0
color = 15

[usb-devices]
pattern = ^usb([0-9]*)
device = /dev/ttyUSB%m1
color = 14

# ATtiny412 boards/circuits, hex output
[cnh]
device = /dev/ttyACM0
output-mode = hex
baudrate = 9600

# ATtiny412 boards/circuits, ascii output
[cna]
device = /dev/ttyACM0
baudrate = 9600
```

You might have to use `tio -l` to list the serial ports. For example, in *macOS*, I got the following:

```bash
~/Development/AVR64DD/examples/echo (main) $ tio -l
Device                           TID     Uptime [s] Driver           Description
-------------------------------- ---- ------------- ---------------- --------------------------
/dev/cu.debug-console                    681117.174
/dev/tty.debug-console                   681117.174
...
/dev/cu.usbmodem21202                      4784.174
/dev/tty.usbmodem21202                      277.759


Configuration profiles (/Users/lkoepsel/.tioconfig)
--------------------------------------------------------------------------------
acm                 usb                 usb-devices         cnh
cna
```

Therefore, I need to change the two lines above for *cnh* and *cna* to:
```
# ATtiny412 boards/circuits, hex output
[cnh]
device = /dev/tty.usbmodem21202
output-mode = hex
baudrate = 9600

# ATtiny412 boards/circuits, ascii output
[cna]
device = /dev/tty.usbmodem21202
baudrate = 9600
```

Also note, the listings of the **Configuration profiles**, if this doesn't appear, it will need to be setup.

## Sublime Text Requirements

### .clangd (macOS version)

```
# clangd configuration for the AVR / ATtiny412 C examples (examples/*/main.c).
# macOS version
# clangd uses avr-gcc as the reference compiler to discover the AVR system
# headers automatically (no version-pinned paths to maintain). This requires
# clangd to be launched with --query-driver permitting avr-gcc 
CompileFlags:
  Compiler: /opt/homebrew/bin/avr-gcc
  Add:
    # Force C language. Without this, clangd treats standalone .h files
    # as Objective-C (its default guess for headers), then rejects
    # `-std=gnu99` with "invalid argument not allowed with ObjectiveC".
    - -xc
    - --target=avr
    - -mmcu=attiny412
    - -D__AVR_ATtiny412__
    - -std=gnu99
    - -DF_CPU=20000000UL
    # Absolute path: clangd resolves relative -I entries against the source
    # file's directory, not against .clangd's directory, so a relative path
    # would only work for files at the repo root.
    - -I/Users/lkoepsel/Development/ATtiny/Library
    # AVR system headers (avr/io.h, avr/pgmspace.h, etc.). Listed explicitly
    # because --query-driver isn't reliable with Apple's clangd; this path is
    # version-pinned and will need updating after `brew upgrade avr-gcc@9`.
    - -isystem
    - /opt/homebrew/Cellar/avr-gcc@9/9.5.0/avr/include
 

# clangd's Include Cleaner flags #include lines it judges "unused" — it
# misfires on embedded headers included for side effects (e.g. <stdio.h>).
Diagnostics:
  UnusedIncludes: None
  MissingIncludes: None
```

### LSP-clangd settings (*both macOS and Linux*)

`Settings -> Package Settings -> LSP -> Servers -> LSP-clangd`

```
{
    // Whitelist avr-gcc so clangd can query it for system header paths.
    // Without this, the project's .clangd "Compiler: /usr/bin/avr-gcc"
    // line is silently ignored and <avr/io.h> can't be found.
      "command": [
          "${server_path}",
          "--background-index",
          "--header-insertion=never"
      ]
}
```
### Notes

1. LSP-clangd --query-driver: Sublime's LSP-clangd needs to be allowed to query avr-gcc. In LSP-clangd settings, add to
the clangd args:
"--query-driver=/opt/homebrew/bin/avr-gcc"
1. Without this, clangd ignores Compiler: for security reasons and falls back to its built-in clang paths — which don't know about AVR.
2. Homebrew cellar path is version-pinned. When avr-gcc@9 updates from 9.5.0, that explicit -I breaks. Prefer letting Compiler: /opt/homebrew/bin/avr-gcc + --query-driver find it automatically, and drop the -I/usr/avr/include line.


### .clangd (Linux version)

```
# clangd configuration for the AVR / ATtiny412 C examples (examples/*/main.c).
# Linux version
# clangd uses avr-gcc as the reference compiler to discover the AVR system
# headers automatically (no version-pinned paths to maintain). This requires
# clangd to be launched with --query-driver permitting avr-gcc 
CompileFlags:
  Compiler: /usr/bin/avr-gcc
  Add:
    # Force C language. Without this, clangd treats standalone .h files
    # as Objective-C (its default guess for headers), then rejects
    # `-std=gnu99` with "invalid argument not allowed with ObjectiveC".
    - -xc
    - --target=avr
    - -mmcu=attiny412
    - -D__AVR_ATtiny412__
    - -std=gnu99
    - -DF_CPU=1200000UL
    # Absolute path: clangd resolves relative -I entries against the source
    # file's directory, not against .clangd's directory, so a relative path
    # would only work for files at the repo root.
    - -I/home/lkoepsel/Documents/ATtiny/Library
    - -I/user/avr/include
 

# clangd's Include Cleaner flags #include lines it judges "unused" — it
# misfires on embedded headers included for side effects (e.g. <stdio.h>).
Diagnostics:
  UnusedIncludes: None
  MissingIncludes: None
```

### Assembly `#include` gotcha: always open a Library file with `.section .text`

The `main.S` examples pull in the shared routines with the C preprocessor,
e.g.:

```asm
#include "clocks.S"
#include "io.S"
#include "sysclock.S"
```

Because these are textual `#include`s, **each file is assembled in whatever
section the *previous* file left active** — there is no fresh compilation unit
per file. Several Library files end with `.section .data` / `.section .bss`
(a habit carried over from standalone assembly). So if the *next* included file
starts defining code **without first selecting `.section .text`**, its
instructions are emitted into `.bss` (or `.data`) and get a **RAM address**.

Real bug this caused (`examples/taskblock`): `io.S` defined `bitmask` with no
`.section .text`. Once `clocks.S` (which ends in `.section .bss`) was included
*ahead* of it, `bitmask` landed in `.bss` at `0x6018`. `call bitmask` then
jumped into SRAM, executed garbage, and the PC drifted to `0x0000` — which
looks **exactly like a RESET** (no interrupt is involved, so an unused-vector
trap never fires). A tell-tale symptom was being forced to change
`rcall bitmask` → `call bitmask`, because the routine had moved thousands of
bytes away, out of `rcall` range.

Quick check after building:

```sh
avr-nm main.elf | grep <routine>   # must be 't' or 'T' (text), never 'b'/'d'
```

**Rule: every Library `.S` that emits code must begin with `.section .text`.**

#### Skeleton for a new `Library/*.S` file

```asm
; ============================================================================
;  <name>.S  —  <one-line description of what this module provides>
;  Target : ATtiny412 (Curiosity Nano)
;
;  ABI (AVR-GCC calling convention — match exactly if called from C):
;    input : <byte in r24 / word in r25:r24 / flash ptr in Z=r31:r30>
;    output: <byte in r24 / word in r25:r24>
;    clobbers: <list any call-used regs you touch beyond the return>
;  NOTE: r8:r9 are reserved repo-wide (sysclock tick counter) — never clobber.
; ============================================================================

; Included so the file also assembles standalone; header guard makes the
; registers.S include harmless when it is pulled in more than once.
#include <avr/io.h>
#include "registers.S"

; --- CODE ------------------------------------------------------------------
; MUST come first: without this, code inherits a prior include's .data/.bss
; section and ends up at a RAM address (see the gotcha above).
.section .text

.global <routine>              ; drop .global if only used within this file
.type   <routine>, @function
<routine>:
        ; ... body ...
        ret

; --- DATA (optional) -------------------------------------------------------
; Only if the module needs initialized constants in SRAM.
.section .data

; --- BSS (optional) --------------------------------------------------------
; Only if the module needs zero-initialized SRAM variables.
.section .bss
```

Note the trailing `.section .data` / `.section .bss` are exactly what "poison"
the next include — they are fine here **because every file re-selects
`.section .text` at its own top.** Keep that invariant and include order can
never move your code into RAM.
