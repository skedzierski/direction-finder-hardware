import rimlib
import matplotlib.pyplot as plt
import struct
import rimlib
import numpy as np
import gen_signals
import sys
from pathlib import Path

banner = """##################
SoC direction receiver
##################
"""
print(banner)

assert len(sys.argv) == 2, "Usage: python test_df.py <name_of_signal_file.bin>"

fs = gen_signals.fs
fpga = rimlib.rim_module("/dev/ttyACM0")

trajectory, perf = fpga.track_object()
trajectory.pop(0)
trajectory.pop(1)
perf.pop(0)
perf.pop(1)


t = np.linspace(0, 1, (len(trajectory)//10)+1)
fig, ax1 = plt.subplots(figsize=(10, 6))

plt.plot(t, trajectory[0::10], marker='o')
plt.legend([f"Azymut obiektu nr {i+1}" for i in range(4)])
plt.axhline(y=90, color='g', linestyle='-')
plt.axhline(y=180, color='m', linestyle='-')
plt.axhline(y=270, color='y', linestyle='-')
plt.axhline(y=360, color='b', linestyle='-')

plt.title(sys.argv[1])
ax1.set_xlabel('Czas [t]')
ax1.set_ylabel('Azymut [°]')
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

stem = Path(sys.argv[1]).stem  # Gets "obj_at_deg90"
plt.savefig(f'azymut/{stem}.svg', format='svg')

plt.figure()
t = np.linspace(0, len(perf), len(perf)-1)
plt.plot(t, perf[1:])
plt.grid(True, linestyle='--', alpha=0.7)
plt.xlabel('n')
plt.ylabel('t [ms]')
plt.savefig(f'azymut/{stem}_perf.svg', format='svg')

with open(f'azymut/{stem}.txt', 'w') as f:
    for sample in trajectory:
        f.write(f"{sample}\n")

with open(f'azymut/{stem}_perf.txt', 'w') as f:
    for sample in perf:
        f.write(f"{sample}\n")

