
`timescale 1ns/1ps

module tb_crc16_core;

    reg clk;
    reg rst_n;
    reg init;
    reg enable;
    reg data_bit;
    reg poly_sel;

    wire [15:0] crc_out;

    integer i;
    integer errors;

    reg [71:0] message;

    crc16_core dut (
        .clk(clk),
        .rst_n(rst_n),
        .init(init),
        .enable(enable),
        .data_bit(data_bit),
        .poly_sel(poly_sel),
        .crc_out(crc_out)
    );

    // 100 MHz clock
    always #5 clk = ~clk;

    // Send one byte, MSB first
    task send_byte;
        input [7:0] data;
        integer j;
        begin
            for (j = 7; j >= 0; j = j - 1) begin
                @(negedge clk);
                data_bit = data[j];
                enable = 1'b1;

                @(posedge clk);
                #1;
            end

            @(negedge clk);
            enable = 1'b0;
        end
    endtask

    // Initialize CRC
    task initialize_crc;
        input mode;
        begin
            @(negedge clk);
            enable = 0;
            poly_sel = mode;
            init = 1;

            @(negedge clk);
            init = 0;
        end
    endtask

    initial begin
        $dumpfile("crc16_core.vcd");
        $dumpvars(0, tb_crc16_core);

        clk = 0;
        rst_n = 0;
        init = 0;
        enable = 0;
        data_bit = 0;
        poly_sel = 0;
        errors = 0;

        // ASCII "123456789"
        message = 72'h313233343536373839;

        // Release reset
        repeat (3) @(negedge clk);
        rst_n = 1;

        // --------------------------------
        // Test 1: CRC-16/CCITT-FALSE
        // --------------------------------

        initialize_crc(1'b0);

        for (i = 8; i >= 0; i = i - 1)
            send_byte(message[i*8 +: 8]);

        $display("CCITT-FALSE CRC = %04h", crc_out);

        if (crc_out !== 16'h29B1) begin
            $display("FAIL: Expected 29B1");
            errors = errors + 1;
        end
        else begin
            $display("PASS: CCITT-FALSE");
        end

        // --------------------------------
        // Test 2: CRC-16/BUYPASS
        // --------------------------------

        initialize_crc(1'b1);

        for (i = 8; i >= 0; i = i - 1)
            send_byte(message[i*8 +: 8]);

        $display("BUYPASS CRC = %04h", crc_out);

        if (crc_out !== 16'hFEE8) begin
            $display("FAIL: Expected FEE8");
            errors = errors + 1;
        end
        else begin
            $display("PASS: BUYPASS");
        end

        // --------------------------------
        // Final result
        // --------------------------------

        if (errors == 0)
            $display("ALL CRC TESTS PASSED");
        else
            $display("CRC TESTS FAILED: %0d", errors);

        #20;
        $finish;
    end

endmodule
