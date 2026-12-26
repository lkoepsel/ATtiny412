; =============================================================
; main  –  Blink the user LED on PF5 at ~7.6 Hz (≈65.5 ms on / 65.5 ms off)
; Target : AVR64DD32 @ 4 MHz
; Board  : AVR64DD32 Curiosity Nano — LED0 is wired to PF5 (pin 5L)
; Program is designed to be the most simple version,
; it does use registers for names and delay macros
; =============================================================

#include <avr/io.h>
#include "registers.S"

; -------------------- Interrupt vector table --------------------
; Section, "vectors" containing allocatable, executable code, "ax",
; @type, progbits (default), section contains data to be written
; As no interrupts enabled, only vector 0/RESET is required
.section .vectors, "ax", @progbits
.global __vectors
__vectors:
    jmp     reset_handler           ; vector 0  RESET

.section .text

FUNC    reset_handler
reset_handler:                      ; serves as main_setup
    sbi     VPORTA_DIR, LED            ; set PF5 as output

main_loop:
    sbi     VPORTA_IN, LED             ; toggle PF5
    delay_16   0                    ; @0 delay maximum, 65536 ticks
    rjmp    main_loop
ENDFUNC reset_handler

.section .data
.section .bss
