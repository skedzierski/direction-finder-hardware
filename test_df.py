import rimlib
import matplotlib.pyplot as plt
import struct
import rimlib
import numpy as np
import gen_signals

banner = """##################
SoC direction receiver
##################
"""
print(banner)

fs = gen_signals.fs
fpga = rimlib.rim_module("/dev/ttyACM0")

trajectory = []
perf = []

trajectory, perf = fpga.track_object()

t = range(len(trajectory))
plt.figure()
plt.plot(t, trajectory)
plt.title(f'Azymut śledzonego obiektu')
plt.xlabel('Czas [t]')
plt.ylabel('Kąt [deg]')
plt.savefig(f'azymut/fpga_azymut.svg', format='svg')

plt.figure()
plt.plot(t, perf)
plt.title(f'Szybkość przetwarzania - bez sprzętowego szukania prążków')
plt.xlabel('n')
plt.ylabel('t [ms]')
plt.savefig(f'azymut/fpga_perf.svg', format='svg')



