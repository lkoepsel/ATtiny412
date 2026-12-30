# Per-example gdb-dashboard register selection for asm_blink.
# Read by ~/.gdbinit.d/avr_modules.py when avr-gdb starts in this directory,
# overriding the module defaults. See docs/gdb-dashboard.md.

# Working registers to show, in display order. asm_blink's delay loop uses the
# temporaries r18/r19/r20 (temp_18 / temp_19 / temp_20 in Library/registers.S).
AVR_REG_SET = ["r16", "r24"]

# 16-bit pointer pairs to show as one combined value: (low, high, label).
AVR_REG_PAIRS = [("r26", "r27", "X"),("r28", "r29", "Y"),("r30", "r31", "Z")]

# How many working registers to pack per row.
REGS_PER_ROW = 4

# Memory-mapped peripheral registers to show: (name, address, width_bytes).
# Empty by default; an example's avr_dashboard.py fills this in (e.g. USART0).
AVR_PERIPHERALS = [
       ("VPORTA.DIR",  0x0000,  1),
       ("VPORTA.OUT",  0x0001,  1),
       ("VPORTA.IN",   0x0002,  1),
       ("USART0.RXDATAL", 0x0800, 1),
       ("USART0.RXDATAH", 0x0801, 1),
       ("USART0.TXDATAL", 0x0802, 1),   
       ("USART0.TXDATAH", 0x0803, 1),   
       ("USART0.STATUS",  0x0804, 1),   
       ("USART0.BAUD",  0x0808, 2),   
   ]
   

# SRAM regions to hexdump: (start_addr, length [, "label"]). Addresses are
# datasheet DATA-space; AVR64DD32 SRAM is 0x6000-0x7FFF (RAMEND 0x7FFF). The
# AvrSram module (avr_modules.py) shows addr + 16 hex bytes + ASCII per row and
# is auto-added to the layout when this list is non-empty. Dump the start of
# SRAM here; point at a .data/.bss label's address instead once you add one.
AVR_SRAM = [(0x3FF0, 0x10, "HW Stack"),
            (0x3FE0, 0x10, "Data Stack"),
#             (0x6014, 0x0A, "TASK 2"),
#             (0x601e, 0x80, "TASKS"),
#             (0x7ff0, 0x10, "stack")
            ]
