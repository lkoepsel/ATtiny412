; =============================================================
; smc: a four digit RPN calculator (16 bits, unsigned 0-65,535)

; Usage:
; Enter number 0-9999, or an operator +, -, *, or /
; Calculator will use Reverse Polish Notation to calculate
; and will leave result on data_stack (TOS)
; . will print TOS
; Errors:
;   - only one number on stack, restart
;   - divide by zero, restart
;   - empty stack, restart
;   - overflow, result > 65,535, restart
;   - negative, result < 0, restart

; ## Algorithm

; 1. Initialize and clear data (data) stack
; 2. Print title and instructions
; 3. Read character from keyboard
; 4. If operator, load operator vector, check stack for two numbers
; 5.    If so, execute operator vector and push result on stack, if not, error
; 6. If number, push number onto stack
; 7. If ".", check if stack is empty, if not copy TOS to result, if so, error
; 8. Loop back to 3

; Registers:
; r0                ; arithmetic results
; r1                ; arithmetic results and =0
; temp_5            ; temp register r5
; temp_6            ; temp register r6
; temp_7            ; temp register r7
; temp_16           ; temp register r16
; digits_17         ; temp register r17
; temp_18           ; temp register r18
; temp_19           ; temp register r19
; temp_20           ; temp register r20
; temp_21           ; temp register r21
; temp_22           ; temp register r22
; temp_23           ; temp register r23
; char_24           ; char register
; Y r29:r28         ; data_stack pointer
; Z_31_hi/Z_30_lo   ; address of program text to print
; =============================================================

#include <avr/io.h>
#include "clocks.S"
#include "registers.S"
#include "serial.S"

; ====================================================================
; DATA CONSTANTS
; ====================================================================
    .equ SPC,        0x20       ; ' '   (; comments are safe here)
    .equ MULT,       0x2a       ; '*'
    .equ PLUS,       0x2b       ; '+'
    .equ COMMA,      0x2c       ; ','
    .equ MINUS,      0x2d       ; '-'
    .equ PERIOD,     0x2e       ; '.'
    .equ DIV,        0x2f       ; '/'
    .equ ZERO,       0x30       ; '0'
    .equ NINE,       0x39       ; '9'
    .equ QUESTION,    0x3f       ; '?'
    .equ ASCII,      0x30       ; digit-to-ASCII offset
    .equ ONE_NUM,    (data_stack_TOS - 2)
    .equ MAX_DIGITS, 5
    .equ TEN_THOU,   10000
    .equ THOUSAND,   1000
    .equ HUNDRED,    100
    .equ TEN,        10
    .equ IDX_UNKWN,  0
    .equ IDX_EMPTY,  1
    .equ IDX_ONE,    2
    .equ IDX_OVER,   3
    .equ IDX_ZERO,   4
    .equ IDX_NEG,    5
    .equ ERR_COUNT,  6

; ====================================================================
;  INTERRUPT VECTOR TABLE
; ====================================================================
.section .vectors, "ax", @progbits
    jmp     main_setup            ; 0x000  vector 0  RESET
    ; jmp     0                   ; 0x004  vector 1  NMI
    ; jmp     0                   ; 0x008  vector 2  BOD_VLM
    ; jmp     0                   ; 0x00C  vector 3  CLKCTRL
    ; jmp     0                   ; 0x010  vector 4  MVIO_MVIO
    ; jmp     0                   ; 0x014  vector 5  RTC_CNT
    ; jmp     0                   ; 0x018  vector 6  RTC_PIT
    ; jmp     0                   ; 0x01C  vector 7  CCL_CCL
    ; jmp     0                   ; 0x020  vector 8  PORTA_PORT
    ; jmp     0                   ; 0x024  vector 9  TCA0_OVF

; ====================================================================
;  TEXT CONSTANTS SECTION  (Constants for printing titles, prompts, errors)
; ====================================================================
.section .progmem.data,"a",@progbits

TITLE:      .asciz    " \r\n\r\nRPN Math Calculator"
PROMPT1:    .asciz    "   \r\n\t? to print instructions\r\n"

INSTR_1:    .asciz    " \r\n\tEnter numbers (0 - 9999),"
INSTR_2:    .asciz    "   \r\n\tdelimited by a space,"
INSTR_3:    .asciz    "   \r\n\t+, -, *, / to perform operation"
INSTR_4:    .asciz    "   \r\n\t. to print result on stack"
INSTR_5:    .asciz    "   \r\n\t, to print entire stack\r\n"

ERROR:      .asciz    "\r\n !!!ERROR: "
ER_STACK:   .asciz    "Only 1 number on stack"
ER_OVRFL:   .asciz    "Overflow"
ER_NEG:     .asciz    "Negative result"
ER_EMPTY:   .asciz    "Empty stack"
ER_ZERO:    .asciz    "Divide by zero"
ER_UNKWN:   .asciz    "Fatal error"
TENS:
            .word 10000, 1000, 100, 10
            .equ TENS_COUNT, (. - TENS) / 2  ; 4 elements

; ====================================================================
;  TEXT SECTION  (executable code lives here)
; ====================================================================
.section .text

; --------------------------------------------------------------------
; reset_handler – entry point after RESET
; --------------------------------------------------------------------
; --------------------------------------------------------------------
; main – application logic starts here
; --------------------------------------------------------------------
FUNC main_setup
    ; r1 = 0 by convention (zero register); clear status flags
    eor     r1, r1
    out     STATUS, r1
    rcall   set_24M              ; 115200 serial baud requires 24M clock
    rcall   init_serial

; setup data_stack and clear it
; priint title and instrctions to SMC
restart:
    init_datastack              ; use data_stack 
    clear_datastack             ; clear data_stack for easier debugging
    init_datastack              ; reset after clearing stack

    rcall   print_header
ENDFUNC main_setup

FUNC    main
; processing loop to read console
; initialize digit counter to 0 (r17)
; Read character from keyboard
next_char:
    clr     digits_17
next_digit:
    rcall   char_read

; if space, output and check if number was previously entered 
; if digits_17 > 0, space delimits a set of digits to convert
; replace ASCII digits with binary number on data_stack
; otherwise get next char
    mov     temp_16, char_24
    cpi     temp_16, SPC
    brne    not_space

space:
    rcall   char_write
    tst     digits_17
    breq    next_char
    rcall   atoi
    rjmp    next_char

; not a space, check for operator or digit
; ignore all illegal chars
not_space:
    ; input must be >= x2a, "*"
    ; if not, go get another char
    cpi     temp_16, MULT
    brmi    next_digit

chk_qstmark:
    cpi     temp_16, QUESTION
    brne    chk_toohigh
    rcall   print_instr
    rjmp    next_char

    ; input must be <= x39, "9"
    ; if not, go get another char
chk_toohigh:
    cpi     temp_16, NINE + 1
    brsh    next_char

    ; x2c ",", is undefined, while valid, ignore
    ; save data stack pointer to hw_stack
    ; print contents of data stack
    ; restore data stack pointer
    cpi     temp_16, COMMA
    brne    not_comma

comma:
    rcall   check_stack
    rcall   char_write
    push    r29
    push    r28

    ldi     YH, hi8(data_stack_TOS-1)
    ldi     YL, lo8(data_stack_TOS-1)

print_stack:
    rcall   itoa
    sbiw    r28,2

    pop     r5
    pop     r6
    push    r6
    push    r5

    cp      r28, r5     ; compare low byte of Y
    cpc     r29, r6                 ; compare high byte, with borrow
    brlo    end_stack
    rjmp    print_stack                  ; report error

end_stack:
    pop     r28
    pop     r29
    rjmp    next_char

    ; == x2E "."
    ; yes, check if TOS valid (atleast one number on stack)
    ;   yes, print TOS and quit
    ;   no, print error out
not_comma:
    cpi     temp_16, PERIOD
    brne    chk_ad

period:
    rcall   char_write
    rcall   check_stack

    rcall   itoa
    rjmp    next_char

; char_24 contains a valid char (operator or number)
; check which operator (+, -, *, /)
; and put operator vector in Z and execute operation

; ADD operator
; if "+" operator, add vector -> Z
chk_ad:
    cpi     char_24, PLUS
    brne    chk_mi
    ldi     Z_30_lo, lo8(gs(op_ad))
    ldi     Z_31_hi, hi8(gs(op_ad))
    rjmp    valid_op

; MINUS operator
; if "-" operator, minus vector -> Z
chk_mi:
    cpi     char_24, MINUS
    brne    chk_mu
    ldi     Z_30_lo, lo8(gs(op_mi))
    ldi     Z_31_hi, hi8(gs(op_mi))
    rjmp    valid_op

; MULTIPLY operator
; if "*" operator, multiply vector -> Z
chk_mu:
    cpi     char_24, MULT
    brne    chk_di
    ldi     Z_30_lo, lo8(gs(op_mu))
    ldi     Z_31_hi, hi8(gs(op_mu))
    rjmp    valid_op

; DIVIDE operator
; if "/" operator, divide vector -> Z
chk_di:
    cpi     char_24, DIV
    brne    number
    ldi     Z_30_lo, lo8(gs(op_di))
    ldi     Z_31_hi, hi8(gs(op_di))
    rjmp    valid_op

; not an operator, therefore a number
; inc number of digits, output, push onto data_stack
; 5th digit entered is handled same as a space entered
number:
    inc     digits_17
    cpi     digits_17, MAX_DIGITS
    breq    five_digits
    rcall   char_write
    pushd   char_24
    rjmp    next_digit

five_digits:
    dec     digits_17
    ldi     char_24, SPC
    rjmp    space

; operator section, all operators go through this check
; operators require two numbers on data_stack
; if only one number on stack, error out and terminate
; echo operator
; pop stack twice, into temp_6/5 and temp_21/20
; go to operator vector to complete operation
; on return, go get another char
valid_op:
    cpi     r28, lo8(ONE_NUM)       ; compare low byte of Y to first entry on stack
    ldi     temp_16, hi8(ONE_NUM)   ; ldi doesn't change flags
    cpc     r29, temp_16            ; compare high byte with borrow
    brlo    two_nums                ; unsigned Y < 0x7FBC, so Y <= 0x7FBB
    ldi     temp_18, IDX_ONE        ; one number on stack
    rjmp    err_handler             ; report error

two_nums:
    rcall   char_write
    prt_space
    popd    temp_20
    popd    temp_21
    popd    temp_5
    popd    temp_6
    ijmp

; add two numbers on stack
; result in R0
op_ad:
    add     temp_5, temp_20
    adc     temp_6, temp_21
    rjmp    op_end

op_mi:
    sub     temp_5, temp_20
    sbc     temp_6, temp_21
    brcc    op_end
    ldi     temp_18, IDX_NEG        ; negative number
    rjmp    err_handler             ; report error

op_mu:
    clr     r2                  ; r2 = zero register for carry propagation

    mul     temp_5, temp_20             ; AL * BL
    movw    mult_16, r0             ; result bits 0-15 -> r17:r16

    mul     temp_6, temp_21             ; AH * BH
    movw    temp_18, r0             ; result bits 16-31 -> r19:r18

    mul     temp_5, temp_21             ; AL * BH (shifted left 8 bits)
    add     mult_17, r0
    adc     temp_18, r1
    adc     temp_19, r2

    mul     temp_6, temp_20             ; AH * BL (shifted left 8 bits)
    add     mult_17, r0
    adc     temp_18, r1
    adc     temp_19, r2

    or      temp_18, temp_19            ; Z set if both are zero
    brne    overflow            ; nonzero: product > 0xFFFF
    ; here the result is r17:r16

    mov     temp_6, mult_17
    mov     temp_5,mult_16
    rjmp    op_end

overflow:
    ldi     temp_18, IDX_OVER           ; number overflow (> 65535)
    rjmp    err_handler                  ; report error

;             ; integer divide two numbers on stack
;             ; result in R0
op_di:
    ; divide r6:r5 by r21:r20, unsigned integer division
    ; quotient  -> r6:r5
    ; remainder -> r23:r22
    ; uses temp_16 (counter), r22, r23

    or      temp_20, temp_21        ; test divisor for zero (sets Z)
    brne    not_zero
    ldi     temp_18, IDX_ZERO       ; divisor is zero
    rjmp    err_handler             ; report error

not_zero:
    clr     temp_22                 ; remainder = 0
    clr     temp_23
    ldi     temp_16, 16             ; 16 bits to process

div_loop:
    lsl     temp_5                  ; shift dividend left, MSB goes to carry
    rol     temp_6
    rol     temp_22                 ; carry shifts into remainder
    rol     temp_23
    brcs    div_sub             ; carry out of r23: remainder > 0xFFFF, so it's >= divisor

    cp      temp_22, temp_20            ; remainder >= divisor?
    cpc     temp_23, temp_21
    brlo    div_next            ; no: keep remainder, quotient bit stays 0

div_sub:
    sub     temp_22, temp_20            ; remainder -= divisor
    sbc     temp_23, temp_21
    inc     temp_5                  ; set quotient bit (r5 bit 0 is 0 after lsl)

div_next:
    dec     temp_16
    brne    div_loop

; quotient in r6:r5, remainder in r23:r22

; finish op by pushing result
op_end:
    clr     r1
    pushd   temp_6
    pushd   temp_5
    rjmp    next_char
ENDFUNC main

FUNC err_handler
    print   ERROR

    cpi   temp_18, ERR_COUNT
    brsh  err_unknown              ; guard against a bad index
    ldi   r30, lo8(gs(err_table))   ; word address for ijmp
    ldi   r31, hi8(gs(err_table))
    clr   temp_19
    add   r30, temp_18
    adc   r31, temp_19
    ijmp

err_table:
    rjmp    err_unknown
    rjmp    err_empty
    rjmp    err_one
    rjmp    err_over
    rjmp    err_zero
    rjmp    err_neg

err_unknown:
    print   ER_UNKWN
    rjmp    err_end

err_empty:
    print	ER_EMPTY
    rjmp    err_end

err_one:
    print	ER_STACK
    rjmp    err_end

err_over:
    print	ER_OVRFL
    rjmp    err_end

err_zero:
    print	ER_ZERO
    rjmp    err_end

err_neg:
    print	ER_NEG
    rjmp    err_end

err_end:
    rjmp    restart
ENDFUNC   err_handler

; print_header - print title and instructions for SMC
FUNC print_header
    print   TITLE
    print	PROMPT1

print_instr:
    print	INSTR_1
    print	INSTR_2
    print	INSTR_3
    print	INSTR_4
    print	INSTR_5
    print	PROMPT1

    ret
ENDFUNC   print_header

; atoi - convert digits_17 ASCII digits to a number
; the leftmost digit on stack needs to be 0'd out after pop
FUNC atoi
    clr     temp_5
    clr     temp_6
    clr     temp_7
    ; get digit, convert and dec count
    popd    temp_5
    ldi     temp_16, ASCII
    sub     temp_5, temp_16
    dec     digits_17
    breq    sum

tens:
    ; 10s: get digit, convert, dec count, X 10 then sum
    popd    temp_16
    subi    temp_16, ASCII
    ldi     temp_20, 10
    mul     temp_16, temp_20
    add     temp_5, r0
    adc     temp_6, r1
    dec     digits_17
    breq    sum

hundreds:
    ; 100s: get  digit, convert, dec, X 100 then sum
    popd    temp_16
    subi    temp_16, ASCII
    ldi     temp_20, 100
    mul     temp_16, temp_20
    add     temp_5, r0
    adc     temp_6, r1
    dec     digits_17
    breq    sum

thousands:
    ; 1000s: 1000 = 3 × 256 + 232
    ; temp_16 × 232 and temp_16 × 3, 
    ; shift the second product left 8 bits.
    popd    temp_16
    subi    temp_16, ASCII
    ldi     temp_19, 232            ; low byte of 1000
    ldi     temp_18, 3                  ; high byte of 1000
    clr     temp_22                     ; top byte of the result starts at 0

    mul     temp_16, temp_19        ; r1:r0 = r16 * 232
    movw    temp_20, r0                 ; save to r21:r20

    mul     temp_16, temp_18        ; r1:r0 = r16 * 3
    add     temp_21, r0             ; byte 1 = (r16*232).hi + (r16*3).lo
    adc     temp_22, r1             ; byte 2 = (r16*3).hi + carry

    add     temp_5, temp_20
    adc     temp_6, temp_21
    adc     temp_7, temp_22
    clr     r1                      ; AVR convention: r1 must be zero

; test high order registers to ensure no leading zero's, use a space to delimit
sum:
    pushd   temp_6
    pushd   temp_5
    tst     temp_7
    breq    zero_7
    rjmp    err_over
zero_7:
    ret
ENDFUNC atoi

; =============================================================
; itoa - convert 16-bit integer on data_stack to ASCII digits and output
; =============================================================
; temp_5 - counts multiples of tens digit, becomes ASCII digit
; temp_7/6 - 16-bit integer to convert
; mult_17/16 - tens multiplier, 10000, 1000, 100, 10
; temp_18 - converts ASCII digit to a binary integer (0x30)
; temp_19 - tracks leading digit, if 0 digit not printed, if 1, digit has been
; temp_20 - TENS counter
; temp_31/30 - tracks the powers of ten value from 10,000 to 100
; 16-bit integer is saved to hw_stack then restored to data_stack at end

FUNC itoa
    ldi     char_24, SPC
    rcall   char_write

    clr     temp_19          
    ldi     temp_18, ASCII  
    clr     temp_5          
    popd    temp_6          
    popd    temp_7
    push    temp_7          ; save on hw_stack, for future calculations
    push    temp_6
    ldi     Z_30_lo, lo8(TENS)
    ldi     Z_31_hi, hi8(TENS)
    ldi     temp_20, TENS_COUNT

next_tens:
    lpm     mult_16, Z+
    lpm     mult_17, Z+
nxt_multiple:
    cp      temp_6, mult_16         ; compare low byte of number to low_byte of constant
    cpc     temp_7, mult_17         ; compare high byte with borrow
    brlo    out_tens                ; unsigned number < constant

; increment counter, decrement number by constant
    inc     temp_5
    sub     temp_6, mult_16             ; low byte -= 1; carry set if r6 was 0
    sbc     temp_7, mult_17             ; high byte -= 0 - borrow (r1 must be zero)
    rjmp    nxt_multiple

out_tens:
    or    temp_19, temp_5
    breq    nxt_ten
    inc     temp_19
    add     temp_5, temp_18
    mov     char_24, temp_5
    rcall   char_write

nxt_ten:
    clr     temp_5          

    dec     temp_20
    brne    next_tens

ten_0:
    add     temp_6, temp_18
    mov     char_24, temp_6
    rcall   char_write

; put TOS back on to data stack for future calculations
done:
    prt_space
    pop     temp_6 
    pop     temp_7
    pushd   temp_7
    pushd   temp_6

    ret
ENDFUNC itoa

check_stack:
    cpi     r28, lo8(data_stack_TOS)     ; compare low byte of Y
    ldi     temp_16, hi8(data_stack_TOS) ; ldi doesn't change flags
    cpc     r29, temp_16                 ; compare high byte, with borrow
    brlo    valid_stack
    ldi     temp_18, IDX_EMPTY           ; empty stack
    rjmp    err_handler                  ; report error

valid_stack:
    ret                                  ; enough items (>= 2), return


; ====================================================================
;  DATA SECTION  (initialized variables in SRAM)
;  Declare with:  my_var: .byte 0
; ====================================================================
.section .data

; ====================================================================
;  BSS SECTION  (zero-initialized / uninitialized variables in SRAM)
;  Declare with:  my_buf: .skip 16
; ====================================================================
.section .bss
