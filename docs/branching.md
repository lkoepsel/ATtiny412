The comparison column assumes the branch follows `cp Rd,Rr`, `cpi Rd,K` or a subtraction. All of these are really `brbs`/`brbc` testing one SREG bit, and the named forms are aliases. The flag conditions come from the Atmel instruction set manual's branch summary [^1]; the H, T, I and generic rows are from memory.

| Branch instruction | Logic equivalent | Opposite branch | Flags used for branch |
|---|---|---|---|
| `breq k` | Rd == Rr (result zero) | `brne` | Z = 1 |
| `brne k` | Rd != Rr (result not zero) | `breq` | Z = 0 |
| `brcs k` | Carry set | `brcc` | C = 1 |
| `brcc k` | Carry clear | `brcs` | C = 0 |
| `brlo k` | Rd < Rr, unsigned (same opcode as `brcs`) | `brsh` | C = 1 |
| `brsh k` | Rd >= Rr, unsigned (same opcode as `brcc`) | `brlo` | C = 0 |
| `brmi k` | Result negative (bit 7 set) | `brpl` | N = 1 |
| `brpl k` | Result positive or zero (bit 7 clear) | `brmi` | N = 0 |
| `brlt k` | Rd < Rr, signed | `brge` | S = 1, where S = N ⊕ V |
| `brge k` | Rd >= Rr, signed | `brlt` | S = 0, where S = N ⊕ V |
| `brvs k` | Signed (two's complement) overflow | `brvc` | V = 1 |
| `brvc k` | No signed overflow | `brvs` | V = 0 |
| `brhs k` | Half carry (carry out of bit 3) | `brhc` | H = 1 |
| `brhc k` | No half carry | `brhs` | H = 0 |
| `brts k` | T bit set (loaded by `bst` or `set`) | `brtc` | T = 1 |
| `brtc k` | T bit clear | `brts` | T = 0 |
| `brie k` | Global interrupts enabled | `brid` | I = 1 |
| `brid k` | Global interrupts disabled | `brie` | I = 0 |
| `brbs s,k` | SREG bit s set (generic form) | `brbc s,k` | SREG(s) = 1 |
| `brbc s,k` | SREG bit s clear (generic form) | `brbs s,k` | SREG(s) = 0 |

For the generic forms, the SREG bit numbers are C=0, Z=1, N=2, V=3, S=4, H=5, T=6, I=7. For example, `brge` is `brbc 4,k` [^2].

## Greater-than and less-or-equal

There is no single branch for Rd > Rr or Rd <= Rr. Two workarounds:

- **Swap the operands:** `cp Rr,Rd`, then use `brlo`/`brlt` for Rd > Rr, or `brsh`/`brge` for Rd <= Rr [^1].
- **Adjust the constant:** for `cpi`, compare against K+1. `cpi r16, 11` followed by `brsh` branches when r16 > 10.

## Skip instructions

These are the other conditional instructions. They test a bit or register directly, skip the next instruction, and neither read nor change SREG.

| Instruction | Skips next instruction if | Opposite |
|---|---|---|
| `cpse Rd,Rr` | Rd == Rr | none |
| `sbrc Rr,b` | bit b of register is 0 | `sbrs` |
| `sbrs Rr,b` | bit b of register is 1 | `sbrc` |
| `sbic A,b` | bit b of I/O register is 0 (addresses 0x00–0x1F only) | `sbis` |
| `sbis A,b` | bit b of I/O register is 1 (addresses 0x00–0x1F only) | `sbic` |

## Using the opposite branch for long jumps

Conditional branches reach only -64 to +63 words. When avr-as reports the target out of range, use the opposite branch over an `rjmp`:

```asm
    ; wanted: breq far_target   (out of range)
    brne  1f
    rjmp  far_target
1:
```

**References**

[^1]: [Conditional Branch Summary](http://content.alexandria.atmel.com/webhelp/GUID-0B644D8F-67E7-49E6-82C9-1B2B9ABE6A0D-en-US-1/GUID-38931E58-9CEC-40B0-AE87-4A97EF329AB8.html) (62%)
[^2]: [doc0856.pdf](https://academy.cba.mit.edu/classes/embedded_programming/doc0856.pdf) (38%)
