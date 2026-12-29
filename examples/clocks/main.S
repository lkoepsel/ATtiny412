; =============================================================
; main  –  Demonstrate changing clock frequency and 
;          blink on-board LED at 100 clock cycles.
; Target : ATtiny412 @ 8 MHz (default) 100 cycles => 40kHz
; Board  : ATtiny412 SOIC board
; =============================================================

#include <avr/io.h>
#include "registers.S"
#include "clocks.S"

; -------------------- Interrupt vector table --------------------
; No interrupts are enabled, only vector 0/RESET can be taken
.section .vectors, "ax", @progbits
.global __vectors
__vectors:
    jmp     reset_handler           ; vector 0  RESET

.section .text

.type   reset_handler, @function
reset_handler:
    rcall   set_8M         ; set clock frequency
    rjmp    d_100cycles     ; toggle LED pin at 100 cycles

.section .data
.section .bss
