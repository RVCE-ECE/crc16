/*
 * CRC-16 Configurable Hardware Engine
 * TinyTapeout SKY130 - SKY 26e
 *
 * Supports:
 *   CRC-16/CCITT-FALSE
 *   CRC-16/BUYPASS
 *
 * Copyright (c) 2026
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module tt_um_tarun135678_crc16 (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,

    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,

    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);

    // Input mapping
    wire data_in;
    wire data_valid;
    wire start;
    wire poly_sel;
    wire check_mode;
    wire finish;
    wire read_next;

    assign data_in    = ui_in[0];
    assign data_valid = ui_in[1];
    assign start      = ui_in[2] & ena;
    assign poly_sel   = ui_in[3];
    assign check_mode = ui_in[4];
    assign finish     = ui_in[5] & ena;
    assign read_next  = ui_in[6] & ena;

    // Controller outputs
    wire crc_serial_out;
    wire busy;
    wire done;
    wire error;

    crc16_controller crc_controller (
        .clk             (clk),
        .rst_n           (rst_n),

        .start           (start),
        .data_in         (data_in),
        .data_valid      (data_valid & ena),
        .poly_sel        (poly_sel),
        .check_mode      (check_mode),
        .finish          (finish),
        .read_next       (read_next),

        .crc_serial_out  (crc_serial_out),
        .busy            (busy),
        .done            (done),
        .error           (error)
    );

    // Dedicated outputs
    assign uo_out = {
        4'b0000,
        error,
        done,
        busy,
        crc_serial_out
    };

    // Bidirectional pins unused
    assign uio_out = 8'b00000000;
    assign uio_oe  = 8'b00000000;

    // Unused inputs
    wire unused = &{uio_in, ui_in[7], 1'b0};

endmodule

`default_nettype wire
