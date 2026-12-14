module downsampler_2 #(parameter WIDTH = 20)(
    input logic clk,
    input logic rst,
    input logic ready,
    input logic [WIDTH-1:0] data_in,
    output logic [WIDTH-1:0] data_out,
    output logic ready_out
    );
    // need to add bits in order to shift up by 1? 2? bits after scaling down to receive signal
    
    logic count;
    
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            count <= 1'b0;
            data_out <= 16'h000;
            ready_out <= 1'b0;
        end else begin
            ready_out <= 1'b0;
            if (ready) begin
                if (count) begin
                    data_out  <= data_in;
                    ready_out <= 1'b1;
                end
                count <= ~count;
            end
        end
    end

endmodule
