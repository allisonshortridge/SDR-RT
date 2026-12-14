
module testbench_receiver();
 
    reg   clock;
    reg   reset;
    reg   ready;
    
    reg  signed [15:0] data_in;
    wire  signed [15:0] data_out;
    wire ready_out1;
    integer i;
    integer fd;
 
    // memory to hold our test vectors
    reg signed [19:0] test_data [8000:0];
    
    receiver_top receiver(clock, reset, ready, data_in, data_out, ready_out1);
    
    always #625 clock = ~clock;
    
    initial
    begin
        clock = 1'b0;
        reset = 1'b1;
        ready = 1'b0;
        #2500;
        reset = 1'b0;
        // read in our test vectors
        $readmemb("rx_samples.mem", test_data);
        fd = $fopen("rx_samples_out.txt","w");
        
        // for each test vector apply inputs
        for (i = 0; i < 8000; i = i + 1)
        begin
            data_in = test_data[i][15:0];
            ready = 1'b1;
            #1250;
            ready = 1'b0; 
            if (i % 8 == 0) begin
                $fwrite(fd,"%b\n",data_out6);
            end
            #1250;
        end
        $fclose(fd);
        $stop; 
    end
endmodule
