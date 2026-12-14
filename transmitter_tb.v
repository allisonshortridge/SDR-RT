// SDR-RT Transmitter
// File: transmitter_tb.v
// Testbench for the transmitter.

`timescale 1ns / 1ps

module transmitter_tb;

    reg clk;
    reg rst;

    reg [31:0] carrier_word;
    reg [1:0] message_source;
    reg [31:0] message_word;
    reg [3:0] bit_rate;
    reg [1:0] fm_pm_mode;
    reg [1:0] am_mode;

    reg signed [15:0] am_value;
    reg signed [31:0] fm_value;
    reg signed [31:0] pm_value;

    reg noise_enable;
    reg [15:0] noise_sigma;

    wire signed [15:0] noisy_sample;

    reg signed [15:0] first_sample;
    reg signed [15:0] clean_sample;
    reg [63:0] expected_state;
    reg expected_bit;

    integer i;
    integer noise_changes;  // confirm noise is changing accurately
    time first_time;        // confirm all periods are 10 us

    transmitter_top dut (
        .clk(clk),
        .rst(rst),
        .carrier_word(carrier_word),
        .message_source(message_source),
        .message_word(message_word),
        .bit_rate(bit_rate),
        .fm_pm_mode(fm_pm_mode),
        .am_mode(am_mode),
        .am_value(am_value),
        .fm_value(fm_value),
        .pm_value(pm_value),
        .noise_enable(noise_enable),
        .noise_sigma(noise_sigma),
        .noisy_sample(noisy_sample)
    );

    // Generate a 100 MHz clock
    always #5 clk = ~clk;

    // Check the FM, PM, and AM calculations
    task automatic check_modulation;
        reg signed [47:0] phase_product;
        reg signed [31:0] am_product_expected;
        reg signed [16:0] am_scale_expected;
        reg signed [32:0] am_carrier_expected;
        reg signed [47:0] suppressed_expected;

        reg signed [31:0] fm_expected;
        reg signed [31:0] pm_expected;
        reg signed [15:0] sample_expected;

        begin
            fm_expected = 0;
            pm_expected = 0;

            // Calculate the expected FM or PM adjustment
            case (fm_pm_mode)
                2'd1: begin
                    phase_product = dut.message_sample * fm_value;
                    fm_expected = phase_product >>> 15;
                end

                2'd2: begin
                    phase_product = dut.message_sample * pm_value;
                    pm_expected = phase_product >>> 15;
                end

                default: ;
            endcase

            // Calculate the expected amplitude modulation
            am_product_expected = dut.message_sample * am_value;
            am_scale_expected = 17'sd32768 + (am_product_expected >>> 15);
            am_carrier_expected = dut.carrier_sample * am_scale_expected;
            suppressed_expected = dut.carrier_sample * am_product_expected;

            case (am_mode)
                2'd1: sample_expected = am_carrier_expected >>> 16;
                2'd2: sample_expected = suppressed_expected >>> 30;
                default: sample_expected = dut.carrier_sample;
            endcase

            // Compare the expected values with the transmitter
            if (dut.fm_word !== fm_expected ||
                dut.pm_offset !== pm_expected ||
                dut.modulated_sample !== sample_expected) begin

                $display("FAIL: Modulation calculation at %0t", $time);
                $finish;
            end
        end
    endtask

    // Wait for sample updates before checking
    task automatic check_after;
        input integer ticks;

        begin
            repeat (ticks) @(posedge dut.sample_tick);
            @(posedge clk);
            #1;
            check_modulation;
        end
    endtask

    // Check the noise channel output at every sample update
    always @(posedge clk) begin
        if (!rst && dut.sample_tick) begin
            clean_sample = dut.modulated_sample; // store before noise is added
            #1;

            if (!noise_enable && noisy_sample !== clean_sample) begin
                $display("FAIL: Incorrect output with noise disabled");
                $finish;
            end

            if (noise_enable && noisy_sample !== clean_sample)
                noise_changes = noise_changes + 1;
        end
    end

    initial begin
        clk = 0;
        rst = 1;
        noise_changes = 0;

        // Initial transmitter settings
        carrier_word = 32'd429496730;  // 100 kHz
        message_word = 32'd4294967;    // 1 kHz
        message_source = 2'd0;
        bit_rate = 4'd10;
        fm_pm_mode = 2'd0;
        am_mode = 2'd0;

        // % * 2^15
        am_value = 16'sd16384;        // 50% AM

        // (f_out * 2^32) / 1 MSPS
        fm_value = 32'sd21474836;     // +/- 5 kHz

        // (theta / 360) * 2^32
        pm_value = 32'sd1073741824;   // +/- 90 degrees
        noise_enable = 0;
        noise_sigma = 16'd1000;

        repeat (2) @(negedge clk);
        rst = 0;

        // Test 1: Unmodulated 100 kHz carrier
        $display("Test 1: Unmodulated carrier");

        repeat (2) @(posedge dut.sample_tick);
        @(posedge clk);
        #1;

        first_sample = noisy_sample;
        first_time = $time;

        repeat (10) @(posedge dut.sample_tick);
        @(posedge clk);
        #1;

        if (noisy_sample !== first_sample ||
            ($time - first_time) != 10000) begin
            $display("FAIL: Incorrect carrier period");
            $finish;
        end

        $display("PASS: 100 kHz carrier");

        // Test 2: DSB-AM
        @(negedge clk);
        am_mode = 2'd1;
        check_after(250);
        check_after(500);
        check_after(250);
        $display("PASS: DSB-AM");

        // Test 3: DSB-SC
        @(negedge clk);
        am_mode = 2'd2;
        check_after(250);
        check_after(500);
        check_after(250);
        $display("PASS: DSB-SC");

        // Test 4: Frequency modulation
        @(negedge clk);
        am_mode = 2'd0;
        fm_pm_mode = 2'd1;
        check_after(250);
        check_after(500);
        check_after(250);
        $display("PASS: FM");

        // Test 5: Phase modulation
        @(negedge clk);
        fm_pm_mode = 2'd2;
        check_after(250);
        check_after(500);
        check_after(250);
        $display("PASS: PM");

        // Test 6: Simultaneous FM and DSB-AM
        @(negedge clk);
        fm_pm_mode = 2'd1;
        am_mode = 2'd1;
        check_after(250);
        check_after(500);
        check_after(250);
        $display("PASS: FM + DSB-AM");

        // Test 7: Simultaneous PM and DSB-SC
        @(negedge clk);
        fm_pm_mode = 2'd2;
        am_mode = 2'd2;
        check_after(250);
        check_after(500);
        check_after(250);
        $display("PASS: PM + DSB-SC");

        // Test 8: Noise enabled
        @(negedge clk);
        fm_pm_mode = 2'd0;
        am_mode = 2'd0;
        noise_enable = 1;
        $display("Test 8: Gaussian-like noise");

        repeat (200) @(posedge dut.sample_tick);
        @(posedge clk);
        #1;

        if (noise_changes == 0) begin
            $display("FAIL: Noise did not change the output");
            $finish;
        end

        $display("PASS: Noise added to carrier");

        // Test 9: Fixed binary message at 10 kbps
        @(negedge clk);
        rst = 1;
        noise_enable = 0;
        message_source = 2'd1;
        fm_pm_mode = 2'd1;

        repeat (2) @(negedge clk);
        rst = 0;
        #1;

        $display("Test 9: Fixed binary FM");

        if (dut.message_sample !== 16'sd32767) begin
            $display("FAIL: First fixed bit");
            $finish;
        end

        repeat (100) @(posedge dut.sample_tick);
        @(posedge clk);
        #1;

        if (dut.message_sample !== -16'sd32767) begin
            $display("FAIL: Second fixed bit");
            $finish;
        end

        $display("PASS: Fixed binary timing");

        // Test 10: First 8 pseudorandom bits
        @(negedge clk);
        rst = 1;
        message_source = 2'd2;

        repeat (2) @(negedge clk);
        rst = 0;
        #1;

        expected_state = 64'hC8A57B1D93E2640F;
        $display("Test 10: Pseudorandom binary FM");

        for (i = 0; i < 64; i = i + 1) begin
            expected_bit = expected_state[63] ^ expected_state[62]
                         ^ expected_state[60] ^ expected_state[59];

            if (dut.message_sample !==
                (expected_bit ? 16'sd32767 : -16'sd32767)) begin
                $display("FAIL: Random bit %0d", i);
                $finish;
            end

            repeat (100) @(posedge dut.sample_tick);
            @(posedge clk);
            #1;

            expected_state = {expected_state[62:0], expected_bit};
        end

        $display("PASS: 64 pseudorandom bits");
        $display("Transmitter simulation done");
        $finish;
    end

endmodule
