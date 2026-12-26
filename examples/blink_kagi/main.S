#include <avr/io.h>
        .section .text
        .global main
main:   sbi   VPORTA_DIR, 3
        ldi   r16, PORT_PULLUPEN_bm
        sts   PORTA_PIN2CTRL, r16
loop:   sbi   VPORTA_IN, 3          ; writing 1 to IN toggles the pin
        ldi   r18, lo8(333333)      ; about 0.5 s at 3.33 MHz
        ldi   r19, hi8(333333)
        ldi   r20, hlo8(333333)
1:      subi  r18, 1
        sbci  r19, 0
        sbci  r20, 0
        brne  1b
        sbic  VPORTA_IN, 2          ; low = pressed
        rjmp  loop
        ldi   r16, 0xD8             ; software reset into bootloader
        ldi   r17, RSTCTRL_SWRE_bm
        out   CPU_CCP, r16
        sts   RSTCTRL_SWRR, r17
2:      rjmp  2b
