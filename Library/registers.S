; ATtiny412 
; Register and other definitions required for assembly files
#ifndef REGISTERS_S
#define REGISTERS_S

; ---------- Pin / register aliases ----------
#define PA0         0                           // PA0 == pin 6/UPDI
#define PA1         1                           // PA1 == pin 4/LED
#define PA2         2                           // PA2 == pin 5/spare
#define PA3         3                           // PA3 == pin 7/spare
#define PA6         6                           // PA6 == pin 2/TX_PIN
#define PA7         7                           // PA7 == pin 3/RX_PIN
#define LED         PA1                         // PA1 == LED 
#define TX_PIN      PA6
#define RX_PIN      PA7

#define STATUS      _SFR_IO_ADDR(SREG)

; register r0       r0      // Reserved, used as scratch register, LPM/SPM, MUL
; register r1       r1      // Reserved, always 0
#define ISR_2       r2      // used in sys_clock ISR for temp register
#define ISR_3       r3      
#define index_4     r4      // tracks index of task executing
#define out_5       r5      // identifies task on output pins
#define temp_5      r5      // identifies task on output pins
#define temp_6      r6      // temp register (lo) for r0-r15
#define temp_7      r7      // temp register (hi) for r0-r15
#define ticks_8_lo  r8      // used in sys_clock ISR for ticks
#define ticks_9_hi  r9      // used in sys_clock ISR for ticks
#define temp_10     r10     // temp registers, sysclock, oneline_mt
#define temp_11     r11     // temp registers, sysclock, oneline_mt
#define temp_12     r12     // used in functblock for on/off thresholds
#define temp_13     r13     // used in functblock for on/off thresholds
#define capt_14     r14     // dedicated TCB0 CAPT clear mask
#define task_15     r15     // used to save the current task running
#define temp_15     r15     // used to save the current task running
#define temp_16     r16
#define mult_16     r16
#define mult_17     r17
#define temp_17     r17
#define digits_17   r17
#define delay_18    r18     // used for macros delay_8, delay_16
#define temp_18     r18     // used for macros delay_8, delay_16
#define delay_19    r19     // used for macro delay_16
#define temp_19    r19     // used for macro delay_16
#define temp_20     r20     // used for ldi commands
#define task_21     r21     // used to save the current task running
#define temp_21     r21     // TBD
#define task_22     r22     // used to save the current task running
#define temp_22     r22     // TBD
#define temp_23     r23     // TBD
#define char_24     r24     // serial byte to send/receive
; free              r25
#define tasks_26    r26     // X lo, task buffer address pointer
#define tasks_27    r27     // X hi, task buffer address pointer
#define task_SP_28  r28     // Y lo, task stack pointer
#define task_SP_29  r29     // Y hi, task stack pointer
#define Z_30_lo     r30     // Z register for program memory lo
#define Z_31_hi     r31     // Z register for program memory hi

; data stack operations
#define hw_stack_size       0x10
#define data_stack_size     0x10
#define data_stack_TOS  RAMEND-hw_stack_size
; initialize data stack to sit below hw stack
.macro  init_datastack
ldi     YH, hi8(data_stack_TOS+1)
ldi     YL, lo8(data_stack_TOS+1)
.endm
; clear data stack to sit below hw stack
.macro  clear_datastack
    ldi     temp_18, data_stack_size
9:  pushd   r1
    dec     temp_18
    brne    9b
.endm
; use pushd to push register onto data stack
.macro pushd rn
st -Y, \rn
.endm

; use popd to pop data stack into register
.macro popd rn
ld \rn, Y+
.endm

; delay clock_cycles = 3 * ticks, range 1-256
; 0 for maximum delay (256 ticks)
.macro  delay_8  ticks
    ldi     delay_18, \ticks
9:  dec     delay_18
    brne    9b
.endm

; delay clock_cycles = 4 * ticks + 1, range 1-65536 
; 0 for maximum delay (65536 ticks)
.macro  delay_16  ticks
    ldi     delay_18, lo8(\ticks)
    ldi     delay_19, hi8(\ticks)
9:  subi    delay_18, 1
    sbci    delay_19, 0
    brne    9b
.endm

.macro FUNC name
    .type \name, @function
\name:
.endm

.macro ENDFUNC name
    .size \name, . - \name
.endm

#endif  // REGISTERS_S 
