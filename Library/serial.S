; ====================================================================
;  ; AVR64DD32 
;       init_serial   - configure USART0 on the Curiosity Nano CDC pins
;       char_write       - transmit one byte (in r24), blocking
;       word_write       - transmit two bytes (in r25/r24), blocking
;       flash_write     - transmit a zero-terminated string (Z -> flash)
;       char_read       - receive one byte (returns in r24), blocking
; Target : AVR64DD32 (Curiosity Nano)
; Clock  : see F_CPU note below -- baud value depends on it
; Toolchain: avr-as / avr-ld  (GNU Binutils for AVR)
;
;  The Curiosity Nano wires the USB CDC virtual COM port to USART0:
;       PD4 = USART0 TX,  PD5 = USART0 RX
;  BUT these are USART0's ALTERNATE pins, so PORTMUX must route USART0
;  to them. Skipping the PORTMUX step is the #1 cause of "no output".
;
;  On the RPi, the port appears as /dev/ttyACM0 (or ACM1). Talk to it with:
;       tio /dev/ttyACM0        (or screen / picocom), 8N1, baud below.
; ====================================================================

#include <avr/io.h>

; --------------------------------------------------------------------
;  CLOCK + BAUD
;  BAUD register = (64 * F_CPU) / (16 * baud) = (4 * F_CPU) / baud
;
;  Pick ONE matching your actual main clock:
;    4 MHz  (post-reset default):   9600 -> 1667 (0x0683)   [recommended]
;   24 MHz  (after CLKCTRL bump) : 115200 ->  833 (0x0341)   [low error]
;
;  Defaults below: 4 MHz / 9600 baud. Change BAUD_VAL to match your setup.
; --------------------------------------------------------------------
#define BAUD_VAL  3333 // 8 MHz, 9600 baud  
;#define BAUD_VAL    278   // 8 MHz, 115200 baud 
#define TX_PIN      PA6
#define RX_PIN      PA7

.macro print text_msg
    ldi     Z_30_lo, lo8(\text_msg)
    ldi     Z_31_hi, hi8(\text_msg)
    rcall   flash_write
.endm

.macro prt_space
    ldi     char_24, 0x20
    rcall   char_write
    
.endm

; ====================================================================
;  TEXT SECTION
; ====================================================================
.section .text

; ---------- Registers and Values ----------------
; r24                           ; char register - byte to send / received byte
; r16                           ; temp register - scratch
; Z (Z_31_hi:Z_30_lo)                   ; flash pointer for flash_write

; --------------------------------------------------------------------
;  init_serial - set up USART0 on PD4/PD5 via PORTMUX, 8N1, TX+RX enabled
; --------------------------------------------------------------------
.global init_serial
FUNC init_serial
    ; --- 1. PA6 (TX) as output; PA7 (RX) stays input (default) ---
    ldi     temp_16, (1 << TX_PIN | 1 << LED)       
    sts     PORTA_DIRSET, temp_16
    sbi     VPORTA_OUT, TX_PIN      ; set TX high, to avoid garbage char
    sbi     VPORTA_OUT, LED

    ; --- 2. Baud rate: 16-bit write, low then high ---
    ldi     temp_16, lo8(BAUD_VAL)
    sts     USART0_BAUDL, temp_16
    ldi     temp_16, hi8(BAUD_VAL)
    sts     USART0_BAUDH, temp_16

    ; --- 3. Enable transmitter and receiver ---
    ;     USART0.CTRLB: TXEN and RXEN bits.
    ldi     temp_16, (1 << USART_TXEN_bp) | (1 << USART_RXEN_bp)
    sts     USART0_CTRLB, temp_16

    ; CTRLC defaults to async 8N1 (0x3) at reset, so no write needed

    ret
ENDFUNC init_serial
; --------------------------------------------------------------------
;  char_write - send the byte in r24, waiting until the data register is free
; --------------------------------------------------------------------
.global char_write
FUNC char_write
    ; --- wait for DREIF (data register empty) in USART0.STATUS ---
1:
    lds     temp_16, USART0_STATUS
    sbrs    temp_16, USART_DREIF_bp     ; skip next when DRE flag set (ready)
    rjmp    1b
    ; --- write the byte; this clears DREIF and starts transmission ---
sending:
    sbi     VPORTA_IN, LED      ; toggle LED
    sts     USART0_TXDATAL, char_24

    ;lds     temp_16, USART0_STATUS
    ;sbrc    temp_16, USART_TXCIF_bp     ; skip next, TXCIF flag clear (tx complete)

    ret
; --------------------------------------------------------------------
ENDFUNC char_write

; write a word (passed in r25/r24, per AVR-GCC ABI) to the serial port
.global word_write
FUNC word_write
    push    char_24
    mov     char_24, r25
    rcall   char_write
    pop     char_24
    rcall   char_write
    ret
ENDFUNC word_write

; --------------------------------------------------------------------
;  flash_write - send a zero-terminated string from FLASH (Z points to it)
;              Uses lpm with post-increment, like the tiny13 LPM pattern.
; --------------------------------------------------------------------
.global flash_write
FUNC flash_write
1:
    lpm     char_24, Z+                 ; load next char from flash, advance Z
    cpi     char_24, 0                  ; null terminator?
    breq    2f                      ; yes -> done
    rcall   char_write                 ; no  -> send it
    rjmp    1b
2:
    ret
ENDFUNC flash_write

; --------------------------------------------------------------------
;  char_read - block until a byte arrives, return it in r24
; --------------------------------------------------------------------
.global char_read
FUNC char_read
    ; --- wait for RXCIF (receive complete) in USART0.STATUS ---
1:
    lds     temp_16, USART0_STATUS
    sbrs    temp_16, USART_RXCIF_bp     ; skip when receive-complete flag set
    rjmp    1b
    ; --- read the received byte (clears RXCIF) ---
    lds     char_24, USART0_RXDATAL
    ret
ENDFUNC char_read

; --------------------------------------------------------------------
;  tx_test - use to generate a sq wave of 4.8kHz at 9600 baud to test TX pin
; --------------------------------------------------------------------
FUNC tx_test
    ldi     char_24, 'U'
    rcall   char_write
    rjmp    tx_test
ENDFUNC tx_test

; --------------------------------------------------------------------
;  rx_test - use to determine if RX pin is working
;   hi then lo: signal reaching chip, functioning properly
;   stays high: typing isn't reaching RX pin
;   Low immediately: circuit problem
; --------------------------------------------------------------------
FUNC rx_test
    sbi   VPORTA_OUT, LED      ; pin 4 high
1:  sbic  VPORTA_IN, RX_PIN    ; skip next when PA7 goes low
    rjmp  1b
    cbi   VPORTA_OUT, LED      ; saw a low: pin 4 goes low and stays
2:  rjmp  2b
ENDFUNC rx_test

; ====================================================================
;  DATA / BSS
; ====================================================================
.section .data
.section .bss
