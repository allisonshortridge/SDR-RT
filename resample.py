# SDR-RT Transmitter
# File: resample.py
# Have to resample from 1 MHz to 800 kHz for receiver input.

from pathlib import Path

import numpy as np
from scipy.signal import resample_poly

folder = Path(__file__).resolve().parent

def read_csv(filename):
    return np.loadtxt(folder / filename, delimiter=",", skiprows=1, usecols=1)

def convert_to_800k(samples):
    # Resample 1 MHz -> 800 kSPS (4/5), including an antialias FIR filter.
    # Round and clamp to the transmitter's original signed 16-bit range.
    samples = resample_poly(samples, 4, 5)
    return np.clip(np.rint(samples), -32768, 32767).astype(np.int64)

def write_mem(filename, samples):
    # Sign-extend the 16-bit sample to a 20-bit two's-complement bit pattern.
    # No DC offset or amplitude scaling is applied.
    with (folder / filename).open("w") as file:
        for sample in samples:
            file.write(f"{int(sample) & 0xfffff:020b}\n")

tx_samples = read_csv("tx_samples_1mhz.csv")
tx_original = read_csv("tx_message_1mhz.csv")

if len(tx_samples) != len(tx_original):
    raise ValueError("Transmitted and original message files must have the same length.")

rx_samples = convert_to_800k(tx_samples)
rx_original = convert_to_800k(tx_original)

write_mem("rx_samples.mem", rx_samples)
write_mem("rx_original.mem", rx_original)

print(f"Converted {len(tx_samples)} samples at 1 MHz to {len(rx_samples)} at 800 kSPS.")
print("Created rx_samples.mem and rx_original.mem (signed 20-bit binary, no offset).")