import numpy as np
import matplotlib.pyplot as plt

SNR = [14, 10, 9, 8, 7, 6, 3, 0, -3, -6, -10]

def mse(true_angle, estimate):
    return np.square(np.subtract(true_angle, estimate)).mean()


true_value = 90.0
measurments = []
mses = []
for snr in SNR:
    abs_errors = []
    with open(f'obj_at_deg90_snr{snr}.txt') as f:
        text_data = f.readlines()
    for line in text_data:
        trimmed_line = line.removeprefix('(')
        trimmed_line = trimmed_line.removesuffix(')\n')
        text_values = trimmed_line.split(',')
        measured_value = float((text_values[0].strip()))
        measurments.append(measured_value)
    mean_square_error = mse(true_value, measurments)
    mses.append(mean_square_error)
    print(mean_square_error)

with open('abs_errors.txt', 'w') as f:
    for err in mses:
        f.write(str(err))
        f.write('\n')

plt.plot(SNR, mses, marker='.', markersize=10)
plt.xlabel('SNR [dB]')
plt.ylabel('MSE $\\left[°^2\\right]$')
plt.grid(True)
plt.savefig('test.svg')
