NUM_VALUES = 4096
MAX_VAL = 256
OUTPUT_FILE = "memory.coe"

with open(OUTPUT_FILE, "w") as f:
    f.write("memory_initialization_radix=16;\n")
    f.write("memory_initialization_vector=\n")

    for i in range(NUM_VALUES):
        value = i % MAX_VAL
        word = f"{value:08X}"  # 32-bit hex word

        if i == NUM_VALUES - 1:
            f.write(f"{word};\n")
        else:
            f.write(f"{word},\n")

print(f"Generated {OUTPUT_FILE} with {NUM_VALUES} 32-bit values.")