
`default_nettype none

module crc16_controller (
    input  wire clk,
    input  wire rst_n,

    input  wire start,
    input  wire data_in,
    input  wire data_valid,
    input  wire poly_sel,
    input  wire check_mode,
    input  wire finish,
    input  wire read_next,

    output wire crc_serial_out,
    output wire busy,
    output reg  done,
    output reg  error
);

    // FSM states
    localparam IDLE   = 2'b00;
    localparam ACTIVE = 2'b01;
    localparam DONE   = 2'b10;

    reg [1:0] state;

    // Latched transaction configuration
    reg poly_mode;
    reg check_mode_reg;

    // CRC datapath
    wire [15:0] crc_value;

    wire core_init;
    wire core_enable;
    wire core_poly_sel;

    // Serial output register
    reg [15:0] output_shift_reg;

    // Core initialization occurs on the start clock edge.
    assign core_init = start && (state != ACTIVE);

    // Accept data only while processing.
    assign core_enable = (state == ACTIVE) && data_valid;

    // Keep polynomial selection stable throughout a transaction.
    assign core_poly_sel = (state == ACTIVE)
                         ? poly_mode
                         : poly_sel;

    // Status outputs
    assign busy = (state == ACTIVE);

    // MSB-first serial CRC output
    assign crc_serial_out = output_shift_reg[15];

    // CRC core instance
    crc16_core crc_unit (
        .clk       (clk),
        .rst_n     (rst_n),
        .init      (core_init),
        .enable    (core_enable),
        .data_bit  (data_in),
        .poly_sel  (core_poly_sel),
        .crc_out   (crc_value)
    );

    // Controller FSM
    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin
            state            <= IDLE;
            poly_mode        <= 1'b0;
            check_mode_reg   <= 1'b0;
            output_shift_reg <= 16'h0000;
            done              <= 1'b0;
            error             <= 1'b0;
        end

        else begin

            case (state)

                // --------------------------
                // IDLE STATE
                // --------------------------

                IDLE: begin

                    if (start) begin
                        poly_mode        <= poly_sel;
                        check_mode_reg   <= check_mode;
                        output_shift_reg <= 16'h0000;

                        done  <= 1'b0;
                        error <= 1'b0;

                        state <= ACTIVE;
                    end
                end

                // --------------------------
                // ACTIVE STATE
                // --------------------------

                ACTIVE: begin

                    if (finish) begin

                        done  <= 1'b1;
                        state <= DONE;

                        if (check_mode_reg) begin
                            // A valid frame must have zero remainder.
                            error <= (crc_value != 16'h0000);
                        end

                        else begin
                            // Save generated CRC for serial reading.
                            output_shift_reg <= crc_value;
                            error <= 1'b0;
                        end

                    end
                end

                // --------------------------
                // DONE STATE
                // --------------------------

                DONE: begin

                    // Shift out CRC, MSB first.
                    if (read_next && !check_mode_reg) begin
                        output_shift_reg <=
                            {output_shift_reg[14:0], 1'b0};
                    end

                    // A new transaction can begin.
                    if (start) begin

                        poly_mode        <= poly_sel;
                        check_mode_reg   <= check_mode;
                        output_shift_reg <= 16'h0000;

                        done  <= 1'b0;
                        error <= 1'b0;

                        state <= ACTIVE;

                    end
                end

                default: begin
                    state <= IDLE;
                end

            endcase
        end
    end

endmodule

`default_nettype wire
