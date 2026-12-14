// SDR-RT Transmitter
// File: transmitter_demo_tb.v
// The CSV outputs are converted by resample.py into 800 kSPS
// signed 20-bit binary rx_samples.mem and rx_original.mem files.

`timescale 1ns / 1ps

module transmitter_demo_tb;

    // Change settings as needed
    localparam integer tx_sample_rate = 1000000;  // Must match sample_clock.v
    localparam integer capture_ms = 10;
    localparam integer carrier_hz = 100000;
    localparam integer message_hz = 1000;
    localparam [1:0] message_source_set = 2'd0;   // 0=sine, 1=fixed, 2=random
    localparam [3:0] bit_rate_set = 4'd10;        // 1-10 kbps for binary modes
    localparam [1:0] fm_pm_mode_set = 2'd0;       // 0=off, 1=FM, 2=PM
    localparam [1:0] am_mode_set = 2'd2;          // 0=off, 1=DSB-AM, 2=DSB-SC
    localparam integer am_percent = 50;           // 0-100, Q1.15 gain
    localparam integer fm_deviation_hz = 1000;    // beta = deviation/message_hz
    localparam integer pm_deviation_deg = 60;     // Phase deviation in degrees
    localparam integer noise_on = 0;              // 0=off, 1=on
    localparam integer noise_level = 1000;        // noise_sigma, signed-sample units

    // Don't change this
    localparam integer capture_samples = (tx_sample_rate * capture_ms) / 1000;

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
    reg signed [15:0] message_capture;
    integer sample_index;
    integer sample_file;
    integer reference_file;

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

    // 100 MHz board clock.
    always #5 clk = ~clk;

    // Capture the message driving the modulation at the same clock edge
    // that noise_channel registers the preceding modulated output sample.
    always @(posedge clk) begin
        if (rst)
            message_capture <= 16'sd0;
        else if (dut.sample_tick)
            message_capture <= dut.message_sample;
    end

    initial begin
        clk = 0;
        rst = 1;

        carrier_word = ((64'd4294967296 * carrier_hz) + tx_sample_rate / 2)
                       / tx_sample_rate;
        message_word = ((64'd4294967296 * message_hz) + tx_sample_rate / 2)
                       / tx_sample_rate;
        message_source = message_source_set;
        bit_rate = bit_rate_set;
        fm_pm_mode = fm_pm_mode_set;
        am_mode = am_mode_set;
        am_value = (am_percent >= 100) ? 16'sd32767
                                       : (am_percent * 32768 / 100);
        fm_value = ((64'd4294967296 * fm_deviation_hz) + tx_sample_rate / 2)
                   / tx_sample_rate;
        pm_value = ((64'd4294967296 * pm_deviation_deg) + 180) / 360;
        noise_enable = noise_on;
        noise_sigma = noise_level;

        sample_file = $fopen("tx_samples_1mhz.csv", "w");
        reference_file = $fopen("tx_message_1mhz.csv", "w");

        if (!sample_file || !reference_file) begin
            $display("FAIL: Could not open output files");
            $finish;
        end

        $fdisplay(sample_file, "sample_index,sample_value");
        $fdisplay(reference_file, "sample_index,message_value");

        repeat (2) @(negedge clk);
        rst = 0;

        // Each sample_tick pulse is registered inside sample_clock.v.
        // On the following rising clk edge, noise_channel updates noisy_sample.
        // The #1 delay lets the nonblocking assignments finish before export.
        for (sample_index = 0; sample_index < capture_samples;
             sample_index = sample_index + 1) begin
            @(posedge dut.sample_tick);
            @(posedge clk);
            #1;
            $fdisplay(sample_file, "%0d,%0d", sample_index, noisy_sample);
            $fdisplay(reference_file, "%0d,%0d", sample_index, message_capture);
        end

        $fclose(sample_file);
        $fclose(reference_file);

        $display("PASS: Exported %0d transmitter samples at %0d Hz",
                 capture_samples, tx_sample_rate);
        $display("Files: tx_samples_1mhz.csv, tx_message_1mhz.csv");
        $finish;
    end

endmodule
