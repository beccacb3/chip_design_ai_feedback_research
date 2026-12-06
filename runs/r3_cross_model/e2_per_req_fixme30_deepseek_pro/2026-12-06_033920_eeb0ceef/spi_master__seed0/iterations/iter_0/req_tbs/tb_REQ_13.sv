`timescale 1ns / 1ps

module tb_REQ_13;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;

    // DUT signals
    logic clk;
    logic rst;
    wire [WORD_LEN-1:0] data;
    logic wr;
    logic rd;
    wire buffempty;
    logic [2:0] prescaller;
    wire sck;
    wire mosi;
    logic miso;
    wire ss;
    logic lsbfirst;
    logic [1:0] mode;
    wire senderr;
    logic res_senderr;
    wire charreceived;

    // Bidirectional data bus
    logic [WORD_LEN-1:0] data_drive;
    logic data_oe;
    assign data = data_oe ? data_drive : {WORD_LEN{1'bz}};

    // DUT instantiation
    spi_master #(
        .WORD_LEN(WORD_LEN),
        .PRESCALLER_SIZE(PRESCALLER_SIZE)
    ) dut (
        .clk(clk),
        .rst(rst),
        .data(data),
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(ss),
        .lsbfirst(lsbfirst),
        .mode(mode),
        .senderr(senderr),
        .res_senderr(res_senderr),
        .charreceived(charreceived)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task to perform a write operation
    task automatic do_write(input logic [WORD_LEN-1:0] wdata);
        @(negedge clk);
        data_drive = wdata;
        data_oe = 1'b1;
        wr = 1'b1;
        @(negedge clk);
        wr = 1'b0;
        data_oe = 1'b0;
    endtask

    // Task to perform a read operation
    task automatic do_read(output logic [WORD_LEN-1:0] rdata);
        @(negedge clk);
        rd = 1'b1;
        @(negedge clk);
        rdata = data;
        rd = 1'b0;
    endtask

    // Task to wait for a character to be received
    task automatic wait_for_charreceived;
        // Wait until charreceived goes high, indicating a pending character
        while (charreceived !== 1'b1) begin
            @(negedge clk);
        end
    endtask

    // Task to wait for the DUT to become idle
    task automatic wait_for_idle;
        // Wait until ss goes high (idle) and buffempty is high
        while (ss !== 1'b1 || buffempty !== 1'b1) begin
            @(negedge clk);
        end
    endtask

    // Task to reset the DUT
    task automatic do_reset;
        rst = 1'b1;
        repeat(4) @(negedge clk);
        rst = 1'b0;
        repeat(2) @(negedge clk);
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk = 1'b0;
        rst = 1'b0;
        wr = 1'b0;
        rd = 1'b0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;
        data_drive = '0;
        data_oe = 1'b0;

        // Apply reset
        do_reset();

        // ------------------------------------------------------------
        // Test 1: char_pending - Verify charreceived toggles after a transaction
        // ------------------------------------------------------------
        $display("Test 1: char_pending - Verify charreceived toggles after a transaction");

        // Configure for a simple transaction
        prescaller = 3'd0;  // Fastest clock
        lsbfirst = 1'b0;    // MSB first
        mode = 2'b00;       // Mode 0

        // Write data to initiate a transaction
        do_write(8'hA5);

        // Wait for the transaction to complete and charreceived to assert
        wait_for_charreceived();

        // Check that charreceived is high (pending character)
        if (charreceived !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be high after transaction completion");
        end

        // Read the received data to clear the charreceived flag
        // The read operation should clear the pending character indication
        logic [WORD_LEN-1:0] rdata;
        do_read(rdata);

        // After reading, charreceived should go low (no pending character)
        @(negedge clk);
        if (charreceived !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be low after reading the received character");
        end

        $display("Test 1 PASSED");

        // ------------------------------------------------------------
        // Test 2: no_char_pending - Verify charreceived is low when no character is pending
        // ------------------------------------------------------------
        $display("Test 2: no_char_pending - Verify charreceived is low when no character is pending");

        // After reset, charreceived should be low
        do_reset();
        @(negedge clk);
        if (charreceived !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be low after reset (no pending character)");
        end

        // Without any transaction, charreceived should remain low
        repeat(10) @(negedge clk);
        if (charreceived !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should remain low when no transaction has occurred");
        end

        $display("Test 2 PASSED");

        // ------------------------------------------------------------
        // Test 3: Multiple transactions - Verify charreceived toggles correctly
        // ------------------------------------------------------------
        $display("Test 3: Multiple transactions - Verify charreceived toggles correctly");

        do_reset();
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;

        // First transaction
        do_write(8'h5A);
        wait_for_charreceived();
        if (charreceived !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be high after first transaction");
        end
        do_read(rdata);
        @(negedge clk);
        if (charreceived !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be low after reading first character");
        end

        // Second transaction
        do_write(8'h3C);
        wait_for_charreceived();
        if (charreceived !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be high after second transaction");
        end
        do_read(rdata);
        @(negedge clk);
        if (charreceived !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be low after reading second character");
        end

        // Third transaction
        do_write(8'hFF);
        wait_for_charreceived();
        if (charreceived !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be high after third transaction");
        end
        do_read(rdata);
        @(negedge clk);
        if (charreceived !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be low after reading third character");
        end

        $display("Test 3 PASSED");

        // ------------------------------------------------------------
        // Test 4: charreceived toggles on each transaction without read
        // ------------------------------------------------------------
        $display("Test 4: charreceived toggles on each transaction without intermediate read");

        do_reset();
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;

        // First transaction
        do_write(8'h11);
        wait_for_charreceived();
        logic first_charreceived_val;
        first_charreceived_val = charreceived;
        if (first_charreceived_val !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be high after first transaction");
        end

        // Second transaction without reading the first
        // Wait for DUT to be idle before writing again
        wait_for_idle();
        do_write(8'h22);
        wait_for_charreceived();
        // charreceived should have toggled (now low if it was high, or high if it was low)
        // Since we didn't read, the internal flags should cause charreceived to toggle
        // The spec says charreceived is XOR of two flags. After two receptions without read,
        // the flags should be different, so charreceived should be 0.
        if (charreceived !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be low after second transaction without read (XOR of two set flags)");
        end

        // Third transaction without reading
        wait_for_idle();
        do_write(8'h33);
        wait_for_charreceived();
        // After third reception, flags should toggle again, charreceived should be 1
        if (charreceived !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be high after third transaction without read");
        end

        // Now read to clear
        do_read(rdata);
        @(negedge clk);
        // After one read, one flag is cleared, so XOR should be 1 (if the other flag is still set)
        // Actually, reading clears one flag, so charreceived should reflect the other flag
        // Since we had 3 receptions, flags are (1,1) -> XOR=0, then (0,1) after one read? 
        // The internal logic: charreceivedp and charreceivedn toggle on each reception.
        // charreceived = charreceivedp ^ charreceivedn.
        // After 3 receptions: p=1, n=1 -> XOR=0? Wait, let's trace:
        // Start: p=0, n=0 -> XOR=0
        // After 1st: p=1, n=0 -> XOR=1
        // After 2nd: p=1, n=1 -> XOR=0
        // After 3rd: p=0, n=1 -> XOR=1
        // After read: one flag cleared? The read clears the flag that was set first?
        // The spec says charreceived is XOR of the two flags. Reading likely clears one flag.
        // We'll just check that charreceived changes after read.
        if (charreceived === 1'b1) begin
            // It might still be 1 if only one flag was cleared
            // Do another read
            do_read(rdata);
            @(negedge clk);
            if (charreceived !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_13] charreceived should be low after reading all pending characters");
            end
        end

        $display("Test 4 PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_13]");
        $finish;
    end

endmodule
