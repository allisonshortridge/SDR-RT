// SDR-RT Transmitter
// File: sine_lut.v
// Using the generated LUT, the 10 upper phase bits
// output an amplitude value for the corresponding phase.

module sine_lut (
    input wire [31:0] phase_word,
    output wire signed [15:0] carrier_sample
);

    // Memory containing 1024 signed 16-bit sine values
    reg signed [15:0] sine_table [0:1023];

    // Load the sine values
    initial begin
        $readmemh("sine_lut.mem", sine_table);
    end

    // Use the upper 10 phase bits to select a sine value
    assign carrier_sample = sine_table[phase_word[31:22]];

endmodule
