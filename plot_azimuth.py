import ast
import numpy as np
from matplotlib import pyplot as plt
import sys
from pathlib import Path

input_path = Path(sys.argv[1])
samples = []
with input_path.open() as f:
    for line_number, line in enumerate(f, start=1):
        if not line.strip():
            continue
        try:
            values = ast.literal_eval(line)
            sample = np.asarray(values, dtype=float)
        except (SyntaxError, ValueError, TypeError) as error:
            raise ValueError(f"{input_path}:{line_number}: invalid sample") from error
        samples.append(sample)

if not samples:
    raise ValueError(f"{input_path}: no samples found")

stem = input_path.stem
directory = input_path.parent

trajectory = np.asarray(samples)

t = np.linspace(0, 1, len(trajectory))
fig, ax1 = plt.subplots(figsize=(10, 6))

plt.plot(t, trajectory)
plt.legend([f"Azymut obiektu nr {i+1}" for i in range(len(trajectory[0]))])
plt.axhline(y=90, color='g', linestyle='-')
plt.axhline(y=180, color='m', linestyle='-')
plt.axhline(y=270, color='y', linestyle='-')
plt.axhline(y=360, color='b', linestyle='-')

ax1.set_xlabel('t [s]')
ax1.set_ylabel('azymut [°]')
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

plt.savefig(f'{Path.joinpath(directory, stem)}.svg', format='svg')