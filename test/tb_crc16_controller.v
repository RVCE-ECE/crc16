
`timescale 1ns/1ps

module tb_crc16_controller;

    reg clk;
    reg rst_n;

    reg start;
    reg data_in;
    reg data_valid;
    reg poly_sel;
    reg check_mode;
    reg finish;
    reg read_next;

    wire crc_serial_out;
    wire busy;
    wire done;
    wire error;

    integer i;
    integer errors;

    reg [71:0] message;
    reg [15:0] received_crc;
    reg [15:0] observed_crc;

    crc16_controller dut (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),
        .data_in(data_in),
        .data_valid(data_valid),
        .poly_sel(poly_sel),
        .check_mode(check_mode),
        .finish(finish),
        .read_next(read_next),
        .crc_serial_out(crc_serial_out),
        .busy(busy),
        .done(done),
        .error(error)
    );

    // 100 MHz clock
    always #5 clk = ~clk;

    // Start a transaction
    task start_transaction;
        input mode;
        input checking;
        begin
            @(negedge clk);
            poly_sel = mode;
            check_mode = checking;
            start = 1'b1;

            @(negedge clk);
            start = 1'b0;
        end
    endtask

    // Send one serial bit
    task send_bit;
        input bit_value;
        begin
            @(negedge clk);
            data_in = bit_value;
            data_valid = 1'b1;

            @(negedge clk);
            data_valid = 1'b0;
        end
    endtask

    // Send one byte MSB first
    task send_byte;
        input [7:0] data;
        integer j;
        begin
            for (j = 7; j >= 0; j = j - 1)
                send_bit(data[j]);
        end
    endtask

    // Send complete message
    task send_message;
        begin
            for (i = 8; i >= 0; i = i - 1)
                send_byte(message[i*8 +: 8]);
        end
    endtask

    // Finish transaction
    task finish_transaction;
        begin
            @(negedge clk);
            finish = 1'b1;

            @(negedge clk);
            finish = 1'b0;

            #1;
        end
    endtask

    // Read generated CRC MSB first
    task read_crc;
        integer j;
        begin
            observed_crc = 16'h0000;

            for (j = 15; j >= 0; j = j - 1) begin
                @(negedge clk);
                read_next = 1'b1;

                observed_crc[j] = crc_serial_out;

                @(negedge clk);
                read_next = 1'b0;
            end
        end
    endtask

    initial begin

        $dumpfile("crc16_controller.vcd");
        $dumpvars(0, tb_crc16_controller);

        clk = 0;
        rst_n = 0;

        start = 0;
        data_in = 0;
        data_valid = 0;
        poly_sel = 0;
        check_mode = 0;
        finish = 0;
        read_next = 0;

        errors = 0;

        message = 72'h313233343536373839;

        repeat (3) @(negedge clk);
        rst_n = 1;

        // =================================
        // TEST 1: CCITT-FALSE GENERATION
        // =================================

        $display("\nTEST 1: CCITT-FALSE GENERATION");

        start_transaction(0, 0);
        send_message;
        finish_transaction;

        if (done && !busy)
            $display("PASS: Transaction completed");
        else begin
            $display("FAIL: Completion status");
            errors = errors + 1;
        end

        read_crc;

        $display("Generated CRC = %04h", observed_crc);

        if (observed_crc == 16'h29B1)
            $display("PASS: CCITT-FALSE generation");
        else begin
            $display("FAIL: CCITT-FALSE generation");
            errors = errors + 1;
        end

        // =================================
        // TEST 2: BUYPASS GENERATION
        // =================================

        $display("\nTEST 2: BUYPASS GENERATION");

        start_transaction(1, 0);
        send_message;
        finish_transaction;

        read_crc;

        $display("Generated CRC = %04h", observed_crc);

        if (observed_crc == 16'hFEE8)
            $display("PASS: BUYPASS generation");
        else begin
            $display("FAIL: BUYPASS generation");
            errors = errors + 1;
        end

        // =================================
        // TEST 3: CCITT-FALSE CHECKING
        // =================================

        $display("\nTEST 3: CCITT-FALSE CHECKING");

        start_transaction(0, 1);
        send_message;

        received_crc = 16'h29B1;

        for (i = 15; i >= 0; i = i - 1)
            send_bit(received_crc[i]);

        finish_transaction;

        $display("Checker error = %b", error);

        if (done && !error)
            $display("PASS: Valid CCITT-FALSE frame");
        else begin
            $display("FAIL: CCITT-FALSE frame check");
            errors = errors + 1;
        end

        // =================================
        // TEST 4: BUYPASS CHECKING
        // =================================

        $display("\nTEST 4: BUYPASS CHECKING");

        start_transaction(1, 1);
        send_message;

        received_crc = 16'hFEE8;

        for (i = 15; i >= 0; i = i - 1)
            send_bit(received_crc[i]);

        finish_transaction;

        $display("Checker error = %b", error);

        if (done && !error)
            $display("PASS: Valid BUYPASS frame");
        else begin
            $display("FAIL: BUYPASS frame check");
            errors = errors + 1;
        end

        // =================================
        // TEST 5: CORRUPTED FRAME
        // =================================

        $display("\nTEST 5: CORRUPTED FRAME");

        start_transaction(0, 1);
        send_message;

        // Flip one CRC bit deliberately
        received_crc = 16'h29B0;

        for (i = 15; i >= 0; i = i - 1)
            send_bit(received_crc[i]);

        finish_transaction;

        $display("Checker error = %b", error);

        if (done && error)
            $display("PASS: Corrupted frame detected");
        else begin
            $display("FAIL: Corrupted frame not detected");
            errors = errors + 1;
        end

        // =================================
        // FINAL RESULT
        // =================================

        if (errors == 0)
            $display("\nALL CONTROLLER TESTS PASSED");
        else
            $display("\nCONTROLLER TESTS FAILED: %0d", errors);

        #30;
        $finish;

    end

endmodule
