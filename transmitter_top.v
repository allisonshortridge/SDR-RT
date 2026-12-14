// SDR-RT Transmitter
// File: transmitter_top.v
// Top file for the transmitter.

module transmitter_top (
    input wire clk,
    input wire rst,
    input wire [31:0] carrier_word,
    input wire [1:0] message_source,
    input wire [31:0] message_word,
    input wire [3:0] bit_rate,
    input wire [1:0] fm_pm_mode,
    input wire [1:0] am_mode,
    input wire signed [15:0] am_value,
    input wire signed [31:0] fm_value,
    input wire signed [31:0] pm_value,
    input wire noise_enable,
    input wire [15:0] noise_sigma,
    output wire signed [15:0] noisy_sample
);

    wire sample_tick;
    wire [31:0] phase_word;
    wire signed [31:0] fm_word;
    wire signed [31:0] pm_offset;
    wire signed [15:0] message_sample;
    wire signed [15:0] carrier_sample;
    wire signed [15:0] modulated_sample;

    // Generate the 1 MSPS sample timing
    sample_clock clock_dut (
        .clk(clk),
        .rst(rst),
        .sample_tick(sample_tick)
    );

    // Generate sinusoidal or binary (fixed or random) messages
    message_generator message_dut (
        .clk(clk),
        .rst(rst),
        .sample_tick(sample_tick),
        .message_source(message_source),
        .message_word(message_word),
        .bit_rate(bit_rate),
        .message_sample(message_sample)
    );

    // Calculate FM, PM, and AM adjustments
    modulator mod_dut (
        .message_sample(message_sample),
        .carrier_sample(carrier_sample),
        .fm_pm_mode(fm_pm_mode),
        .am_mode(am_mode),
        .am_value(am_value),
        .fm_value(fm_value),
        .pm_value(pm_value),
        .fm_word(fm_word),
        .pm_offset(pm_offset),
        .modulated_sample(modulated_sample)
    );

    // Generate the carrier phase with FM or PM
    dds dds_dut (
        .clk(clk),
        .rst(rst),
        .dds_step(sample_tick),
        .carrier_word(carrier_word),
        .fm_word(fm_word),
        .pm_offset(pm_offset),
        .phase_word(phase_word)
    );

    // Convert carrier phase into a sine amplitude
    sine_lut lut_dut (
        .phase_word(phase_word),
        .carrier_sample(carrier_sample)
    );

    // Add optional user-selected noise to the modulated carrier
    noise_channel noise_dut (
        .clk(clk),
        .rst(rst),
        .sample_tick(sample_tick),
        .modulated_sample(modulated_sample),
        .noise_enable(noise_enable),
        .noise_sigma(noise_sigma),
        .noisy_sample(noisy_sample)
    );

endmodule
