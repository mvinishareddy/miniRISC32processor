#!/usr/bin/env python3
"""Tiny assembler for the MiniRISC-32 image-smoothing program.

Generates:  program_final.mem / program_final.coe / program_final_listing.txt
            data_mem_final.mem / data_mem_final.coe
Run:        python3 asm_image.py            (writes into ../mem)

Instruction formats (opcode = bits 31:26):
  R : op | rd[25:22] | rs1[21:18] | rs2[17:14]
  I : op | rd[25:22] | rs1[21:18] | imm14[13:0]
  LD: op | rd | rs1(base) | imm14      ST: op | 0 | rs1(base) | rs2(data)<<14 | imm14
  B : op | 0  | rs1 | rs2<<14 | imm14      target = (pc+1) + imm14
"""
import os, sys

OP = dict(NOP=0x00, HALT=0x01, ADD=0x02, SUB=0x03, MUL=0x0F,
          ADDI=0x10, SLLI=0x15, SRLI=0x16, LD=0x20, ST=0x21, BNE=0x2D)

# ------------------------------------------------------------------ program
# r1=r  r2=c  r3=kr  r4=kc  r5=ACC  r6=row ptr  r7=pixel  r8=coeff  r9=product
# r10=temp/window base  r11=temp  r12=const 3  r13=const 7  r14=kernel index  r15=pixel addr
PROG = [
    ("",      "ADDI r12, r0, 3"),            # const 3  (loop bound for kr, kc)
    ("",      "ADDI r13, r0, 7"),            # const 7  (loop bound for r, c)
    ("",      "ADDI r1, r0, 1"),             # r = 1
    ("L_r",   "ADDI r2, r0, 1"),             # c = 1
    ("L_c",   "ADDI r5, r0, 0"),             # ACC = 0
    ("",      "ADDI r14, r0, 0"),            # kernel index = 0
    ("",      "SLLI r10, r1, 3"),            # 8r
    ("",      "ADD  r10, r10, r2"),          # 8r + c
    ("",      "ADDI r10, r10, -9"),          # address of I[r-1][c-1]
    ("",      "ADDI r3, r0, 0"),             # kr = 0
    ("",      "ADD  r6, r10, r0"),           # row pointer
    ("L_kr",  "ADDI r4, r0, 0"),             # kc = 0
    ("L_kc",  "ADD  r15, r6, r4"),           # pixel address
    ("",      "LD   r7, 0(r15)"),            # pixel = I[..][..]
    ("",      "LD   r8, 100(r14)"),          # coeff = K[kidx]  (kernel at Mem[100..108])
    ("",      "MUL  r9, r7, r8"),            # temp = pixel * coeff   (Booth multiplier, HW stall)
    ("",      "ADD  r5, r5, r9"),            # ACC += temp
    ("",      "ADDI r14, r14, 1"),           # kidx++
    ("",      "ADDI r4, r4, 1"),             # kc++
    ("",      "BNE  r4, r12, L_kc"),
    ("",      "ADDI r6, r6, 8"),             # next image row
    ("",      "ADDI r3, r3, 1"),             # kr++
    ("",      "BNE  r3, r12, L_kr"),
    ("",      "SRLI r5, r5, 4"),             # output = ACC >> 4 (logical shift)
    ("",      "SLLI r10, r1, 2"),            # 4r
    ("",      "SLLI r11, r1, 1"),            # 2r
    ("",      "ADD  r10, r10, r11"),         # 6r
    ("",      "ADD  r10, r10, r2"),          # 6r + c
    ("",      "ST   r5, 57(r10)"),           # Mem[64 + 6(r-1) + (c-1)] = output
    ("",      "ADDI r2, r2, 1"),             # c++
    ("",      "BNE  r2, r13, L_c"),
    ("",      "ADDI r1, r1, 1"),             # r++
    ("",      "BNE  r1, r13, L_r"),
    ("",      "HALT"),
]

IMAGE = [
 [10,10,10,10,10,10,10,10],
 [10,20,20,20,20,20,20,10],
 [10,20,40,40,40,40,20,10],
 [10,20,40,80,80,40,20,10],
 [10,20,40,80,80,40,20,10],
 [10,20,40,40,40,40,20,10],
 [10,20,20,20,20,20,20,10],
 [10,10,10,10,10,10,10,10],
]
KERNEL = [1,2,1, 2,4,2, 1,2,1]

def reg(s):
    s = s.strip().lower()
    assert s[0] == 'r', s
    n = int(s[1:]); assert 0 <= n < 16
    return n

def assemble():
    labels, lines = {}, []
    for lab, text in PROG:
        if lab: labels[lab] = len(lines)
        lines.append(text)
    words = []
    for pc, text in enumerate(lines):
        mn, _, rest = text.partition(' ')
        mn = mn.upper(); rest = rest.strip()
        op = OP[mn] << 26
        if mn == "HALT" or mn == "NOP":
            w = op
        elif mn in ("ADD", "SUB", "MUL"):
            rd, rs1, rs2 = [reg(x) for x in rest.split(',')]
            w = op | rd << 22 | rs1 << 18 | rs2 << 14
        elif mn in ("ADDI", "SLLI", "SRLI"):
            a, b, c = [x.strip() for x in rest.split(',')]
            w = op | reg(a) << 22 | reg(b) << 18 | (int(c, 0) & 0x3FFF)
        elif mn == "LD":
            a, b = [x.strip() for x in rest.split(',', 1)]
            off, base = b.split('('); base = base.rstrip(')')
            w = op | reg(a) << 22 | reg(base) << 18 | (int(off, 0) & 0x3FFF)
        elif mn == "ST":
            a, b = [x.strip() for x in rest.split(',', 1)]
            off, base = b.split('('); base = base.rstrip(')')
            w = op | reg(base) << 18 | reg(a) << 14 | (int(off, 0) & 0x3FFF)
        elif mn == "BNE":
            a, b, lab = [x.strip() for x in rest.split(',')]
            w = op | reg(a) << 18 | reg(b) << 14 | ((labels[lab] - (pc + 1)) & 0x3FFF)
        else:
            raise SystemExit("unknown mnemonic " + mn)
        words.append(w)
    return words, lines, labels

def main():
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mem")
    os.makedirs(out, exist_ok=True)
    words, lines, labels = assemble()
    inv = {v: k for k, v in labels.items()}
    with open(os.path.join(out, "program_final.mem"), "w") as f:
        f.write("\n".join("%08X" % w for w in words) + "\n")
    with open(os.path.join(out, "program_final.coe"), "w") as f:
        f.write("memory_initialization_radix=16;\nmemory_initialization_vector=\n")
        f.write(",\n".join("%08X" % w for w in words) + ";\n")
    with open(os.path.join(out, "program_final_listing.txt"), "w") as f:
        for pc, (w, t) in enumerate(zip(words, lines)):
            f.write("%2d: %08X  %-22s %s\n" % (pc, w, t, ("<- " + inv[pc]) if pc in inv else ""))
    # data memory: image at 0..63, output region 64..99 left 0, kernel at 100..108
    dm = [0] * 109
    for r in range(8):
        for c in range(8):
            dm[8 * r + c] = IMAGE[r][c]
    for i, k in enumerate(KERNEL):
        dm[100 + i] = k
    with open(os.path.join(out, "data_mem_final.mem"), "w") as f:
        f.write("\n".join("%08X" % v for v in dm) + "\n")
    with open(os.path.join(out, "data_mem_final.coe"), "w") as f:
        f.write("memory_initialization_radix=16;\nmemory_initialization_vector=\n")
        f.write(",\n".join("%08X" % v for v in dm) + ";\n")
    print("wrote %d instructions and %d data words into %s" % (len(words), len(dm), os.path.normpath(out)))

if __name__ == "__main__":
    main()
