// SDR-RT Transmitter
// File: modulator.v
// Selects frequency, phase, and amplitude modulation values,
// frequency and phase will be completed in dds.v,
// amplitude is scaled and completed here in modulator.v.

module modulator (
    input wire signed [15:0] message_sample,
    input wire signed [15:0] carrier_sample,
    input wire [1:0] fm_pm_mode,
    input wire [1:0] am_mode,
    input wire signed [15:0] am_value, // amplitude modulation index (0 to 32767)
    input wire signed [31:0] fm_value, // maximum frequency deviation like +- 5 kHz
    input wire signed [31:0] pm_value, // maximum phase deviation like +- 90 degrees
    output reg signed [31:0] fm_word,
    output reg signed [31:0] pm_offset,
    output reg signed [15:0] modulated_sample
);

    wire signed [47:0] fm_product;
    wire signed [47:0] pm_product;
    wire signed [31:0] am_product;
    wire signed [16:0] am_scale;
    wire signed [32:0] am_carrier_product;
    wire signed [47:0] suppressed_product;

    // FM and PM adjustments from the message
    assign fm_product = message_sample * fm_value;
    assign pm_product = message_sample * pm_value;

    // Amplitude modulation values
    assign am_product = message_sample * am_value;
    assign am_scale = 17'sd32768 + (am_product >>> 15); // 1 + u*m(t)
    assign am_carrier_product = carrier_sample * am_scale;
    assign suppressed_product = carrier_sample * am_product;

    // Select frequency or phase modulation
    always@(*) begin
        fm_word = 0;
        pm_offset = 0;

        case (fm_pm_mode)
            // divide by 2^15 or arithmetic right shift by 15
            2'd1: fm_word = fm_product >>> 15;
            2'd2: pm_offset = pm_product >>> 15;
            default: ; // 2'd0, nothing happens
        endcase
    end

    // Apply amplitude modulation to the carrier
    always@(*) begin
        case (am_mode)
            // DSB-AM needs to divide by another 2 because of a 1+1 edge case, so 2^16
            2'd1: modulated_sample = am_carrier_product >>> 16; // DSB-AM
            2'd2: modulated_sample = suppressed_product >>> 30; // DSB-SC
            default: modulated_sample = carrier_sample; // 2'd0, nothing happens
        endcase
    end

endmodule
