#include <avr/io.h>

/* The _gc names in the header are C enums, so asm needs literals */
#define KEY_SPM     0x9D
#define KEY_IOREG   0xD8
#define CMD_ERWP    0x03            /* page erase + write */
#define WDT_8MS     0x01
#define WDT_8S      0x0B

#define APP_START   0x200           /* BOOTEND (2) * 256 */
#define BAUD        115200
/* Reset clock is OSC/6. BAUD reg = 64*f/(16*baud), rounded */
#define BAUD_20     (((20000000/6)*4 + BAUD/2) / BAUD)
#define BAUD_16     (((16000000/6)*4 + BAUD/2) / BAUD)

#define STK_OK      0x10
#define STK_INSYNC  0x14
#define STK_EOP     0x20

/* r16 = data, r17 = scratch, r18 = count, r20 = WDT period, Y = address */

        .section .text
        .global boot
boot:
        lds   r16, RSTCTRL_RSTFR
        tst   r16
        brne  1f
        ; No reset flags: code ran wild into 0x0000. Reset cleanly.
        ldi   r17, KEY_IOREG
        ldi   r18, RSTCTRL_SWRE_bm
        out   CPU_CCP, r17
        sts   RSTCTRL_SWRR, r18
0:      rjmp  0b

1:      sbrc  r16, RSTCTRL_WDRF_bp  ; watchdog reset: go to app
        rjmp  start_app
        mov   r17, r16
        andi  r17, (RSTCTRL_PORF_bm | RSTCTRL_EXTRF_bm | RSTCTRL_SWRF_bm | RSTCTRL_UPDIRF_bm)
        brne  start_boot

start_app:
        sts   RSTCTRL_RSTFR, r16    ; write 1s to clear flags
        out   GPIOR0, r16           ; pass reset cause to app
        ldi   r30, lo8(APP_START/2) ; ijmp takes a word address
        ldi   r31, hi8(APP_START/2)
        ijmp

start_boot:
        ldi   r16, PIN6_bm
        sts   PORTA_OUTSET, r16     ; TX idles high
        sts   PORTA_DIRSET, r16
        ldi   r16, PORT_PULLUPEN_bm
        sts   PORTA_PIN7CTRL, r16   ; stop RX floating

        ldi   r16, BAUD_20
        lds   r17, FUSE_OSCCFG
        sbrs  r17, 1                ; FREQSEL: 2 = 20 MHz, 1 = 16 MHz
        ldi   r16, BAUD_16
        sts   USART0_BAUD, r16      ; low byte first
        ldi   r16, 0
        sts   USART0_BAUD+1, r16
        ldi   r16, (USART_RXEN_bm | USART_TXEN_bm)
        sts   USART0_CTRLB, r16     ; 8N1 is the reset default

        ldi   r20, WDT_8S
        rcall wdt_set

; ---------- command loop (left only by watchdog reset) ----------
next:   rcall getch
        cpi   r16, 0x41             ; A: get parameter
        breq  get_param
        cpi   r16, 0x42             ; B: set device
        breq  set_device
        cpi   r16, 0x45             ; E: set device ext
        breq  set_ext
        cpi   r16, 0x56             ; V: universal
        breq  universal
        cpi   r16, 0x55             ; U: load address
        breq  load_addr
        cpi   r16, 0x51             ; Q: leave programming
        breq  leave
        cpi   r16, 0x75             ; u: read signature
        breq  read_sig
        cpi   r16, 0x64             ; d: program page
        breq  prog_page
        cpi   r16, 0x74             ; t: read page
        breq  read_page
        rcall eop                   ; anything else: just agree
        rjmp  ok
send_ok:
        rcall putch
ok:     ldi   r16, STK_OK
        rcall putch
        rjmp  next

get_param:
        rcall getch
        rcall eop
        ldi   r16, 0x03             ; generic answer, also our version
        rjmp  send_ok

set_device:
        ldi   r18, 20
        rjmp  skip
set_ext:
        ldi   r18, 5
skip:   rcall getch
        dec   r18
        brne  skip
        rcall eop
        rjmp  ok

universal:
        ldi   r18, 4
1:      rcall getch
        dec   r18
        brne  1b
        rcall eop
        ldi   r16, 0
        rjmp  send_ok

load_addr:                          ; byte address, low byte first
        rcall getch
        mov   r28, r16
        rcall getch
        mov   r29, r16
        rcall eop
        rjmp  ok

leave:  ldi   r20, WDT_8MS          ; reset into app shortly
        rcall wdt_set
        rcall eop
        rjmp  ok

read_sig:
        rcall eop
        lds   r16, SIGROW_DEVICEID0
        rcall putch
        lds   r16, SIGROW_DEVICEID1
        rcall putch
        lds   r16, SIGROW_DEVICEID2
        rjmp  send_ok

read_page:
        rcall header
        rcall eop
1:      ld    r16, Y+
        rcall putch
        dec   r18
        brne  1b
        rjmp  ok

prog_page:
        rcall header
1:      rcall getch
        st    Y+, r16               ; fills the page buffer
        dec   r18
        brne  1b
        rcall eop
        ldi   r17, KEY_SPM
        ldi   r16, CMD_ERWP
        out   CPU_CCP, r17          ; unlocks the next 4 instructions
        sts   NVMCTRL_CTRLA, r16
2:      lds   r16, NVMCTRL_STATUS
        andi  r16, (NVMCTRL_FBUSY_bm | NVMCTRL_EEBUSY_bm)
        brne  2b
        rjmp  ok

; ---------- subroutines ----------
header:                             ; length hi, length lo, memory type
        rcall getch                 ; hi is always 0 here
        rcall getch
        mov   r18, r16
        rcall getch
        cpi   r16, 0x46             ; F = flash, otherwise EEPROM
        brne  1f
        ori   r29, hi8(MAPPED_PROGMEM_START)    ; 0x8000
        ret
1:      ori   r29, hi8(EEPROM_START)            ; 0x1400
        ret

getch:  lds   r16, USART0_STATUS
        sbrs  r16, USART_RXCIF_bp
        rjmp  getch
        lds   r17, USART0_RXDATAH   ; error flags before data
        lds   r16, USART0_RXDATAL
        sbrs  r17, USART_FERR_bp    ; wrong baud must not feed the WDT
        wdr
        ret

putch:  lds   r17, USART0_STATUS
        sbrs  r17, USART_DREIF_bp
        rjmp  putch
        sts   USART0_TXDATAL, r16
        ret

eop:    rcall getch
        cpi   r16, STK_EOP
        brne  1f
        ldi   r16, STK_INSYNC
        rjmp  putch
1:      ldi   r20, WDT_8MS          ; out of sync: reset
        rcall wdt_set
2:      rjmp  2b

wdt_set:
        lds   r16, WDT_STATUS
        sbrc  r16, WDT_SYNCBUSY_bp
        rjmp  wdt_set
        ldi   r16, KEY_IOREG
        out   CPU_CCP, r16
        sts   WDT_CTRLA, r20
        ret
