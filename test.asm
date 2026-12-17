; =============================================================================
;  test.asm - exercises every instruction class; results land in data memory
;  R0 = 0 always, R7 = link register (JAL) - avoid using R7 for other things
; =============================================================================

; ---- Test 0: loop  sum(1..10) = 55 -> mem[0] --------------------------------
        ldi   r1, 0               ; sum
        ldi   r2, 10              ; counter
sum:    add   r1, r1, r2
        addi  r2, r2, -1
        bne   r2, r0, sum
        sw    r1, 0(r0)           ; mem[0] = 0x0037

; ---- Test 1: 16-bit constants + logic -> mem[1..3] ---------------------------
        li    r3, 0xA5C3          ; LDI + LUI
        li    r4, 0x0FF0
        and   r5, r3, r4
        sw    r5, 1(r0)           ; mem[1] = 0x05C0
        or    r5, r3, r4
        sw    r5, 2(r0)           ; mem[2] = 0xAFF3
        xor   r5, r3, r4
        sw    r5, 3(r0)           ; mem[3] = 0xAA33

; ---- Test 2: shifts, subtract, signed compare -> mem[4..7] -------------------
        ldi   r1, 3
        ldi   r2, 5
        sll   r3, r1, r2          ; 3 << 5 = 96
        sw    r3, 4(r0)           ; mem[4] = 0x0060
        srl   r4, r3, r1          ; 96 >> 3 = 12
        sw    r4, 5(r0)           ; mem[5] = 0x000C
        sub   r5, r1, r2          ; 3 - 5 = -2
        sw    r5, 6(r0)           ; mem[6] = 0xFFFE
        slt   r6, r5, r1          ; (-2 < 3) signed = 1
        sw    r6, 7(r0)           ; mem[7] = 0x0001

; ---- Test 3: subroutine call (JAL / JR) -> mem[8] ----------------------------
        ldi   r1, 7
        jal   double              ; r1 = 14
        jal   double              ; r1 = 28
        sw    r1, 8(r0)           ; mem[8] = 0x001C
        jmp   test4
double: add   r1, r1, r1
        jr    r7

; ---- Test 4: array fill + LW read-back -> mem[9] (data at mem[16..20]) --------
test4:  ldi   r1, 16              ; pointer
        ldi   r2, 1               ; value
        ldi   r3, 6               ; stop value
fill:   sw    r2, 0(r1)
        addi  r1, r1, 1
        addi  r2, r2, 1
        bne   r2, r3, fill
        ldi   r4, 0               ; sum
        ldi   r1, 16
        ldi   r5, 21              ; end pointer
rd:     lw    r6, 0(r1)
        add   r4, r4, r6
        addi  r1, r1, 1
        bne   r1, r5, rd
        sw    r4, 9(r0)           ; mem[9] = 1+2+3+4+5 = 0x000F

; ---- Test 5: branches taken / not taken, SLTI, R0 immutability ---------------
        ldi   r1, 5
        ldi   r2, 5
        ldi   r3, 0
        beq   r1, r2, eq_ok       ; taken
        ldi   r3, 0xFF            ; skipped
eq_ok:  addi  r3, r3, 1           ; r3 = 1
        bne   r1, r2, bad         ; not taken
        addi  r3, r3, 1           ; r3 = 2
        sw    r3, 10(r0)          ; mem[10] = 0x0002
        slti  r4, r1, 10          ; 5 < 10 -> 1
        sw    r4, 11(r0)          ; mem[11] = 0x0001
        addi  r0, r0, 5           ; must be ignored
        sw    r0, 12(r0)          ; mem[12] = 0x0000
        halt

bad:    ldi   r3, 0xEE
        sw    r3, 10(r0)
        halt
