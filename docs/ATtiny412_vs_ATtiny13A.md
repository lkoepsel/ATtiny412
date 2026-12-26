# ATtiny412: ATtiny13A vs. ATtiny412 
## ATtiny13A (PDIP-8) vs. ATtiny412 (SOIC-8): Hardware and Software Comparison

Both chips are 8-pin AVR parts, but they belong to different generations. The ATtiny13A is an older classic AVR with 1 KB of flash. The ATtiny412 is a tinyAVR 1-series part with a newer peripheral set and a different programming interface, so the two need different toolchain setups and different assembly code.

## Hardware comparison

| Feature | ATtiny13A (PDIP-8) | ATtiny412 (SOIC-8) |
|---|---|---|
| Flash | 1 KB, 512 × 16-bit words, 10,000 write cycles ([Microchip](https://ww1.microchip.com/downloads/en/DeviceDoc/ATtiny13A-Data-Sheet-DS40002307A.pdf)) | 4 KB, 64 pages of 64 B ([Microchip](https://ww1.microchip.com/downloads/en/DeviceDoc/40001911A.pdf)) |
| SRAM | 64 B | 256 B |
| EEPROM | 64 B, 100,000 write cycles | 128 B, 4 pages of 32 B |
| Max clock | 20 MHz at 4.5–5.5 V; 10 MHz at 2.7–5.5 V; 4 MHz at 1.8–5.5 V ([Microchip](https://www.microchip.com/content/dam/mchp/documents/MCU08/ProductDocuments/DataSheets/ATtiny13A-Data-Sheet-DS40002307A.pdf)) | Up to 20 MHz ([Microchip](https://www.microchip.com/en-us/product/ATTINY412)) |
| Supply voltage | 1.8–5.5 V | Check the datasheet for your exact speed grade |
| Usable GPIO | 6 (PB0–PB5) | 6 (PA0–PA3, PA6, PA7) |
| Reset pin | PB5 (RESET) | PA0 (RESET/UPDI) |
| Clock sources | Internal RC (9.6 MHz nominal, divided by CKDIV8 by default), external | Internal oscillators, external clock on PA3 (EXTCLK) |
| ADC | 4-channel, 10-bit | 10-bit ADC on PA1, PA2, PA3, PA6, PA7 (AIN) |
| Timers | One 8-bit timer/counter (Timer0), watchdog | 16-bit TCA0, 16-bit TCB0, TCD0, and more |
| Serial | USI (software-friendly, no hardware UART) | Hardware USART, SPI, TWI (I²C) |
| Analog comparator | Yes | Yes (AC0) |
| Event system and CCL logic | No | Yes (Event System, Configurable Custom Logic LUT) |
| Sleep modes | Idle, ADC noise reduction, power-down | More modes, plus SleepWalking (peripherals run during sleep) |
| Programming interface | SPI-based ISP on PB0/PB1/PB2 with RESET held low | UPDI, a single-wire interface on PA0 |

The ATtiny412 SOIC-8 pinout is documented in the [tinyAVR 1-series datasheet](https://ww1.microchip.com/downloads/en/DeviceDoc/ATtiny212-412-DataSheet-DS40001911B.pdf): VDD on pin 1, PA0/RESET/UPDI on pin 6, PA3/EXTCLK on pin 7, and GND on pin 8. The ATtiny13A PDIP-8 uses the standard layout: VCC on pin 8, GND on pin 4, and PB0/PB1/PB2/PB5 on pins 5, 6, 7, and 1.

### Practical hardware notes

- **Pin reuse:** On the ATtiny13A, PB5 becomes a GPIO only if you disable the reset function through the fuses. Once you do that, you cannot use ISP to recover the chip without high-voltage programming. On the ATtiny412, PA0 is the UPDI line. You can still use it as GPIO only after you disable UPDI, which makes the chip hard to reprogram.
- **Memory:** The ATtiny13A has only 64 bytes of SRAM, so keep the stack small. Its SRAM starts at 0x60 and ends at 0x9F. The ATtiny412 SRAM starts at 0x3F00 ([Microchip](https://ww1.microchip.com/downloads/en/DeviceDoc/ATtiny212-412-DataSheet-DS40001911B.pdf)).

## Software and assembly differences

| Topic | ATtiny13A | ATtiny412 |
|---|---|---|
| Instruction set | Classic AVR | Same basic instruction set, with a different core and peripheral model |
| I/O access | Standard `IN`/`OUT`, `SBI`/`CBI`, `SBIS`/`SBIC` for I/O registers | Most peripherals are memory-mapped. Use `LDS`/`STS` (or `LD`/`ST` with pointer registers). `IN`/`OUT` does not reach most of the new peripherals. |
| Port access | `DDRB`, `PORTB`, `PINB` | `VPORTA` and `PORTA` registers, plus `PINnCTRL` for per-pin configuration |
| Protected registers | None | Some registers, such as CLKCTRL and RSTCTRL, require the CCP unlock sequence (write `0xD8` to CCP, then write the target register within four cycles) |
| Interrupt vectors | Classic vector table at 0x0000 | Vector table with `RJMP` or `JMP` entries. Check the vector table in the datasheet for the exact layout. |
| Timers | 8-bit Timer0 with prescaler | 16-bit TCA0 and TCB0 with different register names and update behavior |
| Serial | USI bit-banged or polled | USART0 with `USART0_BAUD`, `USART0_CTRLA`, and `USART0_TXDATAL` |
| Assembler includes | `.include "tn13Adef.inc"` | `.include "tn412def.inc"` |

Both chips work with `avr-as`, but the assembly code is not portable between them. Peripheral register names, addresses, and access methods differ.

## Toolchain setup on the Raspberry Pi (fish shell)

### Compile for the ATtiny13A

```fish
avr-as -mmcu=attiny13a -o main.o main.S
avr-ld -o main.elf main.o
avr-objcopy -O ihex -j .text -j .data main.elf main.hex
```

### Compile for the ATtiny412

```fish
avr-as -mmcu=attiny412 -o main.o main.S
avr-ld -o main.elf main.o
avr-objcopy -O ihex -j .text -j .data main.elf main.hex
```

### Program the ATtiny13A (ISP)

Use an ISP programmer such as a USBasp. Avrdude's `usbasp` programmer works on the Pi when the USB device is accessible.

```fish
sudo usermod -aG dialout $USER
avrdude -c usbasp -p t13 -U flash:w:main.hex:i
```

Before you change anything, read the fuses. The ATtiny13A ships with CKDIV8 programmed, so the CPU runs at 1.2 MHz by default.

```fish
avrdude -c usbasp -p t13 -U lfuse:r:-:h -U hfuse:r:-:h
```

You can also use `-c linuxspi -P /dev/spidev0.0` on a Pi with SPI enabled. Avrdude's `linuxgpio` programmer requires GPIO access, which is less reliable on the Pi 5 because its GPIO is handled by the RP1 chip. On the Pi 5, use a USB programmer.

### Program the ATtiny412 (UPDI)

The ATtiny412 does not use SPI. You need a UPDI programmer. Avrdude supports several options:

- **SerialUPDI:** A USB-to-serial adapter with a simple resistor and diode circuit. Use `-c serialupdi -P /dev/ttyUSB0`.
- **jtag2updi:** Firmware on an Arduino Uno that acts as a UPDI programmer. Use `-c jtag2updi -P /dev/ttyACM0`.
- **Curiosity Nano nEDBG in UPDI mode:** Avrdude has a `pkobn_updi` programmer for the on-board debugger. The AVR64DD32 Curiosity Nano can be used this way, but you need to connect the Nano's UPDI output to the ATtiny412's PA0 pin and confirm the wiring in your board's documentation.

Example with SerialUPDI:

```fish
avrdude -c serialupdi -p t412 -P /dev/ttyUSB0 -U flash:w:main.hex:i
```

Example with jtag2updi:

```fish
avrdude -c jtag2updi -p t412 -P /dev/ttyACM0 -U flash:w:main.hex:i
```

Avrdude's part names are `t13` for the ATtiny13A and `t412` for the ATtiny412 ([avrdude manual](https://www.nongnu.org/avrdude/user-manual/avrdude_3.html)).

### Workflow tips

- Write a short build script in fish that runs `avr-as`, `avr-ld`, and `avr-objcopy` in order.
- Use `avr-objdump -d main.elf` to check the generated code.
- Use `avr-size main.elf` to check flash and SRAM usage, since the ATtiny13A has very little of either.

## Summary

- **Choose the ATtiny13A** for a very small, low-cost project that needs only a few GPIOs, a single timer, and an ADC, and where 1 KB of flash is enough. Program it with an ISP programmer.
- **Choose the ATtiny412** for projects that need more flash, more SRAM, hardware serial, I²C, or the event system. Program it with UPDI. Expect to write different assembly, because most peripherals are memory-mapped and some registers require the CCP unlock sequence.