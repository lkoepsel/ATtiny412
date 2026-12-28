# Vector Table Explanation

As the ATtiny412 is using an 8-pin SOIC chip, there is only one port. The vector table shows 3 port vector addresses. **The two entries stay in the table as reserved slots.** On the ATtiny412 nothing can trigger them, but they still take up space so that every later vector keeps its correct position.

The hardware finds each vector by its fixed number. If you removed 4 and 5, `RTC_CNT` (vector 6) would move into slot 4, and everything after it would be wrong too.

| Vector | Byte offset | ATtiny412 source |
|---|---|---|
| 3 | `0x06` | `PORTA_PORT` |
| 4 | `0x08` | None (Port B on larger parts) |
| 5 | `0x0A` | None (Port C on larger parts) |
| 6 | `0x0C` | `RTC_CNT` |

The ATtiny412 header confirms this: it goes straight from `PORTA_PORT` at 3 to `RTC_CNT` at 6, with no names for 4 and 5 [^1]. The table size is still 26 entries of 2 bytes each, or 52 bytes in total.

These offsets are from the start of your app. With your `0x300` boot section, vector 3 is at `0x306`.

## If you use the normal startup code

This is what you get when you build **without** `-nostartfiles`, as in the `blink.S` example. You don't need to do anything, because avr-libc fills in every slot, including 4 and 5. Any vector without a handler points to `__bad_interrupt` [^2], which jumps to the reset address unless you define `__vector_default` [^2].

You only write the handlers you need:

```asm
        .global PORTA_PORT_vect
PORTA_PORT_vect:
        ; save registers and SREG, clear the flag in PORTA_INTFLAGS, restore
        reti
```

## If you write your own table

With `-nostartfiles`, you must fill the two slots yourself:

```asm
        .section .vectors,"ax",@progbits
        rjmp  reset          ; 0  reset
        rjmp  unused         ; 1  CRCSCAN_NMI
        rjmp  unused         ; 2  BOD_VLM
        rjmp  porta_isr      ; 3  PORTA_PORT
        rjmp  unused         ; 4  reserved (no Port B)
        rjmp  unused         ; 5  reserved (no Port C)
        rjmp  rtc_isr        ; 6  RTC_CNT
        .rept 19             ; 7-25
        rjmp  unused
        .endr

        .text
unused: rjmp  unused         ; trap: easy to spot in the debugger
```

You also need to supply `reset`, `porta_isr` and `rtc_isr`.

- **Use `rjmp`, not `jmp`:** each slot is 2 bytes, and `jmp` takes 4, which would shift the rest of the table.
- **Avoid leaving gaps:** if you skip slots with `.org`, the assembler normally fills them with `0x0000`, which is `nop`. That's harmless for 4 and 5. In a slot that can fire, though, execution would slide into the next vector's handler.

To check the result, run this and confirm that `RTC_CNT` is 12 bytes (`0x0C`) from the start of the table:

```fish
avr-objdump -d blink.elf | head -n 40
```

The AVR64DD32 has its own vector numbers and uses 4-byte slots, so `jmp` is the usual choice there. Use the `_vect` names instead of hard-coded numbers to make moving code between the two chips easier.

**References**

[^1]: [megaavr/extras/ioheaders/iotn412.h at master · SpenceKonde/megaTinyCore](https://github.com/SpenceKonde/megaTinyCore/blob/master/megaavr/extras/ioheaders/iotn412.h) (78%)
[^2]: [raw.githubusercontent.com](https://raw.githubusercontent.com/avrdudes/avr-libc/main/crt1/gcrt1.S) (22%)