`timescale 1ns / 1ps

module receiver_top(
    input wire clock,
    input wire reset,
    input wire ready,
    input wire signed [15:0] adc_data,
    output wire signed [15:0] data_out,
    output wire valid_out
    );

    wire  [19:0] data_out_ds2;
    wire  [19:0] data_out_i4;
    wire  [19:0] data_out_q4;
    wire  [19:0] data_out_i;
    wire  [19:0] data_out_q;
    wire  [15:0] data_out_demod;
    wire  [19:0] data_out_lp;
    wire ready_out_ds2;
    wire ready_out_rader;
    wire ready_out_i;
    wire ready_out_q;
    wire ready_out_demod;
    
    // necessary if sampling at 800kHz, not necessary if sampling at 400kHz
   downsampler_2 ds2(clock, reset, ready, {{4{adc_data[15]}},adc_data}, data_out_ds2, ready_out_ds2);    
    
    // if sampling at 800kHz
    rader_filters rf(clock, reset, ready_out_ds2, data_out_ds2, data_out_i4, data_out_q4, ready_out_rader); 
    // if sampling at 400kHz 
    //rader_filters rf(clock, reset, ready, {{4{adc_data[15]}},adc_data}, data_out_i4, data_out_q4, ready_out_rader);
    
    downsampler_4 ds4_1(clock, reset, ready_out_rader, data_out_i4, data_out_i, ready_out_i);
    
    downsampler_4 ds4_2(clock, reset, ready_out_rader, data_out_q4, data_out_q, ready_out_q);
    
    // 00 = PM, 01 = FM, 10 = DSB-AM, 11 = DSB-SC
    demodulator demod(clock, reset, 2'b11, ready_out_i, data_out_i, data_out_q, data_out_demod, ready_out_demod);
    
    lowpass_filter lpf(clock, reset, ready_out_demod, {{4{data_out_demod[15]}},data_out_demod}, data_out, valid_out);
    
   
endmodule

