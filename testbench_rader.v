module testbench_rader();

    reg   clock;
    reg   reset;
    reg   ready;

    reg  [19:0] data_in;          // input data
    wire [19:0] data_in_dc;       // input data with the offset removed
    wire [19:0] data_out1;        // output of first downsampler
    wire [19:0] data_out2;        // inphase output
    wire [19:0] data_out3;        // quadrature output
    wire ready_out1;
    wire ready_out2;
    integer i;
    integer fd;
    integer count;

    // memory to hold our test vectors
    reg [19:0] test_data [1048575:0];

    // remove the XADC offset before the filters
    assign data_in_dc = data_in - 20'd32768;

    downsampler_2 ds2(clock, reset, ready, data_in_dc, data_out1, ready_out1);                  // 800 kS/s -> 400 kS/s

    rader_filters rf(clock, reset, ready_out1, data_out1, data_out2, data_out3, ready_out2);     // inphase and quadrature

    always #5 clock = ~clock;

    initial
    begin
        clock = 1'b0;
        reset = 1'b1;
        ready = 1'b0;
        data_in = 20'd32768;
        count = 0;
        // read in our test vectors
        $readmemb("sample_received.txt", test_data);
        fd = $fopen("rader_output.txt","w"); // change name to whatever you are capturing
        #40;
        reset = 1'b0;

        // for each test vector apply inputs
        for (i = 0; i < 200000; i = i + 1)
        begin
            @(posedge clock);
            data_in <= test_data[i][19:0];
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

    // write every rader output sample
    always @(posedge clock) begin
        if (ready_out2) begin
            $fwrite(fd,"%0d %0d\n",$signed(data_out2),$signed(data_out3));
            count = count + 1;
        end
    end
endmodule
