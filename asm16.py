#!/usr/bin/env python3
"""
asm16.py - tiny two-pass assembler for the cpu16 ISA.

Usage:  python3 asm16.py test.asm [program.hex]

Syntax:  label:  mnemonic  op1, op2, op3     ; comment
Registers: r0..r7  (r0 always reads 0, r7 is the JAL link register)
Pseudo-instructions:  nop | mov rd, rs | li rd, imm16
"""
import re
import sys

R_FUNCS = {"add": 0, "sub": 1, "and": 2, "or": 3, "xor": 4, "sll": 5, "srl": 6, "slt": 7}
I_OPS   = {"addi": 0x1, "andi": 0xB, "ori": 0xC, "slti": 0xD}
OP_LDI, OP_LUI, OP_LW, OP_SW = 0x2, 0x3, 0x4, 0x5
OP_BEQ, OP_BNE, OP_JMP, OP_JAL, OP_JR, OP_HALT = 0x6, 0x7, 0x8, 0x9, 0xA, 0xF


class AsmError(Exception):
    pass


def reg(tok):
    m = re.fullmatch(r"r([0-7])", tok.strip().lower())
    if not m:
        raise AsmError(f"bad register '{tok}'")
    return int(m.group(1))


def num(tok):
    try:
        return int(tok.strip(), 0)
    except ValueError:
        raise AsmError(f"bad number '{tok}'")


def imm6(v):
    if not -32 <= v <= 31:
        raise AsmError(f"immediate {v} does not fit in signed 6 bits (-32..31)")
    return v & 0x3F


def mem_operand(tok):
    m = re.fullmatch(r"\s*(-?\w+)\s*\(\s*(r[0-7])\s*\)\s*", tok.lower())
    if not m:
        raise AsmError(f"bad memory operand '{tok}' (expected offset(rN))")
    return num(m.group(1)), reg(m.group(2))


def need(ops, n, mnem):
    if len(ops) != n:
        raise AsmError(f"'{mnem}' expects {n} operands, got {len(ops)}")


def encode(mnem, ops, addr, labels):
    def target(tok):
        tok = tok.strip()
        return labels[tok] if tok in labels else num(tok)

    if mnem in R_FUNCS:
        need(ops, 3, mnem)
        return [(reg(ops[0]) << 9) | (reg(ops[1]) << 6) | (reg(ops[2]) << 3) | R_FUNCS[mnem]]
    if mnem in I_OPS:
        need(ops, 3, mnem)
        return [(I_OPS[mnem] << 12) | (reg(ops[0]) << 9) | (reg(ops[1]) << 6) | imm6(num(ops[2]))]
    if mnem in ("ldi", "lui"):
        need(ops, 2, mnem)
        v = num(ops[1])
        if not 0 <= v <= 255:
            raise AsmError(f"'{mnem}' immediate {v} must be 0..255")
        op = OP_LDI if mnem == "ldi" else OP_LUI
        return [(op << 12) | (reg(ops[0]) << 9) | v]
    if mnem in ("lw", "sw"):
        need(ops, 2, mnem)
        off, base = mem_operand(ops[1])
        op = OP_LW if mnem == "lw" else OP_SW
        return [(op << 12) | (reg(ops[0]) << 9) | (base << 6) | imm6(off)]
    if mnem in ("beq", "bne"):
        need(ops, 3, mnem)
        off = target(ops[2]) - (addr + 1)
        op = OP_BEQ if mnem == "beq" else OP_BNE
        return [(op << 12) | (reg(ops[0]) << 9) | (reg(ops[1]) << 6) | imm6(off)]
    if mnem in ("jmp", "jal"):
        need(ops, 1, mnem)
        t = target(ops[0])
        if not 0 <= t <= 0xFFF:
            raise AsmError(f"jump target {t} out of 12-bit range")
        return [((OP_JMP if mnem == "jmp" else OP_JAL) << 12) | t]
    if mnem == "jr":
        need(ops, 1, mnem)
        return [(OP_JR << 12) | (reg(ops[0]) << 6)]
    if mnem == "halt":
        return [OP_HALT << 12]
    if mnem == "nop":
        return [0x0000]
    if mnem == "mov":
        need(ops, 2, mnem)
        return [(reg(ops[0]) << 9) | (reg(ops[1]) << 6)]           # add rd, rs, r0
    if mnem == "li":
        need(ops, 2, mnem)
        v = num(ops[1]) & 0xFFFF
        rd = reg(ops[0])
        words = [(OP_LDI << 12) | (rd << 9) | (v & 0xFF)]
        if v > 0xFF:
            words.append((OP_LUI << 12) | (rd << 9) | (v >> 8))
        return words
    raise AsmError(f"unknown mnemonic '{mnem}'")


def assemble(src):
    labels, items, addr = {}, [], 0

    # ---- pass 1: labels & sizes ----
    for ln, raw in enumerate(src.splitlines(), 1):
        line = re.split(r"[;#]", raw, maxsplit=1)[0].strip()
        while True:
            m = re.match(r"^([A-Za-z_]\w*)\s*:\s*(.*)$", line)
            if not m:
                break
            if m.group(1) in labels:
                raise AsmError(f"line {ln}: duplicate label '{m.group(1)}'")
            labels[m.group(1)] = addr
            line = m.group(2)
        if not line:
            continue
        parts = line.split(None, 1)
        mnem = parts[0].lower()
        ops = [o.strip() for o in parts[1].split(",")] if len(parts) > 1 else []
        size = 1
        if mnem == "li" and len(ops) == 2 and (num(ops[1]) & 0xFFFF) > 0xFF:
            size = 2
        items.append((ln, line, addr, mnem, ops))
        addr += size

    # ---- pass 2: encode ----
    out = []
    for ln, text, a, mnem, ops in items:
        try:
            words = encode(mnem, ops, a, labels)
        except (AsmError, KeyError) as e:
            raise AsmError(f"line {ln}: {e}  [{text}]")
        for k, w in enumerate(words):
            out.append((a + k, w, text if k == 0 else "(li: upper byte)"))
    return out


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    src_path = sys.argv[1]
    hex_path = sys.argv[2] if len(sys.argv) > 2 else "program.hex"
    try:
        prog = assemble(open(src_path).read())
    except AsmError as e:
        sys.exit(f"Assembly error: {e}")
    with open(hex_path, "w") as f:
        f.write("// cpu16 program - generated by asm16.py from %s\n" % src_path)
        for a, w, text in prog:
            f.write("%04X // %04X: %s\n" % (w, a, text))
    print(f"Assembled {len(prog)} words -> {hex_path}")
    for a, w, text in prog:
        print(f"  {a:04X}: {w:04X}   {text}")


if __name__ == "__main__":
    main()
