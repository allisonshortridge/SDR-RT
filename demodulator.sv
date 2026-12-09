`timescale 1ns / 1ps

//PM : phase - tracked carrier phase
//FM : phase[n] - phase[n - 1]
//DSB-AM : |z|
//DSB-SC : +|z| or -|z|
//
//input = {Q[15:0], I[15:0]}
//output = {phase[15:0]
//
//WIDTH: width of i/q
//IQ_SHIFT: scale i/q for CORDIC
//KP_DSB/KI_DSB: DSB_SC loop, corrects phase and corrects for carrier frequency offset
//KP_PM: PM loop, value for how fast receiver follows carrier phase
//FLL_K: duration of estimation of carrier offset
//DC_K: dc block cutoff

module demodulator #(parameter WIDTH = 20, parameter IQ_SHIFT = 2, parameter KP_DSB = 5, 
                    parameter KI_DSB = 10, parameter KP_PM = 9, parameter FLL_K = 12, parameter DC_K = 10)
    (
    input logic clk,
    input logic rst,
    input logic [1:0] mode, //00 = PM, 01 = FM, 10 = DSB-AM, 11 = DSB-SC
    input logic ready, //new I/Q sample on data_in_i / data_in_q
    input logic [WIDTH-1:0] data_in_i, //inphase
    input logic [WIDTH-1:0] data_in_q, //quadrature
    output logic [15:0] data_out, //demodulated signal
    output logic ready_out //high for one clock when data_out holds new sample
    );

    //CORDIC inputs/outputs
    logic signed [WIDTH-1:0] i_shift;
    logic signed [WIDTH-1:0] q_shift;
    logic signed [15:0] cordic_x; //i
    logic signed [15:0] cordic_y; //q
    logic cordic_valid;
    logic [31:0] cordic_data;
    logic signed [15:0] phase;
    logic [15:0] magnitude;

    //saved values from previous samples
    logic signed [31:0] theta; //carrier phase
    logic signed [31:0] omega; //carrier frequency
    logic signed [15:0] phase_1; //phase[n - 1]
    logic signed [23:0] dc_in_1;
    logic signed [23:0] dc_out_1;

    //per-sample logic needed for calculations
    logic signed [15:0] phase_err; //phase - carrier phase
    logic signed [15:0] phase_err2; //2 * phase_err (wrapped)
    logic signed [15:0] loop_err;
    logic pos; //DSB-SC sign: 1 when |phase_err| < pi/2
    logic signed [31:0] loop_err32;
    logic signed [31:0] kp_term;
    logic signed [31:0] ki_term;
    logic signed [15:0] dphase; //phase[n] - phase[n - 1]
    logic signed [31:0] dphase32;
    logic signed [31:0] fll_term;
    logic signed [23:0] magnitude24;
    logic signed [23:0] dphase24;
    logic signed [23:0] dc_in_0;
    logic signed [23:0] dc_out_0;
    logic signed [23:0] result;

    //scale i/q for CORDIC
    always_comb begin
        i_shift = $signed(data_in_i) >>> IQ_SHIFT;
        q_shift = $signed(data_in_q) >>> IQ_SHIFT;
        cordic_x = i_shift[15:0];
        cordic_y = q_shift[15:0];
    end

    //(i, q)->(magnitude, phase)
    cordic_translate cordic(
        .aclk(clk),
        .s_axis_cartesian_tvalid(ready),
        .s_axis_cartesian_tdata({cordic_y, cordic_x}),
        .m_axis_dout_tvalid(cordic_valid),
        .m_axis_dout_tdata(cordic_data)
        );

    assign phase = {cordic_data[29:16], 2'b00};
    assign magnitude = cordic_data[15:0];

    always_comb begin
        //phase error against the tracked carrier 
        phase_err = phase - theta[31:16];
        pos = (phase_err[15] == phase_err[14]); //top two bits 00 or 11 -> |error| < pi/2
        phase_err2 = phase_err <<< 1; //2 * error, wraps around +/-pi

        //loop error
        if (mode == 2'b11) loop_err = phase_err2 >>> 1; //wrap(2 * error) / 2, range +/-pi/2
        else loop_err = phase_err; //PM: plain phase error

        //apply phase correction
        loop_err32 = {loop_err, 16'h0000};
        if (mode == 2'b11) kp_term = loop_err32 >>> KP_DSB;
        else kp_term = loop_err32 >>> KP_PM;
        ki_term = loop_err32 >>> KI_DSB;

        //phase difference between samples
        dphase = phase - phase_1;
        dphase32 = {dphase, 16'h0000};
        fll_term = (dphase32 - omega) >>> FLL_K;

        //removes dc for AM/FM
        magnitude24 = {8'h00, magnitude};
        dphase24 = {{8{dphase[15]}}, dphase};
        if (mode == 2'b10) dc_in_0 = magnitude24; //AM
        else dc_in_0 = dphase24; //FM
        dc_out_0 = dc_in_0 - dc_in_1 + dc_out_1 - (dc_out_1 >>> DC_K); //apply correction shift

        //output for selected mode
        if (mode == 2'b00) result = {{8{phase_err[15]}}, phase_err};
        else if (mode == 2'b01) result = dc_out_0;
        else if (mode == 2'b10) result = dc_out_0;
        //DSB-SC
        else if (pos) result = magnitude24;
        else result = -magnitude24;
    end

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            theta <= 32'h00000000;
            omega <= 32'h00000000;
            phase_1 <= 16'h0000;
            dc_in_1 <= 24'h000000;
            dc_out_1 <= 24'h000000;
            data_out <= 16'h0000;
            ready_out <= 1'b0;
        end else begin
            ready_out <= cordic_valid;
            if (cordic_valid) begin
                phase_1 <= phase;
                dc_in_1 <= dc_in_0;
                dc_out_1 <= dc_out_0;
                data_out <= result[15:0];
                if (mode == 2'b11) begin
                    //DSB-SC
                    omega <= omega + ki_term;
                    theta <= theta + omega + ki_term + kp_term;
                end else begin
                    //PM, FM, DSB-AM
                    omega <= omega + fll_term;
                    theta <= theta + omega + kp_term;
                end
            end
        end
    end
endmodule
