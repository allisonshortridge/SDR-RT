# SDR-RT Transmitter
# Author: Andrew Bailey Sunderland
# File: generate_sine_lut.py
# Generates the sine lookup table with 1024 hex values, 
# including negative values (using 16-bit two's complement),
# will be used with phase accumulator in DDS.

from math import sin, pi

table_size = 1024
max_amplitude = 2**15 - 1   # Signed 16-bit maximum: 32767, minimum: -32767

# Generate sine samples and save as hexadecimal
with open("sine_lut.mem", "w") as file:
    for i in range(table_size):
        phase = 2 * pi * i / table_size
        sample = round(max_amplitude * sin(phase))

        # Convert signed value to 16-bit two's complement
        hex_value = sample & 0xFFFF

        file.write(f"{hex_value:04X}\n")