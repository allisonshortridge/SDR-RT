// SDR-RT Transmitter
// File: message_generator.v
// Generates signals needed for AM/FM/PM modulation
// and supports fixed or pseudorandom 64-bit binary.

module message_generator (
    input wire clk,
    input wire rst,
    input wire sample_tick,
    input wire [1:0] message_source,
    input wire [31:0] message_word,
    input wire [3:0] bit_rate,
    output reg signed [15:0] message_sample
);

    reg [31:0] message_phase;
    reg [9:0] bit_phase;
    reg [5:0] bit_index;
    reg [63:0] random_state;

    wire [10:0] bit_total;
    wire random_feedback;
    wire signed [15:0] sine_sample;

    // Fixed 64-bit and pseudorandom
    localparam [63:0] fixed_data = 64'hA5F03C69D2E7184B;
    localparam [63:0] random_seed = 64'hC8A57B1D93E2640F;

    // Accumulate bit timing using the selected rate in kbps
    assign bit_total = {1'b0, bit_phase} + bit_rate;

    // LFSR: x^64 + x^63 + x^61 + x^60 + 1
    assign random_feedback = random_state[63] ^ random_state[62]
                           ^ random_state[60] ^ random_state[59];

    sine_lut dut (
        .phase_word(message_phase),
        .carrier_sample(sine_sample)
    );

    // Generate message phase and binary timing
    always @(posedge clk) begin
        if (rst) begin
            message_phase <= 0;
            bit_phase <= 0;
            bit_index <= 0;
            random_state <= random_seed;
        end
        else if (sample_tick) begin
            // Advance the message's phase
            message_phase <= message_phase + message_word;

            // Update the binary timing for fixed or random 64-bit
            if (message_source == 2'd1 || message_source == 2'd2) begin
                // Advance one bit when count reaches 1000
                if (bit_total >= 11'd1000) begin
                    bit_phase <= bit_total - 11'd1000;
                    bit_index <= bit_index + 1;

                    // Update the LFSR only for pseudorandom messages
                    if (message_source == 2'd2) begin
                        if (bit_index == 6'd63)
                            random_state <= random_seed;
                        else
                            random_state <= {random_state[62:0], random_feedback};
                    end
                end
                else begin
                    bit_phase <= bit_total[9:0];
                end
            end
        end
    end

    // Select the message output
    always@(*) begin
        case (message_source)
            // Sine wave
            2'd0: message_sample = sine_sample;

            // Fixed binary: 1 = 32767, 0 = -32767
            2'd1: message_sample = fixed_data[6'd63 - bit_index] ? 16'sd32767 : -16'sd32767;

            // Pseudorandom binary: 1 = 32767, 0 = -32767
            2'd2: message_sample = random_feedback ? 16'sd32767 : -16'sd32767;

            // unused, just default
            default: message_sample = 16'sd0;
        endcase
    end

endmodule
