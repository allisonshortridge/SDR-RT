`timescale 1ns / 1ps
module rader_filters #(parameter WIDTH = 20)(
    input logic clk, // clock in
    input logic rst, // reset
    input logic in_valid, // new input sample on data_in
    input logic [WIDTH-1:0] data_in, // data to be filtered
    output logic [WIDTH-1:0] data_out_i0, // inphase components - output of H1
    output logic [WIDTH-1:0] data_out_q0, // quadrature components - output of H2
    output logic out_valid // high for one clock when data_out_i0/q0 holds new sample
    );
    
    // previous 3 inputs and 2 outputs
    logic signed [WIDTH-1:0] data_in0;
    logic signed [WIDTH-1:0] data_in1;
    logic signed [WIDTH-1:0] data_in2;
    logic signed [WIDTH-1:0] data_in3;
    logic signed [WIDTH-1:0] data_out_i1;
    logic signed [WIDTH-1:0] data_out_i2;
    logic signed [WIDTH-1:0] data_out_q1;
    logic signed [WIDTH-1:0] data_out_q2;
    
    logic [WIDTH:0] sum1;
    logic [WIDTH:0] sum2;
    //logic [WIDTH:0] sum3;
    //logic [WIDTH:0] sum4;
    logic signed [2*WIDTH-1:0] prod1;   // signed: data goes negative
    logic signed [2*WIDTH-1:0] prod2;
    logic signed [2*WIDTH-1:0] prod3;
    logic signed [2*WIDTH-1:0] prod4;
    
    
    // b^2 = 0.5846832
    // a^2 = 0.1380250
    // filter coefficients from Rader Paper 
    logic signed [WIDTH-1:0] a2 = 20'b00001001010110101101;       
    logic signed [WIDTH-1:0] b2 = 20'b00000010001101010101;
  
    
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            data_in0 <= 20'h00000;
            data_in1 <= 20'h00000;
            data_in2 <= 20'h00000;
            data_in3 <= 20'h00000;
            data_out_i1 <= 20'h00000;
            data_out_i2 <= 20'h00000;
            data_out_q1 <= 20'h00000;  
            data_out_q2 <= 20'h00000;
            out_valid <= 1'b0;
        end else begin
            out_valid <= in_valid;
            if (in_valid) begin   // only advance when a new sample arrives
                data_in0 <= data_in;
                data_in1 <= data_in0;
                data_in2 <= data_in1;
                data_in3 <= data_in2;
                data_out_i1 <= data_out_i0;
                data_out_i2 <= data_out_i1;
                data_out_q1 <= data_out_q0;
                data_out_q2 <= data_out_q1;
            end
        end
    end
    
    always_comb begin
        // i[n] = x[n - 3] + a^2(i[n - 2] - x[n - 1]) 
        // q[n] = b^2(x[n] + q[n - 2]) - x[n - 2]
        prod1 = a2*data_out_i2;
        prod2 = a2*data_in1;
        prod3 = b2*data_in0;
        prod4 = b2*data_out_q2;
        //sum1 = data_out_i2 - data_in1;              // i[n - 2] - x[n - 1]
        //sum2 = data_in0 + data_out_q2;                      // x[n] + q[n - 2]
        //prod1 = a2*sum1;                         // a^2(i[n - 2] - x[n - 1])
        //prod2 = b2*sum2;                         // b^2(x[n] + q[n - 2])
        sum1 = data_in3 + prod1[35:16] - prod2[35:16];            // x[n - 3] + a^2(i[n - 2] - x[n - 1]) 
        sum2 = prod3[35:16] + prod4[35:16] - data_in2;                // b^2(x[n] + q[n - 2]) - x[n - 2]  (sign fix)
        data_out_i0 = sum1[WIDTH-1:0];                        // i[n] = x[n - 3] + a^2(i[n - 2] - x[n - 1]) 
        data_out_q0 = sum2[WIDTH-1:0];                        // q[n] = b^2(x[n] + q[n - 2]) - x[n - 2]
        end

endmodule
