`timescale 1ns / 1ps

module lowpass_filter #(parameter WIDTH = 20)(
    input logic clk, // clock in
    input logic rst, // reset
    input logic [WIDTH-1:0] data_in, // data to be filtered
    output logic [WIDTH-1:0] data_out_0 // filtered data
    );
    
    // previous 3 inputs and 2 outputs
    logic [WIDTH-1:0] data_in0;
    logic [WIDTH-1:0] data_in1;
    logic [WIDTH-1:0] data_in2;
    logic [WIDTH-1:0] data_in3;
    logic [WIDTH-1:0] data_out_1;
    logic [WIDTH-1:0] data_out_2;
    logic [WIDTH-1:0] data_out_3;
    
    logic [WIDTH:0] sum1;
    logic [2*WIDTH-1:0] prod1;
    logic [2*WIDTH-1:0] prod2;
    logic [2*WIDTH-1:0] prod3;
    logic [2*WIDTH-1:0] prod4;
    logic [2*WIDTH-1:0] prod5;
    
    
    // b^2 = 0.5846832
    // a^2 = 0.1380250
    // filter coefficients from Rader Paper 
    //logic [19:0] a1 = 20'b11100011100010101101;     
    logic [19:0] a1 = 20'b00011100011101010010;
    logic [19:0] a2 = 20'b00001100110100000001;            
    logic [19:0] b0 = 20'b00000000000101101000;
    logic [19:0] b1 = 20'b00000000001011010111;       
    logic [19:0] b2 = 20'b00000000000101101000;
  
    
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            data_in0 <= 20'h00000;
            data_in1 <= 20'h00000;
            data_in2 <= 20'h00000;
            data_in3 <= 20'h00000;
            data_out_1 <= 20'h00000;
            data_out_2 <= 20'h00000;
            data_out_3 <= 20'h00000;  
        end else begin
            data_in0 <= data_in;
            data_in1 <= data_in0;
            data_in2 <= data_in1;
            data_in3 <= data_in2;
            data_out_1 <= data_out_0;
            data_out_2 <= data_out_1;
            data_out_3 <= data_out_2;
        end
    end
    
    always_comb begin
        prod1 = b0*data_in0;
        prod2 = b1*data_in1;
        prod3 = b2*data_in2;
        prod4 = a1*data_out_1;
        prod5 = a2*data_out_2;
        sum1 = prod1[35:16] + prod2[35:16] + prod3[35:16] + prod4[35:16] - prod5[35:16];
        data_out_0 = sum1[19:0];
    end

endmodule
