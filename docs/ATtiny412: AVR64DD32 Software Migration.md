# ATtiny412: AVR64DD32 Software Migration Guide

The two chips share most of their programming model. Both use the AVRxt core, UPDI programming, the same CCP unlock sequence, and the same general peripheral style (VPORT, CLKCTRL, RSTCTRL, TCA/TCB, USART, SPI, TWI, EVSYS, CCL). Code that only does GPIO, timers, and serial will port with few changes. The bigger differences are in the ADC, the event system, the NVM (flash write) controller, memory addresses, and the peripheral set. Your code will need to be reviewed in each of these areas.

## Where they are the same

- **Core and instruction set:** Both use the AVRxt core. The DD-series is listed at up to 24 MHz ([Microchip product page](https://www.microchip.com/en-us/product/avr64dd32)), and tinyAVR 1-series tops out at 20 MHz.
- **Peripheral families:** Both have TCA (16-bit), TCB (16-bit), RTC, WDT, AC, USART, SPI, TWI, CCL, and EVSYS ([DD product brief](https://ww1.microchip.com/downloads/en/DeviceDoc/AVR-DD-Product-Brief-DS40002215A.pdf)). The register names and bit fields are largely the same.
- **Protected registers:** Both require the CCP unlock sequence for CLKCTRL, RSTCTRL, and similar registers.
- **Programming:** Both use UPDI, so your programmer setup is the same type.

## Where they differ

| Area | AVR64DD32 | ATtiny412 | What to change |
|---|---|---|---|
| Flash | 64 KB, mapped at 0x8000 for LD/ST, 512 B pages ([datasheet](https://ww1.microchip.com/downloads/aemDocuments/documents/MCU08/ProductDocuments/DataSheets/AVR64DD32-28-Complete-DataSheet-DS40002315.pdf)) | 4 KB, 64 B pages | Flash write routines (NVMCTRL, page buffer size). Any code that writes flash must be rewritten. |
| SRAM | 8 KB, 0x6000–0x7FFF | 256 B, starts at 0x3F00 | Stack init (use `RAMEND` from the device header, not a hard-coded value). Shrink buffers. |
| EEPROM | 256 B, 0x1400 | 128 B | Size limits and EEPROM write routines. |
| ADC | 12-bit differential ADC, with 23 channels on the 32-pin part | 10-bit ADC with fewer channels | Result registers, resolution, sign handling (differential), and channel mux values. |
| DAC | 10-bit DAC on the DD | None | Not portable. |
| Zero-cross detector | Yes | No | Not portable. |
| Timers | Adds TCD0 (12-bit), and 2–3 TCBs | TCA0, TCB0, and no TCD | TCD code must be removed or rewritten. |
| Event system | Named channels and users (DxCore notes these are named, not numbered, and work for both sync and async) ([DxCore comparison](https://github.com/SpenceKonde/DxCore/blob/master/megaavr/extras/Comparison.md)) | Numbered channels | EVSYS channel and user register values must be rewritten. |
| Port mux | Richer PORTMUX options for SPI0, USART0, and others | Fewer options | Re-check the pin mapping for USART/SPI. |
| Ports | PA–PF (up to 27 I/O on 32-pin) | PA0–PA3, PA6, PA7 only | Pin numbers and port names change. |
| CRCSCAN | Yes | No | Not portable. |
| Vector table | More sources | Fewer sources | Vector numbers and ISR labels must match the new table. |

## What to change in your code

1. **Device selection.** Change `-mmcu=avr64dd32` to `-mmcu=attiny412` in every build command.
2. **Remove hard-coded addresses.** Use the register names from the device header. Do not use absolute addresses such as `0x6000` or `0x1400`.
3. **Stack and RAM.** Initialize SP from `RAMEND`. Check that your data fits in 256 B of SRAM, including the stack.
4. **Flash writes.** Rewrite any SPM or NVM routine for 64 B pages instead of 512 B.
5. **ADC.** Remove the differential mode and the 12-bit result handling, or adapt it to 10-bit single-ended.
6. **Interrupts.** Compare the vector tables and update the ISR names and order.
7. **Event system.** Replace named channels with numbered ones.
8. **Pins.** Remap all port references to the PA pins available on the 8-pin part.

## Toolchain notes for the Raspberry Pi (fish shell)

Your earlier build commands used `avr-as` directly with `.include` files. For a project that uses device register names, it is better to let `avr-gcc` preprocess the file and link against avr-libc. The `avr/io.h` header also supports both devices.

```fish
# Build for the AVR64DD32
avr-gcc -mmcu=avr64dd32 -c main.S -o main.o
avr-gcc -mmcu=avr64dd32 main.o -o main.elf
avr-objcopy -O ihex -j .text -j .data main.elf main.hex
avr-size --mcu=avr64dd32 -C main.elf

# Build for the ATtiny412
avr-gcc -mmcu=attiny412 -c main.S -o main.o
avr-gcc -mmcu=attiny412 main.o -o main.elf
avr-objcopy -O ihex -j .text -j .data main.elf main.hex
avr-size --mcu=attiny412 -C main.elf
```

Use `avr-size -C --mcu=attiny412 main.elf` to confirm the program fits in 4 KB flash and 256 B SRAM. Keep separate build directories for each target to avoid mixing object files.

## Programming notes

- **AVR64DD32 Curiosity Nano:** The on-board nEDBG debugger programs the on-board DD chip. It is not a general-purpose external programmer, and I cannot confirm from the sources I checked that it can program an external ATtiny412 without rewiring. I should correct my earlier suggestion: I did not verify it, so use a dedicated UPDI adapter (SerialUPDI or jtag2updi) for the ATtiny412 unless you confirm the Nano's wiring in the board user guide.
- **avrdude part names:** Use `-p avr64dd32` and `-p attiny412`.

## Summary

Porting from the AVR64DD32 to the ATtiny412 is mostly a matter of removing features and changing memory and ADC handling. Your core logic, GPIO, basic timers, and USART/SPI/TWI code should carry over with register name checks. Plan to rewrite the flash write code, ADC handling, event system setup, and interrupt table. Check the ATtiny412 datasheet for the exact register addresses and vector table before you finish the port.

## Serial Port Changes

The USART peripheral itself is nearly the same on both chips, so your transmit/receive routines should carry over unchanged. What changes is the pin setup, the baud value, and a few CPU and memory details. I haven't seen your program, so I'm assuming it runs on the Curiosity Nano through the on-board virtual COM port at the default 4 MHz clock.

## What to change

| Item | AVR64DD32 (Curiosity Nano) | ATtiny412 |
|---|---|---|
| Pin routing | CDC port is on PD4/PD5 [^1], which is `PORTMUX_USARTROUTEA` = ALT3 (0x3) [^2] | Delete that write; PA6/PA7 are the default, and this register does not exist on the tiny |
| TxD as output | `PORTD_DIRSET`, `PIN4_bm` | `PORTA_DIRSET`, `PIN6_bm` |
| Clock at reset | 4 MHz, prescaler off [^2][^2] | 20 MHz ÷ 6 = 3.33 MHz (`MCLKCTRLB` resets to 0x11) [^3] |
| BAUD for 9600 | 1667 | 1389 |
| Clock setup code | `CLKCTRL_OSCHFCTRLA` (FRQSEL) | No such register; only the `MCLKCTRLB` prescaler (CCP-protected) |
| `jmp` / `call` | Available | Not implemented; use `rjmp` / `rcall` [^4] |
| USART0 vectors | 21, 22, 23 [^2] | 22, 23, 24 [^3] |
| SRAM | 8 KB at 0x6000–0x7FFF [^2] | 256 bytes starting at 0x3F00 [^3] |
| LED / other I/O | PF5 (LED0) [^1] | Only PORTA exists; use a spare pin such as PA3 |
| Build / tools | `-mmcu=avr64dd32`, `pyavrocd -d avr64dd32` | `-mmcu=attiny412`, `avrdude -p t412`, `pyavrocd -d attiny412` |
| Serial device on the Pi | Nano CDC port (typically `/dev/ttyACM0`) | Cable (typically `/dev/ttyUSB0`) |

The baud formula is the same on both: BAUD = 64 × f_CLK / (16 × baud), which is 4 × f_CLK / baud [^2]. The register names you likely use (`USART0_BAUDL/H`, `CTRLB`, `STATUS`, `RXDATAL`, `TXDATAL`) and the `_bm`/`_bp` bit names are shared.

## One source file for both chips

avr-gcc defines a macro per device from `-mmcu`, so you can keep one file. I have not assembled this, so treat it as a starting point.

```asm
#include <avr/io.h>

#if defined(__AVR_ATtiny412__)
  #define F_CLK        3333333         /* 20 MHz / 6 at reset */
  #define UART_DIRSET  PORTA_DIRSET
  #define UART_TX_bm   PIN6_bm         /* PA6 = TxD */
#elif defined(__AVR_AVR64DD32__)
  #define F_CLK        4000000         /* OSCHF default */
  #define UART_DIRSET  PORTD_DIRSET
  #define UART_TX_bm   PIN4_bm         /* PD4 = TxD (CDC RX) */
  #define UART_ROUTE   0x03            /* USARTROUTEA: USART0 ALT3 */
#endif

#define BAUD_RATE  9600
#define BAUD_REG   ((4 * F_CLK + BAUD_RATE / 2) / BAUD_RATE)

uart_init:
#ifdef UART_ROUTE
        ldi   r16, UART_ROUTE
        sts   PORTMUX_USARTROUTEA, r16
#endif
        ldi   r16, UART_TX_bm
        sts   UART_DIRSET, r16
        ldi   r16, lo8(BAUD_REG)
        sts   USART0_BAUDL, r16
        ldi   r16, hi8(BAUD_REG)
        sts   USART0_BAUDH, r16
        ldi   r16, USART_TXEN_bm | USART_RXEN_bm
        sts   USART0_CTRLB, r16
        ret
```

```fish
avr-gcc -mmcu=attiny412 -ggdb3 -o serial.elf serial.S
avr-size serial.elf
```

## Things to check in your existing code

- **`jmp`/`call`:** I'd expect the assembler to accept them silently for the ATtiny412, because it is given the architecture family rather than the exact chip. I haven't confirmed that, so search your source for them.
- **Interrupt vectors:** if you use avr-libc's startup code and name your handlers (`.global USART0_RXC_vect`), the different vector numbers are handled for you. A hand-written `.org` vector table must be redone, because the tiny's slots are one word (`rjmp`) rather than two [^5].
- **RAM use:** hard-coded RAM addresses and large buffers will break. The stack shares the same 256 bytes, so keep any receive buffer small.
- **Constant strings:** both chips map flash at 0x8000 in data space [^2][^6]. Strings read with `lpm` from `.text` should work unchanged. I believe avr-gcc treats `.rodata` differently on the two chips (left in flash on the tiny, copied to RAM on the DD by default), so check any `.rodata` strings.
- **DD-only registers:** the DD's USART has `CTRLD` (auto-baud window) [^2]; I believe the tiny lacks it. This lists what the tiny header defines:

```fish
echo '#include <avr/io.h>' | avr-gcc -mmcu=attiny412 -E -dM -x c - | grep -E 'USART0_|PORTMUX_'
```

- **Toolchain version:** avr-libc 2.2.0 added both the ATtiny412 and the AVR64DD32 [^7]. If your DD build relies on a Microchip device pack (`-B`/`-I` flags) instead, you will need the ATtiny pack as well.

If you paste your AVR64DD32 source, I can mark the exact lines to change.

**References**

[^1]: [AVR64DD32 Curiosity Nano Hardware User Guide](https://ww1.microchip.com/downloads/aemDocuments/documents/MCU08/ProductDocuments/UserGuides/AVR64DD32CNANO-Prel-HW-UserGuide-DS50003323.pdf) (19%)
[^2]: [AVR64DD32/28 Complete Datasheet](https://ww1.microchip.com/downloads/aemDocuments/documents/MCU08/ProductDocuments/DataSheets/AVR64DD32-28-Complete-DataSheet-DS40002315.pdf) (55%)
[^3]: [ATtiny212/ATtiny412 Complete](https://ww1.microchip.com/downloads/en/DeviceDoc/ATtiny212-412-DataSheet-DS40001911B.pdf) (1%)
[^4]: [AVR® Instruction Set Manual](https://ww1.microchip.com/downloads/en/DeviceDoc/AVR-Instruction-Set-Manual-DS40002198A.pdf) (8%)
[^5]: [ATtiny212/214/412/414/416](https://ww1.microchip.com/downloads/en/DeviceDoc/ATtiny212-214-412-414-416-DataSheet-DS40002287A.pdf) (1%)
[^6]: [ATtiny212 / ATtiny412 Complete](https://ww1.microchip.com/downloads/en/DeviceDoc/40001911A.pdf) (2%)
[^7]: [avr-libc/NEW S at main · avrdudes/avr-libc · GitHub](https://github.com/avrdudes/avr-libc/blob/main/NEWS) (13%)