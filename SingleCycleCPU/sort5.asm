# Five signed 32-bit integers, ascending bubble sort.
# No pseudo instructions. RARS Default memory map, RV32 mode.
.data 0x10010000
array: .word 23, -7, 0, 15, 3
guards: .word 0x13579bdf, 0x2468ace0, 0x55aa55aa
.space 988
last_guard: .word 0xdeadbeef

.text 0x00400000
.globl main
main:
    lui  x5, 0x10010
    addi x6, x0, 4
outer:
    add  x7, x5, x0
    add  x8, x6, x0
inner:
    lw   x9, 0(x7)
    lw   x10, 4(x7)
    blt  x10, x9, swap
    beq  x0, x0, noswap
swap:
    sw   x10, 0(x7)
    sw   x9, 4(x7)
noswap:
    addi x7, x7, 4
    addi x8, x8, -1
    beq  x8, x0, inner_done
    beq  x0, x0, inner
inner_done:
    addi x6, x6, -1
    beq  x6, x0, done
    beq  x0, x0, outer
done:
    beq  x0, x0, done
