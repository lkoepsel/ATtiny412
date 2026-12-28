# ATtiny412: Circuit Diagrams

## Updated Simplified Diagram
**Correction first:** my earlier answers called PA1/PA2 the default USART0 pins, and that was wrong. The datasheet lists TxD on PA6 (pin 2) and RxD on PA7 (pin 3), and marks PA1/PA2 as the alternate positions that need PORTMUX [^1][^2]. The wiring diagram below moves the UART to pins 2 and 3 so it works with the reset defaults.

## ATtiny412 pinout

```
                   ATtiny412
                 ┌───────────┐
         VDD ──1─┤           ├─8── GND
     PA6/TxD ──2─┤           ├─7── PA3/SCK/EXTCLK
     PA7/RxD ──3─┤           ├─6── PA0/UPDI/RESET
PA1/MOSI/SDA ──4─┤           ├─5── PA2/MISO/SCL
                 └───────────┘
```

Pin numbers and functions are from the SOIC-8 multiplexing table in the datasheet [^1].

## Wiring for your setup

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

| Signal | ATtiny412 pin | Snap | Atmel-ICE AVR port |
|---|---|---|---|
| UPDI | 6 (PA0) | 4 | 3 |
| VTG | 1 (VDD) | 2 | 4 |
| GND | 8 | 3 | 2 |

Two things to keep in mind:

- **If you already wired PA1/PA2:** either move the two wires to pins 2 and 3, or select the alternate position in your code with `PORTMUX_USART0_ALTERNATE_gc` [^3]. I believe that bit lives in `PORTMUX.CTRLB`, but I did not confirm the register name this session.
- **TxD direction:** in a bare assembly program you must set the TxD pin (PA6 here) as an output in `PORTA.DIR` yourself; the USART does not do it for you.

**References**

[^1]: [ATtiny212/412 tinyAVR® 1-series Introduction](https://ww1.microchip.com/downloads/en/DeviceDoc/ATtiny212-412-DataSheet-DS40001911B.pdf) (49%)
[^2]: [ATtiny212/214/412/414/416 tinyAVR® 1-series Introduction](https://ww1.microchip.com/downloads/aemDocuments/documents/MCU08/ProductDocuments/DataSheets/ATtiny212-214-412-414-416-DataSheet-DS40002287A.pdf) (16%)
[^3]: [megaavr/extras/ioheaders/iotn412.h at master · SpenceKonde/megaTinyCore](https://github.com/SpenceKonde/megaTinyCore/blob/master/megaavr/extras/ioheaders/iotn412.h) (35%)

## Adding Serial Port
## Adding the USB-to-serial cable

The cable connects with three wires, and the data lines cross over: the cable's TX goes to the chip's RxD, and the cable's RX goes to the chip's TxD.

```
  USB-to-TTL cable                         ATtiny412
 ┌─────────────┐                         ┌───────────┐
 │ red   (5 V) ├─ n/c        +3.3 V ───1─┤ VDD   GND ├─8─── GND
 │ white (RX)  ├───────────────────────2─┤ PA6   PA3 ├─7─── spare
 │ green (TX)  ├───── R2 1 k ──────────3─┤ PA7   PA0 ├─6─── probe UPDI
 │ black (GND) ├─ GND         spare ───4─┤ PA1   PA2 ├─5─── spare
 └─────────────┘                         └───────────┘

  +3.3 V = power adapter (and probe VTG sense)
  GND    = adapter GND, cable black, probe GND, all joined
  C1 100 nF between pin 1 and pin 8, close to the chip
```

| Cable wire | Function | Connects to |
|---|---|---|
| Red | 5 V from USB | Nothing; insulate the pin |
| Black | Ground | GND (pin 8) |
| White | RX into the USB port | Pin 2, PA6/TxD |
| Green | TX out of the USB port | Pin 3, PA7/RxD, through R2 |

The wire functions and the 3.3 V logic level are from Adafruit's product page [^1].

R2 is optional. The cable's TX idles high, so if the cable is plugged in while the adapter is off, it can back-power the chip through the RxD pin. The 1 kΩ limits that current.

## On the Pi (fish)

Current cables use a CP2102 chip [^1], which normally appears as `/dev/ttyUSB0`.

```fish
# Find the port
ls /dev/ttyUSB*

# One-time: allow your user to open serial ports, then log out and back in
sudo usermod -aG dialout $USER

# Open a terminal at 9600 baud (exit with Ctrl-A then Ctrl-X)
picocom -b 9600 /dev/ttyUSB0
```

## Echo test in assembly

This echoes every character you type, which checks both directions. I have not assembled or run it, so treat it as a starting point.

```asm
#include <avr/io.h>

#define BAUD_9600 1389          /* 64 * 3333333 / (16 * 9600) */

        .section .text
        .global main
main:
        ldi   r16, PIN6_bm              /* PA6 (TxD) must be an output */
        sts   PORTA_DIRSET, r16
        ldi   r16, lo8(BAUD_9600)
        sts   USART0_BAUDL, r16
        ldi   r16, hi8(BAUD_9600)
        sts   USART0_BAUDH, r16
        ldi   r16, USART_TXEN_bm | USART_RXEN_bm
        sts   USART0_CTRLB, r16

loop:   lds   r17, USART0_STATUS        /* wait for a received byte */
        sbrs  r17, USART_RXCIF_bp
        rjmp  loop
        lds   r16, USART0_RXDATAL
tx:     lds   r17, USART0_STATUS        /* wait for transmit buffer empty */
        sbrs  r17, USART_DREIF_bp
        rjmp  tx
        sts   USART0_TXDATAL, r16       /* echo it back */
        rjmp  loop
```

```fish
avr-gcc -mmcu=attiny412 -ggdb3 -o echo.elf echo.S
```

Notes on the code:

- **Baud value:** the chip starts at 3.33 MHz (20 MHz oscillator divided by 6) [^2]. The register value is 64 × f_CLK / (16 × baud) [^3], which gives 1389 for 9600 baud.
- **Header names in assembly:** use the flat names (`USART0_BAUDL`, `PORTA_DIRSET`) and the `_bm`/`_bp` masks. I believe the `_gc` enum values are C-only and won't work in a `.S` file.
- **Comments:** use `/* */` in `.S` files, because the C preprocessor can trip on apostrophes in `;` comments.
- **Alternate pins:** the register I was unsure of last time is `PORTMUX_CTRLB`; writing `PORTMUX_USART0_bm` to it moves the UART to PA1/PA2 [^4]. You don't need it with this wiring.

**References**

[^1]: [USB to TTL Serial Cable - Debug / Console Cable for Raspberry Pi : Adafruit Industries, Unique & fun DIY electronics and kits](https://www.adafruit.com/product/954) (24%)
[^2]: [Getting Started with the tinyAVR 1-series](https://ww1.microchip.com/downloads/en/DeviceDoc/40001949B.pdf) (7%)
[^3]: [24.3.2.2.1 The Fractional Baud Rate Generator](https://onlinedocs.microchip.com/oxy/GUID-9175774B-9B45-45D7-A62D-28F07E411073-en-US-4/GUID-B48A617D-A912-430B-A8FD-98B0F38C8411.html) (67%)
[^4]: [Attempting to take over TCD0 on a AT412. Why do I fail? · SpenceKonde/megaTinyCore · Discussion #494 · GitHub](https://github.com/SpenceKonde/megaTinyCore/discussions/494) (2%)

## Recommended: take 3.3 V from the Raspberry Pi header

The ATtiny412 runs from 1.8 V to 5.5 V [^1], so the Pi's 3V3 pin can power it directly, with no regulator on your board. The cable's red wire is 5 V straight from USB, while its RX/TX pins are 3.3 V logic [^2], so leave red unconnected.

```
 Raspberry Pi 40-pin header                      ATtiny412 (SOIC-8)
 pin 1 (3V3) ────────────────┬───────────────── 1 VDD
                         C1 100 nF (at the chip)
 pin 6 (GND) ────────────────┴────────┬──────── 8 GND
                                      │
 Adafruit cable                       │
 black (GND) ─────────────────────────┘
 red   (5 V) ── NOT CONNECTED (tape or heat-shrink the pin)

 J1, UART position:
 green (cable TX) ───────────────────────────── 5 PA2 (RXD)
 white (cable RX) ───────────────────────────── 4 PA1 (TXD)

 J2, UPDI position:
 white (cable RX) ────────────┬──────────────── 6 PA0 (UPDI)
 green (cable TX) ── R1 4.7k ─┘
```

| Ref | Part | Purpose |
|---|---|---|
| C1 | 100 nF ceramic | Decoupling, close to pins 1 and 8 |
| C2 (optional) | 1–10 µF | Bulk capacitor if the jumper wires are long |
| R1 | 4.7 kΩ | Joins cable TX to cable RX for SerialUPDI |
| J1 | 4-pin header | VCC, GND, RXD, TXD |
| J2 | 4-pin header | UPDI direct, UPDI via R1, GND, VCC |

Notes on the circuit:

- **Supply current:** Raspberry Pi has never published a maximum for the 3V3 header pin, and it differs by model [^3]. This is my estimate rather than a sourced figure, but an ATtiny412 plus an LED or two draws only a few mA, so keep other loads on that rail small.
- **Programming connection:** the cable's RX wire becomes the UPDI line, and the resistor sits between TX and RX, not in series with the UPDI pin [^4].
- **If programming is flaky:** replace R1 with a small Schottky diode (BAT43 or BAT54, band toward cable TX) plus about 470 Ω in series. That guide prefers the diode and says a silicon diode will not work [^4][^4].
- **Keep PA0 clean:** no capacitor, LED or other load on the UPDI pin.
- **Clock speed:** below 4.5 V the guaranteed maximum is 10 MHz (from 2.7 V) [^1], so don't switch to the full 20 MHz at 3.3 V.

One correction to my earlier answer: the current Adafruit cable uses a CP2102, not an FTDI chip [^2], so the FTDI latency-timer step doesn't apply. The CP2102 supports the parity and 2 stop bits that UPDI needs [^5].

## Other ways to avoid an LDO

| Source | How | Caveat |
|---|---|---|
| Curiosity Nano VTG pin | VTG and GND to the ATtiny412; factory default is 3.3 V [^6] | It is an LDO, just not one you build. Never connect it together with the Pi's 3V3. |
| 2 × AA cells (about 3 V) | Battery to VDD/GND, cable black to GND | Add about 1 kΩ in series with RXD, because the 3.3 V signal can exceed the VDD + 0.2 V input limit as the cells sag [^1]. |
| Two series silicon diodes from the red wire | 5 V drops to roughly 3.6–4 V | Unregulated and load-dependent, and TXD would then exceed 3.3 V into the cable. Adafruit doesn't say the inputs are 5 V tolerant, so I'd avoid this. |

## Commands (fish)

These use standard avrdude options; I couldn't pull up the avrdude manual in this session to check them against it.

```fish
# Cable on J2: confirm the UPDI link
avrdude -c serialupdi -p t412 -P /dev/ttyUSB0 -b 57600 -v

# Flash
avrdude -c serialupdi -p t412 -P /dev/ttyUSB0 -b 57600 -U flash:w:main.hex:i

# Move green/white to J1, then open a terminal
picocom -b 9600 /dev/ttyUSB0
```

## Debugging with PyAvrOCD

The cable can program the chip but cannot debug it: PyAvrOCD's probe list does not include SerialUPDI [^7]. It does support the Curiosity Nano's nEDBG used stand-alone on other UPDI targets, as well as Snap and Atmel-ICE [^7].

That is why J2 has a direct UPDI pin and a VCC pin. To use the Nano as the probe:

1. Cut the debugger straps on the bottom of the Nano, which Microchip requires before using it on an external target (they can be re-bridged with solder) [^6].
2. Connect DBG0 to J2 "UPDI direct", GND to GND, and VTG to VCC [^6][^6].
3. If the Pi is powering the ATtiny412, tie the Nano's VOFF pin to GND so its regulator is off; otherwise disconnect the Pi's 3V3 and let VTG power the target [^6].

**References**

[^1]: [ATtiny212/ATtiny412 Complete](https://ww1.microchip.com/downloads/en/DeviceDoc/ATtiny212-412-DataSheet-DS40001911B.pdf) (14%)
[^2]: [USB to TTL Serial Cable - Debug / Console Cable for Raspberry Pi : Adafruit Industries, Unique & fun DIY electronics and kits](https://www.adafruit.com/product/954) (1%)
[^3]: [What is the maximum current from 3.3V on header? - Raspberry Pi Forums](https://forums.raspberrypi.com/viewtopic.php?t=286970) (1%)
[^4]: [AVR-Guidance/UPDI/jtag2updi.md at master · SpenceKonde/AVR-Guidance · GitHub](https://github.com/SpenceKonde/AVR-Guidance/blob/master/UPDI/jtag2updi.md) (25%)
[^5]: [Rev. 1.8 1/17 | Copyright © 2017 by Silicon Laboratories | CP2102/9 CP2102/9](https://www.silabs.com/documents/public/data-sheets/CP2102-9.pdf) (1%)
[^6]: [AVR64DD32 Curiosity Nano Hardware User Guide](https://ww1.microchip.com/downloads/aemDocuments/documents/MCU08/ProductDocuments/UserGuides/AVR64DD32CNANO-Prel-HW-UserGuide-DS50003323.pdf) (45%)
[^7]: [Debug probes - PyAvrOCD](https://pyavrocd.io/v2.1/supported-debuggers/) (13%)

## Initial Circuit Diagram

A minimal ATtiny412 board with two ways in from the same 4-wire Adafruit-style cable:

- **J1** – power + UART (used for normal serial traffic)
- **J2** – SerialUPDI programming (used only when flashing)

The important design decision: the Adafruit USB-to-TTL cable's RX/TX pins are **3.3 V logic** while its power wire is **5 V** [^1][^2]. So run the ATtiny412 at 3.3 V (from a small LDO fed by the red wire). At VDD = 5 V the AVR's input-high threshold (0.7 × VDD = 3.5 V) is above the FTDI's 3.3 V output, so a 5 V target is marginal; 3.3 V is the clean choice.

---

## Pinout used (ATtiny412, SOIC‑8) [^3]

| Pin | Name | Use here |
|---|---|---|
| 1 | VDD | 3.3 V supply, 100 nF to GND |
| 2 | PA6 | spare (ALT TXD) |
| 3 | PA7 | spare (ALT RXD) |
| 4 | PA1 | **TXD** (USART0 default) |
| 5 | PA2 | **RXD** (USART0 default) |
| 6 | PA0/RESET/UPDI | **UPDI** (programming) |
| 7 | PA3 | spare |
| 8 | GND | ground |

USART0 defaults to TXD = PA1, RXD = PA2, so no PORTMUX changes are needed for the UART. [^3]

---

## Schematic

```
        CABLE WIRE            BOARD
   ┌──────────────────────────────────────────────────────────────────────┐

   red  5 V ──► J1.1 ──┬── VIN ──► U1 (MCP1700-3302E, SOT-23)
                       │             3 = VIN, 2 = VOUT, 1 = GND
                      ═╧═ C1 1 µF                    │
                       │                             ├──► VCC (3.3 V)
                      GND                           ═╧═ C2 1 µF  +  C3 100 nF
                                                      │         (C3 right at pin 1)
                                                      │
   black GND ─► J1.2 ────────────── GND ──────────────┴──────────────────┐
                                                                         │
   ┌─────────────────────── ATtiny412 (SOIC-8) ───────────────────────┐  │
   │  1 VDD  ◄── VCC + 100 nF                                            │
   │  2 PA6  ── spare                                                    │
   │  3 PA7  ── spare                                                    │
   │  4 PA1  ── TXD ──► J1.4 (goes to cable WHITE = cable RX)            │
   │  5 PA2  ── RXD ◄── J1.3 (comes from cable GREEN = cable TX)         │
   │  6 PA0  ── UPDI ──┬──► J2.1  (cable WHITE = adapter RX, direct)     │
   │                   └── R1 4.7 k ──► J2.2 (cable GREEN = adapter TX)  │
   │  7 PA3  ── spare                                                    │
   │  8 GND  ── GND ◄────────────────────────────────────────────────────┘
   └──────────────────────────────────────────────────────────────────────┘

   J2.3 = GND   (cable black, or just rely on J1.2 — grounds are common)
```

### Bill of materials

| Ref | Part | Notes |
|---|---|---|
| U1 | MCP1700‑3302E (SOT‑23) | 250 mA LDO; pin 1 = GND, pin 2 = VOUT, pin 3 = VIN [^4] |
| C1, C2 | 1 µF ceramic | LDO in/out |
| C3 | 100 nF ceramic | Decoupling, at pin 1 |
| R1 | 4.7 k | UPDI TX injection (see below) |
| R2 (optional) | 220–470 Ω | In series with the UPDI pin (optional protection) [^5] |
| J1 | 4‑pin 0.1" header | VIN, GND, RXD, TXD |
| J2 | 3‑pin 0.1" header | UPDI‑RX, UPDI‑TX(4.7k), GND |

If you already have a regulated 3.3 V rail elsewhere, delete U1/C1/C2 and **leave the red wire disconnected** (GND must still be shared).

---

## Wiring the cable

**UART mode (J1)** — the cable's white wire is "RX into the USB port", i.e. the cable's *input*:

| Cable wire | Connect to | ATtiny pin |
|---|---|---|
| red | J1.1 (VIN) | — |
| black | J1.2 (GND) | pin 8 |
| green (TX out of cable) | J1.3 (RXD) | pin 5, PA2 |
| white (RX into cable) | J1.4 (TXD) | pin 4, PA1 |

**SerialUPDI mode (J2)** — same cable, two signal wires moved over:

| Cable wire | Connect to | Result |
|---|---|---|
| white (adapter RX) | J2.1 | straight to PA0/UPDI — this node *is* the UPDI line [^b66605#236][^5] |
| green (adapter TX) | J2.2 | through R1 4.7 k to PA0 |
| black | J2.3 (or J1.2) | common ground |
| red | J1.1 | 3.3 V to the target — the target **must** be powered during programming |

The 4.7 k resistor goes **between** adapter TX and adapter RX — it is not a series resistor in the UPDI line. If your adapter already has a 1–2.2 k resistor in series with TX (common on CH340 boards) use a Schottky diode (anode at RX, band/cathode at TX) instead, or size the external resistor so the total is 4.7 k. [^b66605#236][^5]

Optional convenience: if you want to keep one cable plugged in permanently, replace the two headers' signal pins with a 2×2 jumper block (or a DPDT switch) that routes green/white to either PA1/PA2 or the UPDI network.

Optional second programmer port: add a 3‑pin header with (GND, PA0, VCC) for a "real" UPDI programmer (Microchip Snap/Curiosity, or an Arduino running jtag2updi) — that one needs no resistor at all.

---

## Things that bite people

- **Don't put anything on PA0.** No decoupling cap, no LED, no pull‑up — capacitance or an LED load on that pin swamps the UPDI signal (the AVR pin drivers are weak). [^b66605#259]
- **Keep UPDI enabled.** The ATtiny412 ships with PA0 = UPDI (factory default). If you set the `RSTPINCFG` fuse to RESET or GPIO, UPDI moves to 12 V HV programming and this simple hookup stops working.
- **FTDI latency timer:** set it from 16 ms to 1 ms in Device Manager (Windows) or `/sys/bus/usb-serial/devices/ttyUSB0/latency_timer` (Linux), otherwise uploads crawl. [^b66605#251]
- **Adapter must do parity + 2 stop bits** — the UPDI protocol needs it; the FTDI-based Adafruit cable does, but chips like MCP2200/MCP2221 cannot be used. [^b66605#256]
- **Toolchain:** in Arduino IDE use megaTinyCore and pick *"SerialUPDI – 4.7 kΩ resistor"* (or the Schottky variant) as the programmer; then just Upload with the cable on J2 and move the wires to J1 to talk UART.
- The cable has only 4 wires (no DTR/RTS), so there's no auto-reset pin — none is needed for UPDI on this part.

**References**

[^1]: [USB to TTL Serial Cable - Debug / Console](https://media.digikey.com/pdf/Data%20Sheets/Adafruit%20PDFs/954_Web.pdf) (9%)
[^2]: [Cables, USB Cables, USB to Serial Adapter Products Category on Adafruit ...](https://www.adafruit.com/category/556) (3%)
[^3]: [ATtiny212 / ATtiny412 Complete](https://ww1.microchip.com/downloads/en/DeviceDoc/40001911A.pdf) (12%)
[^4]: [MCP1700 - Low Quiescent Current LDO](https://www.microchip.com/content/dam/mchp/documents/APID/ProductDocuments/DataSheets/MCP1700-Data-Sheet-20001826F.pdf) (15%)
[^5]: [AVR-Guidance/UPDI/jtag2updi.md at master · SpenceKonde/AVR-Guidance · GitHub](https://github.com/SpenceKonde/AVR-Guidance/blob/master/UPDI/jtag2updi.md) (62%)