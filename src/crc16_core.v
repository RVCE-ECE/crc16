
`default_nettype none

module crc16_core (
    input  wire        clk,
    input  wire        rst_n,

    input  wire        init,
    input  wire        enable,
    input  wire        data_bit,
    input  wire        poly_sel,

    output reg  [15:0] crc_out
);

    wire feedback;
    wire [15:0] polynomial;
    wire [15:0] crc_next;

    // Polynomial selection
    assign polynomial = (poly_sel == 1'b0)
                      ? 16'h1021
                      : 16'h8005;

    // MSB-first CRC feedback
    assign feedback = crc_out[15] ^ data_bit;

    // Shift and conditionally XOR polynomial
    assign crc_next = (crc_out << 1) ^
                      (feedback ? polynomial : 16'h0000);

    // Sequential CRC register
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            crc_out <= 16'h0000;
        end
        else if (init) begin
            if (poly_sel == 1'b0)
                crc_out <= 16'hFFFF;
            else
                crc_out <= 16'h0000;
        end
        else if (enable) begin
            crc_out <= crc_next;
        end
    end

endmodule

`default_nettype wire
