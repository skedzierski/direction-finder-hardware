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

fs = 2e6
fpga = rimlib.rim_module("/dev/ttyACM0")


energy_north, energy_south, energy_east, energy_west = fpga.get_energy()

t = np.linspace(0, 1, len(energy_north))

# ==========================================
# 2. GRID SETUP
# ==========================================
# figsize=(width, height) in inches. Adjust as needed.
fig, axs = plt.subplots(2, 2, figsize=(10, 8))

# ==========================================
# 3. PLOTTING & CUSTOMIZATION
# ==========================================
x_axis_text = 't [s]'
y_axis_text = 'Energia [J]'
# --- Top Left Graph ---
axs[0, 0].plot(t, energy_north)
axs[0, 0].set_title("N")
axs[0, 0].set_xlabel(x_axis_text)
axs[0, 0].set_ylabel(y_axis_text)
axs[0, 0].grid(True)  # Adds a grid background (optional)

# --- Top Right Graph ---
axs[0, 1].plot(t, energy_south)
axs[0, 1].set_title("S")
axs[0, 1].set_xlabel(x_axis_text)
axs[0, 1].set_ylabel(y_axis_text)
axs[0, 1].grid(True)

# --- Bottom Left Graph ---
axs[1, 0].plot(t, energy_east)
axs[1, 0].set_title("E")
axs[1, 0].set_xlabel(x_axis_text)
axs[1, 0].set_ylabel(y_axis_text)
axs[1, 0].grid(True)

# --- Bottom Right Graph ---
axs[1, 1].plot(t, energy_west) # Example using a scatter plot
axs[1, 1].set_title("W")
axs[1, 1].set_xlabel(x_axis_text)
axs[1, 1].set_ylabel(y_axis_text)
axs[1, 1].grid(True)


# Automatically adjusts spacing so labels and titles don't overlap
plt.tight_layout()

# Display the plot
stem = Path(sys.argv[1]).stem  # Gets "obj_at_deg90"
plt.savefig(f'energia/{stem}.svg', format='svg')

with open(f'energia/energia_n_{stem}.txt', 'w') as f:
    for sample in energy_north:
        f.write(f"{sample}\n")

with open(f'energia/energia_e_{stem}.txt', 'w') as f:
    for sample in energy_east:
        f.write(f"{sample}\n")

with open(f'energia/energia_w_{stem}.txt', 'w') as f:
    for sample in energy_west:
        f.write(f"{sample}\n")

with open(f'energia/energia_s_{stem}.txt', 'w') as f:
    for sample in energy_south:
        f.write(f"{sample}\n")

