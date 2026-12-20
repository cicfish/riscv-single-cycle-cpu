# RARS counterpart of the P4 directed test. All nine implemented instructions.
.data 0x10010000
.word 0,0,0,0,0,0x13579bdf,0x2468ace0,0x55aa55aa
.space 988
.word 0xdeadbeef
.text 0x00400000
.globl main
main:
    lui  x5, 0x10010
    addi x6, x0, -7
    addi x7, x0, 12
    add  x8, x6, x7
    sub  x9, x6, x7
    ori  x10, x0, -2048
    sw   x8, 0(x5)
    lw   x11, 0(x5)
    beq  x11, x8, check_blt
    addi x12, x0, 99
check_blt:
    blt  x6, x7, not_taken
    addi x13, x0, 99
not_taken:
    beq  x6, x7, countdown
    addi x14, x0, 123
    blt  x7, x6, countdown_loop
countdown:
    addi x15, x0, 4
countdown_loop:
    addi x15, x15, -1
    beq  x15, x0, boundaries
    beq  x0, x0, countdown_loop
boundaries:
    addi x0, x0, 123
    lui  x16, 0x80000
    addi x17, x0, 1
    sub  x18, x16, x17
    add  x19, x18, x17
    blt  x16, x18, store_boundary
    addi x20, x0, 99
store_boundary:
    sw   x19, 4(x5)
    lw   x21, 4(x5)
done:
    beq  x0, x0, done
