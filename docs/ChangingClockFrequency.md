# Setting and Changing the Clock Frequency
## Setting the Clock Frequency

I'll confirm the speed grades for that exact part and look for your `env.make` format.

Your ATtiny412 repo is public, so I'll read it directly.

The Makefile passes `F_CPU` straight through. I'll check your `env.dev`, your clock doc and where the code uses it.

**Use 8 MHz.** Your `-SSF` part is the 125°C grade, rated for 8 MHz from 2.7 V up and 16 MHz only from 4.5 V up [^1].

`F_CPU` in `env.make` doesn't set the chip's speed; it only tells your code what the speed is. The chip actually starts at its oscillator divided by 6 [^1]. With the factory 20 MHz fuse setting [^2], that's 3.33 MHz, not the 20 MHz in your `env.dev` [^4].

| CPU clock | Oscillator fuse | `MCLKCTRLB` | `F_CPU` |
|---|---|---|---|
| 3.33 MHz (as shipped) | `0x02` | leave alone | `3333333UL` |
| **8 MHz (recommended)** | `0x01` | `0x01` | `8000000UL` |
| 10 MHz | `0x02` | `0x01` | `10000000UL` |

10 MHz needs no fuse change, but by the datasheet's linear voltage curve it requires about 3.15 V, which leaves little margin.

## Set 8 MHz

**1. Select the 16 MHz oscillator** (once per chip), then power-cycle:

```fish
avrdude -c snap_updi -P usb -p t412 -U fuse2:w:0x01:m
```

**2. Divide by 2** at the start of `reset_handler`:

```asm
    ldi   r16, 0xD8                 ; CCP key for protected I/O
    ldi   r17, CLKCTRL_PEN_bm       ; prescaler on, PDIV = 0 (divide by 2)
    out   CPU_CCP, r16
    sts   CLKCTRL_MCLKCTRLB, r17
```

**3. Edit `env.make`** (and `env.dev`):

```make
## 16 MHz internal oscillator / 2, set in reset_handler
F_CPU = 8000000UL
```

**4. Rebuild everything**, because your Makefile doesn't track changes to `env.make`:

```fish
make complete
make flash
```

At 8 MHz, `blink` should toggle about every 33 ms. At 3.33 MHz it would be about 79 ms.

## Fix these in your repo

I read the public copy on GitHub, but haven't built it:

- **`Makefile` line 42:** there's a stray `)` after `$(USB_BAUD)` [^d30d67#42], which should cause a shell syntax error. Change it to:

  ```make
  CPPFLAGS = -DF_CPU=$(F_CPU) -DUSB_BAUD=$(USB_BAUD) -I. -I$(LIBDIR)
  ```

- **`registers.S`:** `PA3` is defined as `2`, and `LED` uses it [^6], so `blink` drives PA2 (pin 5). Each `PAn` should equal `n`: 0, 1, 2, 3, 6 and 7.
- **`clocks.S` and `ChangingClockFrequency.md`:** both use `OSCHFCTRLA` [^3] [^5], which is an AVR64DD32 register. Use the code above instead.
- **`serial.S`:** the baud value is hard-coded as `833` for 24 MHz [^7], so changing `F_CPU` won't affect it. At 8 MHz, use `3333` for 9600 baud or `278` for 115200. Its PORTD and `PORTMUX` setup is also for the AVR64DD32. On the ATtiny412, delete the `PORTMUX` lines and set PA6 as the output.

If you later use `F_CPU` in an assembly expression such as `ldi`, drop the `UL`, because the assembler doesn't accept that suffix.

**References**

[^1]: [ATtiny212-412-DataSheet-DS40001911B. ...](https://ww1.microchip.com/downloads/en/DeviceDoc/ATtiny212-412-DataSheet-DS40001911B.pdf) (53%)
[^2]: [ATtiny212/214/412/414/416](https://www.microchip.com/content/dam/mchp/documents/MCU08/ProductDocuments/DataSheets/ATtiny212-214-412-414-416-DataSheet-DS40002287A.pdf) (18%)
[^3]: [raw.githubusercontent.com](https://raw.githubusercontent.com/lkoepsel/ATtiny412/main/Library/clocks.S) (9%)
[^4]: [ATtiny412/env.dev at main · lkoepsel/ATtiny412 · GitHub](https://github.com/lkoepsel/ATtiny412/blob/main/env.dev) (6%)
[^5]: [raw.githubusercontent.com](https://raw.githubusercontent.com/lkoepsel/ATtiny412/main/docs/ChangingClockFrequency.md) (6%)
[^6]: [raw.githubusercontent.com](https://raw.githubusercontent.com/lkoepsel/ATtiny412/main/Library/registers.S) (4%)
[^7]: [raw.githubusercontent.com](https://raw.githubusercontent.com/lkoepsel/ATtiny412/main/Library/serial.S) (3%)
[^8]: [raw.githubusercontent.com](https://raw.githubusercontent.com/lkoepsel/ATtiny412/main/Makefile) (1%)

I'll pull up the current document and the related source files.

Here is the full replacement for `docs/ChangingClockFrequency.md`. I can't write to your repo, so paste it over the existing file. I haven't built the code or run it on hardware.

## Changing the Clock Frequency

The CPU clock is set in two places:

    CPU clock = oscillator (16 or 20 MHz) / prescaler

| Setting | Where | Changed by |
| --- | --- | --- |
| Oscillator: 16 or 20 MHz | Fuse 2, `OSCCFG` (`FREQSEL` field) | Programmer only (UPDI) |
| Prescaler: off, or /2 to /64 | `CLKCTRL_MCLKCTRLB` | Software, at any time |

As shipped, the chip uses the 20 MHz oscillator. The prescaler is /6 after
every reset, so the CPU starts at **3.33 MHz**.

`F_CPU` in `env.make` does **not** set the clock. It only tells the code what
the clock is, so it must match the settings above.

## Choosing a frequency

Limits for the ATtiny412-SSF (125°C grade):

| Supply voltage | Maximum CPU clock |
| --- | --- |
| 2.7 V and up | 8 MHz |
| 4.5 V and up | 16 MHz |

The limit rises linearly between 2.7 V and 4.5 V. **At 3.3 V, use 8 MHz.**

`PDIV` is the prescaler code. `MCLKCTRLB` is `(PDIV << 1) | 1`, where the 1 is
the prescaler enable bit (`PEN`).

| Divide by | PDIV code | `MCLKCTRLB` | 16 MHz oscillator | 20 MHz oscillator |
| --- | --- | --- | --- | --- |
| 1 (off) | - | `0x00` | 16 MHz (4.5 V+) | 20 MHz (over the -SSF limit) |
| 2 | `0x00` | `0x01` | **8 MHz** | 10 MHz (3.15 V+) |
| 4 | `0x01` | `0x03` | 4 MHz | 5 MHz |
| 6 (reset) | `0x08` | `0x11` | 2.67 MHz | 3.33 MHz |
| 8 | `0x02` | `0x05` | 2 MHz | 2.5 MHz |
| 10 | `0x09` | `0x13` | 1.6 MHz | 2 MHz |
| 12 | `0x0A` | `0x15` | 1.33 MHz | 1.67 MHz |
| 16 | `0x03` | `0x07` | 1 MHz | 1.25 MHz |
| 24 | `0x0B` | `0x17` | 667 kHz | 833 kHz |
| 32 | `0x04` | `0x09` | 500 kHz | 625 kHz |
| 48 | `0x0C` | `0x19` | 333 kHz | 417 kHz |
| 64 | `0x05` | `0x0B` | 250 kHz | 313 kHz |

The PDIV codes are not in numerical order, so look them up.

## Setting 8 MHz

### 1. Select the 16 MHz oscillator (once per chip)

```fish
# Read the current value: the low two bits are 01 = 16 MHz, 10 = 20 MHz
avrdude -c snap_updi -p t412 -U fuse2:r:-:h

# Select 16 MHz, then power-cycle the chip
avrdude -c snap_updi -p t412 -U fuse2:w:0x01:m
```

For an Atmel-ICE, use `-c atmelice_updi`. Leave bit 7 (`OSCLOCK`) at 0.

### 2. Set the prescaler to /2

Put this at the start of the reset handler, before setting up the USART or
timers, because their timing depends on this clock.

```asm
#include <avr/io.h>

#define CCP_IOREG   0xD8                ; key for protected I/O registers
#define PDIV_2X     0x00                ; divide-by-2 code

    ldi   r16, CCP_IOREG
    ldi   r17, (PDIV_2X << CLKCTRL_PDIV_gp) | CLKCTRL_PEN_bm
    out   CPU_CCP, r16                  ; unlock
    sts   CLKCTRL_MCLKCTRLB, r17        ; must follow immediately
```

For another speed, change the PDIV code. For example, `0x01` divides by 4,
giving 4 MHz.

To turn the prescaler off, write `0x00`. **Don't do this at 3.3 V**, because
the CPU would run at the full 16 or 20 MHz.

### 3. Match `F_CPU` in `env.make`

```make
## 16 MHz internal oscillator / 2, set in the reset handler
F_CPU = 8000000UL
```

Then rebuild everything, because the Makefile doesn't track `env.make`:

```fish
make complete
make flash
```

## Key points

- **Protected register:** `MCLKCTRLB` ignores writes unless `0xD8` was written
  to `CPU_CCP` first. The write must come within the next four *instructions*,
  so load both registers before the `out`.
- **Interrupts:** no `cli` is needed. The hardware holds off interrupts during
  the four-instruction window.
- **`out` or `sts`:** `CPU_CCP` (`0x34`) is within reach of `out`.
  `CLKCTRL_MCLKCTRLB` (`0x61`) is not, so it needs `sts`.
- **No `_gc` names in assembly:** names such as `CLKCTRL_PDIV_2X_gc` and
  `CCP_IOREG_gc` are C enums, which the assembler can't see. Use the number with
  `_gp` and `_bm`, as above. See [asm-group-codes.md](./asm-group-codes.md).
- **Every reset** returns the prescaler to /6. The fuse setting stays.
- **Clock source:** `CLKCTRL_MCLKCTRLA` selects the 16/20 MHz oscillator
  (default), the internal 32 kHz oscillator, or an external clock on PA3. The
  8-pin parts don't support a 32.768 kHz crystal.

## Example in C

This also needs the 16 MHz fuse setting. The `_gc` names work in C.

```c
#include <avr/io.h>

int main(void)
{
    /* 16 MHz / 2 = 8 MHz */
    _PROTECTED_WRITE(CLKCTRL.MCLKCTRLB,
                     CLKCTRL_PDIV_2X_gc | CLKCTRL_PEN_bm);

    while (1) {
    }
}
```

## Checking the frequency

Toggle PA3 (pin 7) in a tight loop and measure it with a scope or logic
analyzer. Run this after setting the prescaler, with interrupts off:

```asm
    sbi   VPORTA_DIR, 3                 ; PA3 as output
1:  sbi   VPORTA_IN, 3                  ; toggle, 1 cycle
    rjmp  1b                            ; 2 cycles
```

Each full wave takes 6 CPU cycles, so **CPU clock = measured frequency x 6**.

| CPU clock | Frequency on PA3 |
| --- | --- |
| 3.33 MHz | 556 kHz |
| 8 MHz | 1.33 MHz |
| 10 MHz | 1.67 MHz |

## Differences from the AVR64DD32

| | ATtiny412 | AVR64DD32 |
| --- | --- | --- |
| Oscillator speed | 16 or 20 MHz, by fuse | 1 to 24 MHz, in software (`OSCHFCTRLA`) |
| Clock after reset | 3.33 MHz | 4 MHz |
| Prescaler after reset | On, /6 | Off |

## References

- Datasheet DS40002287A: CLKCTRL, Fuses and Electrical Characteristics
- [iotn412.md](./iotn412.md)

List the register and bit names available to the assembler:

```fish
avr-gcc -mmcu=attiny412 -E -dM -include avr/io.h -x c /dev/null | grep CLKCTRL_
```
````

## What changed

- **Oscillator selection:** it's now a fuse. The old doc set it through `OSCHFCTRLA` [^3], which isn't in the ATtiny412's register list [^1].
- **Assembly constants:** the old examples used `_gc` names [^3]. Those are C enums [^1], so they fail in assembly on either chip.
- **CCP details:** the window is four instructions, not four cycles, and the `cli` example is gone.
- **Measuring the clock:** I replaced the `CLKOUT` advice with a pin-toggle test. I believe `CLKOUT` is on PB5, which the 8-pin package doesn't have.

The datasheet download timed out this time. The PDIV codes and addresses come from the avr-libc header, but the **CCP timing, interrupt behavior and `CLKOUT` pin** are from memory. Check those three against the copy in your `documentation/` folder.

`Library/clocks.S` still has the AVR64DD32 code [^2], so it won't build for this chip until it's changed to match.

**References**

[^1]: [raw.githubusercontent.com](https://raw.githubusercontent.com/avrdudes/avr-libc/main/include/avr/iotn412.h) (61%)
[^2]: [raw.githubusercontent.com](https://raw.githubusercontent.com/lkoepsel/ATtiny412/main/Library/clocks.S) (21%)
[^3]: [raw.githubusercontent.com](https://raw.githubusercontent.com/lkoepsel/ATtiny412/main/docs/ChangingClockFrequency.md) (19%)