`timescale 1ns / 1ps

module rader_filters #(parameter WIDTH = 16)(
    input logic clk, // clock in
    input logic rst, // reset
    input logic [WIDTH-1:0] data_in, // data to be filtered
    output logic [WIDTH-1:0] data_out_i0, // inphase components - output of H1
    output logic [WIDTH-1:0] data_out_q0 // quadrature components - output of H2
    );
    
    // previous 3 inputs and 2 outputs
    logic [WIDTH-1:0] data_in0;
    logic [WIDTH-1:0] data_in1;
    logic [WIDTH-1:0] data_in2;
    logic [WIDTH-1:0] data_in3;
    logic [WIDTH-1:0] data_out_i1;
    logic [WIDTH-1:0] data_out_i2;
    logic [WIDTH-1:0] data_out_q1;
    logic [WIDTH-1:0] data_out_q2;
    
    logic [WIDTH:0] sum1;
    logic [WIDTH:0] sum2;
    logic [WIDTH:0] sum3;
    logic [WIDTH:0] sum4;
    logic [2*WIDTH-1:0] prod1;
    logic [2*WIDTH-1:0] prod2;
    
    
    // b^2 = 0.5846832
    // a^2 = 0.1380250
    // filter coefficients from Rader Paper 
    logic [WIDTH-1:0] a2 = 16'b1001010110101101;       
    logic [WIDTH-1:0] b2 = 16'b0010001101010101;
  
    
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            data_in0 <= 16'h0000;
            data_in1 <= 16'h0000;
            data_in2 <= 16'h0000;
            data_in3 <= 16'h0000;
            data_out_i1 <= 16'h0000;
            data_out_i2 <= 16'h0000;
            data_out_q1 <= 16'h0000;  
            data_out_q2 <= 16'h0000;
        end else begin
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
    
    always_comb begin
        // i[n] = x[n - 3] + a^2(i[n - 2] - x[n - 1]) 
        // q[n] = b^2(x[n] + q[n - 2]) - x[n - 2]
        sum1 = data_out_i2 + ~data_in1 + 1'b1;              // i[n - 2] - x[n - 1]
        sum2 = data_in0 + data_out_q2;                      // x[n] + q[n - 2]
        prod1 = a2*sum1[WIDTH-1:0];                         // a^2(i[n - 2] - x[n - 1])
        prod2 = b2*sum2[WIDTH-1:0];                         // b^2(x[n] + q[n - 2])
        sum3 = data_in3 + prod1[2*WIDTH-1:WIDTH];           // x[n - 3] + a^2(i[n - 2] - x[n - 1]) 
        sum4 = prod2[2*WIDTH-1:WIDTH] + ~data_in2 + 1'b1;   // b^2(x[n] + q[n - 2]) - x[n - 2]
        data_out_i0 = sum3[WIDTH:1];                        // i[n] = x[n - 3] + a^2(i[n - 2] - x[n - 1]) 
        data_out_q0 = sum4[WIDTH:1];                        // q[n] = b^2(x[n] + q[n - 2]) - x[n - 2]
        end

endmodule
