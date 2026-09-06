import numpy as np
import matplotlib.pyplot as plt

F = [10, 5, 4, 3, 2, 1.5, 1.47, 1.465, 1.46484, 1.45]

true_value = 45.0
rel_errors = []
for f in F:
    abs_errors = []
    with open(f'azimuth_{f}khz_3bins.txt') as f:
        text_data = f.readlines()
    for line in text_data:
        trimmed_line = line.removeprefix('(')
        trimmed_line = trimmed_line.removesuffix(')\n')
        text_values = trimmed_line.split(',')
        measured_value = float((text_values[1].strip()))
        abs_errors.append(abs(measured_value-true_value))
    max_error = max(abs_errors)
    max_rel_error = max_error/true_value
    rel_errors.append(max_rel_error)
    print(max_rel_error)

with open('rel_errors.txt', 'w') as f:
    for err in rel_errors:
        f.write(str(err))
        f.write('\n')

plt.plot(F, rel_errors, marker='.')
plt.savefig('test.png')
