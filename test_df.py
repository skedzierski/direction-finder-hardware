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

t = np.linspace(0, 1, len(trajectory))
#t = range(len(trajectory))
fig, ax1 = plt.subplots(figsize=(10, 6))
plt.plot(t, trajectory)
plt.axhline(y=90, color='g', linestyle='-')
plt.axhline(y=180, color='m', linestyle='-')
plt.axhline(y=270, color='y', linestyle='-')
plt.axhline(y=360, color='b', linestyle='-')

plt.title(f'Azymut śledzonego obiektu')
ax1.set_xlabel('Czas [t]')
ax1.set_ylabel('DOA [deg]')
ax1.grid(True, linestyle='--', alpha=0.7)
ax1.set_ylim(0, 400)
ax1.set_xlim(0, 1)

ax2 = ax1.twinx()

cardinal_ticks = [0, 90, 180, 270, 360]
cardinal_labels = ['N', 'E', 'S', 'W', 'N']

ax2.set_yticks(cardinal_ticks)
ax2.set_yticklabels(cardinal_labels)
ax2.set_ylim(0, 400)
ax2.set_xlim(0, 1)


plt.savefig(f'azymut/fpga_azymut.svg', format='svg')

plt.figure()
plt.plot(t, perf)
plt.title(f'Szybkość przetwarzania - bez sprzętowego szukania prążków')
plt.xlabel('n')
plt.ylabel('t [ms]')
plt.savefig(f'azymut/fpga_perf.svg', format='svg')

