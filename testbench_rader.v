module testbench_rader();
 
    reg   clock;
    reg   reset;
    reg   ready;
    
    reg  [19:0] data_in;
    wire  [19:0] data_out1;
    wire  [19:0] data_out2;
    wire  [19:0] data_out3;
    wire  [19:0] data_out4;
    wire  [19:0] data_out5;
    wire  [19:0] data_out6;
    wire ready_out1;
    wire ready_out2;
    integer i;
    integer fd;
 
    // memory to hold our test vectors
    reg [19:0] test_data [100000:0];
    
    downsampler_2 ds2(reset, ready, data_in, data_out1, ready_out1);       
      
    rader_filters rf(ready_out1, reset, data_out1, data_out2, data_out3);
    
    downsampler_4 ds4_1(reset, ready_out1,data_out2, data_out4,ready_out2);
    
    downsampler_4 ds4_2(reset, ready_out1,data_out3, data_out5,ready_out3);
    
    lowpass_filter lpf(ready_out3, reset, data_out5, data_out6);
    
    always #5 clock = ~clock;
    
    initial
    begin
        clock = 1'b0;
        reset = 1'b1;
        ready = 1'b0;
        #10;
        reset = 1'b0;
        // read in our test vectors
        $readmemb("sample_received.txt", test_data);
        fd = $fopen("quadrature.txt","w");
        
        // for each test vector apply inputs
        for (i = 0; i < 100000; i = i + 1)
        begin
            data_in = test_data[i][19:0];
            ready = 1'b1;
            #5;
            ready = 1'b0; 
            if (i % 8 == 0) begin
                $fwrite(fd,"%b\n",data_out6);
            end
            #5;
        end
        $fclose(fd);
        $stop; 
    end
endmodule
