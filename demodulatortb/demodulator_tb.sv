`timescale 1ns / 1ps

//I/Q samples are read from a file
//as if signal has gone through XADC, downsamplers, and rader filter

module testbench_demod_only();
    reg clock;
    reg reset;
    reg ready;
    reg [1:0] mode;

    reg [19:0] data_in_i; //inphase input
    reg [19:0] data_in_q; //quadrature input
    wire [15:0] data_out; //demodulated output
    wire ready_out; //demodulator output valid
    integer i;
    integer fd;
    integer count;

    //memory to hold test vectors: each line is {I[19:0], Q[19:0]}
    reg [39:0] test_data [49999:0];

    demodulator demod(clock, reset, mode, ready, data_in_i, data_in_q, data_out, ready_out);   //demodulation

    always #5 clock = ~clock;

    initial
    begin
        clock = 1'b0;
        reset = 1'b1;
        ready = 1'b0;
        data_in_i = 20'h00000;
        data_in_q = 20'h00000;
        count = 0;
        mode = 2'b10;   //00 = PM, 01 = FM, 10 = DSB-AM, 11 = DSB-SC
        //read in test vectors
        $readmemb("C:/Users/Asra/Desktop/Class Stuff/Fall 2026/capstone project files/am_iq.txt", test_data);
        #40;
        reset = 1'b0;

        //for each test vector apply inputs
        //ready is a one-clock strobe, one per I/Q sample.
        //10 clocks per sample keeps the sim fast; on hardware 100 kS/s is 1000 clocks.
        for (i = 0; i < 50000; i = i + 1)
        begin
            @(posedge clock);
            data_in_i <= test_data[i][39:20];
            data_in_q <= test_data[i][19:0];
            ready <= 1'b1;
            @(posedge clock);
            ready <= 1'b0;
            repeat (8) @(posedge clock);
        end
        repeat (50) @(posedge clock);
        $display("wrote %0d samples", count);
        $fclose(fd);
        $stop;
    end
endmodule
