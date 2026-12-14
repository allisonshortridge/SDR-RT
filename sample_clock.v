// SDR-RT Transmitter
// File: sample_clock.v
// Tracks sample period and tells the DDS to update.

module sample_clock (
    input wire clk,
    input wire rst,
    output reg sample_tick
);

    reg [6:0] counter;

    // Generate one sample tick every 100 clock cycles
    always @(posedge clk) begin
        if (rst) begin
            counter <= 0;
            sample_tick <= 0;
        end
        else if (counter == 99) begin
            counter <= 0;
            sample_tick <= 1;
        end
        else begin
            counter <= counter + 1;
            sample_tick <= 0;
        end
    end

endmodule
