
content1 = 'memory_initialization_radix=16;\nmemory_initialization_vector=\n'
content2 = 'memory_initialization_radix=16;\nmemory_initialization_vector=\n'
content3 = 'memory_initialization_radix=16;\nmemory_initialization_vector=\n'
content4 = 'memory_initialization_radix=16;\nmemory_initialization_vector=\n'
for i in range(4096):
    content1 += 'aabbccdd,\n'
    content2 += 'aabbccdd,\n'
    content3 += 'aabbccdd,\n'
    content4 += 'ffeeddaa,\n'

with open('file1.coe', 'w') as coe:
    coe.write(content1)

with open('file2.coe', 'w') as coe:
    coe.write(content2)

with open('file3.coe', 'w') as coe:
    coe.write(content3)

with open('file4.coe', 'w') as coe:
    coe.write(content4)