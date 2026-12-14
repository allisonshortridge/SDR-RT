// SDR-RT Transmitter
// File: dds.v
// The phase register stores the current phase of the sine wave,
// and when dds_step is high, the accumulator will update.
// fm_word and pm_offset control the frequency and phase modulation,
// but when they are zero, no modulation is happening.
// The output phase_word goes to sine_lut.v.


module dds (
    input wire clk,
    input wire rst,
    input wire dds_step,
    input wire [31:0] carrier_word,
    input wire signed [31:0] fm_word,
    input wire signed [31:0] pm_offset,
    output wire [31:0] phase_word
);

    reg [31:0] phase_accumulator;

    // Update the phase accumulator
    always @(posedge clk) begin
        if (rst)
            phase_accumulator <= 32'd0;
        else if (dds_step)
            // Frequency modulation (if fm_word is zero, no modulation happens)
            phase_accumulator <= phase_accumulator + carrier_word + fm_word;
    end

    // Apply the phase modulation offset (if pm_offset is zero, no modulation happens)
    assign phase_word = phase_accumulator + pm_offset;

endmodule
