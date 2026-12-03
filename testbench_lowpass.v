module testbench_lowpass();
 
    reg   clock;
    reg   reset;
    reg   ready;
    
    reg  [19:0] data_in;
    wire  [19:0] data_out1;
    wire ready_out1;
    wire ready_out2;
    integer i;
    integer fd;
 
    // memory to hold our test vectors
    reg [19:0] test_data [100000:0];
            
    lowpass_filter lpf(clock, reset, data_in, data_out1);
    
    always #5 clock = ~clock;
    
    initial
    begin
        clock = 1'b0;
        reset = 1'b1;
        ready = 1'b0;
        #10;
        reset = 1'b0;
        // read in our test vectors
        $readmemb("lowpass_input.txt", test_data);
        fd = $fopen("lowpass_output.txt","w");
        
        // for each test vector apply inputs
        for (i = 0; i < 100000; i = i + 1)
        begin
            data_in = test_data[i][19:0];
            ready = 1'b1;
            #5;
            ready = 1'b0; 
            //if (i % 8 == 0) begin
            $fwrite(fd,"%b\n",data_out1);
            //end
            #5;
        end
        $fclose(fd);
        $stop; 
    end
endmodule
