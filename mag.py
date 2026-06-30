import math
import sys

def spike_finder(real, imag):
    I = abs(real)
    Q = abs(imag)
    var_max = max(I, Q)
    var_min = min(I, Q)

    beta_dot_min = var_min >> 3
    return var_max + beta_dot_min

if len(sys.argv) < 3:
    print('usage spike_finder.py real imag')

r = int(sys.argv[1], 16)
i = int(sys.argv[2], 16)

print(hex(spike_finder(r, i)))