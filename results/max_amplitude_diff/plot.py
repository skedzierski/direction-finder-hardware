import numpy as np
import matplotlib.pyplot as plt

A = [1, 2, 3, 4]

true_value = 315.0
max_abs_errors = []
for f in A:
    abs_errors = []
    with open(f'azimuth_1_{f}_10bins.txt') as f:
        text_data = f.readlines()
    for line in text_data:
        trimmed_line = line.removeprefix('(')
        trimmed_line = trimmed_line.removesuffix(')\n')
        text_values = trimmed_line.split(',')
        measured_value = float((text_values[1].strip()))
        abs_errors.append(abs(measured_value-true_value))
    max_error = max(abs_errors)
    max_abs_errors.append(max_error)

with open('abs_errors.txt', 'w') as f:
    for err in max_abs_errors:
        f.write(str(err))
        f.write('\n')

plt.plot(A, max_abs_errors, marker='.')
plt.xlabel('różnica amplitud prążków')
plt.ylabel('bezwzględny błąd namiaru [°]')
plt.savefig('test.png')
