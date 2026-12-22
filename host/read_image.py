#!/usr/bin/env python3
"""Host-side UART utility for the MiniRISC image-smoothing demo (Nexys4 DDR, 115200 8N1).

Protocol:  PC sends 'Q'  ->  FPGA waits for MiniRISC HALT, then replies 'R' + 36 bytes
           (filtered pixels O00..O55, row-major).

Usage:     python read_image.py --list                 # show serial ports
           python read_image.py --port COM5            # Windows
           python read_image.py --port /dev/ttyUSB1    # Linux
           python read_image.py --selftest             # no board needed (checks the maths only)
Needs:     pip install pyserial
"""
import argparse, sys

IMAGE = [
 [10,10,10,10,10,10,10,10], [10,20,20,20,20,20,20,10], [10,20,40,40,40,40,20,10],
 [10,20,40,80,80,40,20,10], [10,20,40,80,80,40,20,10], [10,20,40,40,40,40,20,10],
 [10,20,20,20,20,20,20,10], [10,10,10,10,10,10,10,10]]
K = [[1,2,1],[2,4,2],[1,2,1]]

def reference():
    return [[sum(K[i+1][j+1]*IMAGE[r+i][c+j] for i in (-1,0,1) for j in (-1,0,1)) >> 4
             for c in range(1,7)] for r in range(1,7)]

def show(title, img):
    print(title)
    for row in img: print("  " + " ".join("%3d" % v for v in row))

def fetch(port):
    port.reset_input_buffer()
    port.write(b'Q'); port.flush()
    resp = port.read(37)
    if len(resp) != 37:
        raise TimeoutError("expected 37 bytes, got %d. Is the board programmed, the right COM port "
                           "selected, and CPU_RESET released?" % len(resp))
    if resp[0] != 0x52:
        raise RuntimeError("bad header byte 0x%02X (expected 0x52 'R')" % resp[0])
    px = list(resp[1:])
    return [px[6*r:6*r+6] for r in range(6)]

def check(img):
    ref = reference()
    show("Received from FPGA (6x6 filtered image):", img)
    if img == ref:
        print("PASS: all 36 pixels match the software reference.")
        return 0
    show("Expected:", ref)
    print("FAIL: mismatch.")
    return 1

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--list", action="store_true"); ap.add_argument("--port")
    ap.add_argument("--timeout", type=float, default=3.0); ap.add_argument("--selftest", action="store_true")
    a = ap.parse_args()
    if a.selftest:
        class Fake:
            def reset_input_buffer(s): pass
            def write(s, b): s.r = b'R' + bytes(v for row in reference() for v in row)
            def flush(s): pass
            def read(s, n): return s.r[:n]
        return check(fetch(Fake()))
    try:
        import serial, serial.tools.list_ports as lp
    except ImportError:
        sys.exit("pyserial missing: run  pip install pyserial")
    if a.list:
        for p in lp.comports(): print(p.device, "-", p.description)
        return 0
    if not a.port: sys.exit("use --port COMx (or --list to find it)")
    with serial.Serial(a.port, 115200, bytesize=8, parity=serial.PARITY_NONE, stopbits=1,
                       timeout=a.timeout, xonxoff=False, rtscts=False, dsrdtr=False) as p:
        return check(fetch(p))

if __name__ == "__main__":
    sys.exit(main())
