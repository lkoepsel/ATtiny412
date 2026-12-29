; =============================================================
; clocks.S - Change the system clock freq on the ATtiny412
; Default : 3.333 MHz (20 MHz / 6 prescaler)
; Target  : 8 MHz (16 MHz / 2 prescaler)
; Requires the 16 MHz oscillator fuse, set once per chip:
; avrdude -c atmelice_updi -P usb -p t412 -U fuse2:w:0x01:m
; =============================================================

#include <avr/io.h>
#include "registers.S"

// Use // for comments on #define lines, never ;
#define CCP_IOREG   0xD8    // key for protected I/O registers
#define PDIV_2X     0x00    // divide by 2
#define PDIV_4X     0x01    // divide by 4
#define PDIV_16X    0x03    // divide by 16

.section .text

.global set_1M
set_1M:                                 ; 16 MHz / 16
    ldi   temp_17, (PDIV_16X << CLKCTRL_PDIV_gp) | CLKCTRL_PEN_bm
    rjmp  set_clock

.global set_4M
set_4M:                                 ; 16 MHz / 4
    ldi   temp_17, (PDIV_4X << CLKCTRL_PDIV_gp) | CLKCTRL_PEN_bm
    rjmp  set_clock

.global set_8M
set_8M:                                 ; 16 MHz / 2
    ldi   temp_17, (PDIV_2X << CLKCTRL_PDIV_gp) | CLKCTRL_PEN_bm

set_clock:                              ; temp_17 = MCLKCTRLB value
    ldi   temp_16, CCP_IOREG
    out   CPU_CCP, temp_16              ; unlock for 4 instructions
    sts   CLKCTRL_MCLKCTRLB, temp_17
    ret

.type   d_100cycles, @function
d_100cycles:
    sbi   VPORTA_DIR, LED               ; LED as output

d_100_loop:
    sbi   VPORTA_IN, LED                ; toggle LED every 100 cycles
    nop
    ldi   temp_20, 32
delay_100:
    dec   temp_20
    brne  delay_100
    rjmp  d_100_loop

.section .data
.section .bss
