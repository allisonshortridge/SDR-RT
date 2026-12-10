module downsampler_4 #(parameter WIDTH = 20)(
    input logic clk,
    input logic rst,
    input logic ready, // new sample on data_in
    input logic [WIDTH-1:0] data_in,
    output logic [WIDTH-1:0] data_out,
    output logic ready_out // high for one clock when data_out holds a new sample
    );

    logic [1:0] count = 2'b00;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            count <= 2'b00;
            data_out <= 20'h00000;
            ready_out <= 1'b0;
        end else begin
            ready_out <= 1'b0;                  // default: no new output this clock
            if (ready) begin
                if (count == 2'b11) begin
                    data_out <= data_in;        // keep every 4th sample
                    ready_out <= 1'b1;
                end
                count <= count + 2'b01;         // wraps around
            end
        end
    end

endmodule
