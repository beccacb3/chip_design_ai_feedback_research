// Testbench for spi_master REQ_09
// Verifies producer/consumer flag toggling on word completion and read acknowledgment

`timescale 1ns / 1ps

module tb_REQ_09;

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

    // Instantiate DUT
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

    // Expected state tracking for producer/consumer flags
    logic expected_charreceived;
    logic expected_buffempty;
    // Note: DUT output is buffempty, we track expected value

    // Sampled previous values for edge detection
    logic prev_charreceived;
    logic prev_buffempty;

    // Track number of pending characters (produced but not consumed)
    int pending_chars;

    // Edge detection signals
    logic charreceived_changed;
    logic buffempty_changed;

    // Sample previous values and detect changes
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            prev_charreceived <= 1'b0;
            prev_buffempty <= 1'b1;
        end else begin
            prev_charreceived <= charreceived;
            prev_buffempty <= buffempty;
        end
    end

    assign charreceived_changed = (prev_charreceived !== charreceived);
    assign buffempty_changed = (prev_buffempty !== buffempty);

    // Task to reset DUT
    task automatic reset_dut;
        rst <= 1'b1;
        wr <= 1'b0;
        rd <= 1'b0;
        data_oe <= 1'b0;
        data_drive <= '0;
        prescaller <= 3'd0;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b0;
        res_senderr <= 1'b0;
        pending_chars = 0;
        expected_charreceived = 1'b0;
        expected_buffempty = 1'b1;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to write data to DUT
    task automatic write_data(input [WORD_LEN-1:0] value);
        // Wait until buffer is empty
        while (!buffempty) @(posedge clk);
        data_oe <= 1'b1;
        data_drive <= value;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
    endtask

    // Task to read data from DUT
    task automatic read_data(output [WORD_LEN-1:0] value);
        rd <= 1'b1;
        @(posedge clk);
        rd <= 1'b0;
        value = data;
        @(posedge clk);
    endtask

    // Task to wait for transaction completion (charreceived change)
    task automatic wait_for_completion;
        // Wait for charreceived to change value
        while (!charreceived_changed) @(posedge clk);
        // Consume the edge
        @(posedge clk);
    endtask

    // Task to wait for specific number of clock cycles
    task automatic wait_clks(input int n);
        repeat (n) @(posedge clk);
    endtask

    // Main test sequence
    initial begin
        // Local variables
        logic [WORD_LEN-1:0] read_val;
        int i, m;

        // Initialize
        clk = 1'b0;
        rst = 1'b0;
        wr = 1'b0;
        rd = 1'b0;
        data_oe = 1'b0;
        data_drive = '0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;
        pending_chars = 0;
        expected_charreceived = 1'b0;
        expected_buffempty = 1'b1;

        // Apply reset
        reset_dut();

        // ============================================
        // Test 1: Basic producer flag toggle on word completion
        // ============================================
        $display("Test 1: Producer flag toggles on word completion with no pending character");

        // Write first data byte
        write_data(8'hA5);

        // Wait for transaction to complete
        wait_for_completion();

        // After completion, charreceived should have toggled (producer flag)
        // Since no previous character was pending, toggle is expected
        if (charreceived_changed !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle on first word completion");
        end

        // Update expected state: one character pending
        pending_chars = 1;
        expected_charreceived = ~expected_charreceived;

        // Read the received data to acknowledge
        read_data(read_val);

        // After read, buffempty should toggle (consumer flag acknowledges)
        if (buffempty_changed !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] buffempty did not toggle on read acknowledgment");
        end

        // Update expected state: character consumed
        pending_chars = 0;
        expected_buffempty = ~expected_buffempty;

        $display("Test 1 PASSED");

        // ============================================
        // Test 2: Producer flag does NOT toggle if previous character is pending
        // ============================================
        $display("Test 2: Producer flag does not toggle if previous character is pending");

        // Write first data byte
        write_data(8'h5A);

        // Wait for first transaction to complete
        wait_for_completion();

        // charreceived should toggle for first completion
        if (charreceived_changed !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle for first byte in pending test");
        end
        pending_chars = 1;
        expected_charreceived = ~expected_charreceived;

        // DO NOT read the first character (leave it pending)
        // Write second data byte immediately
        write_data(8'h3C);

        // Wait for second transaction to complete
        wait_for_completion();

        // charreceived should NOT toggle again because first character is still pending
        if (charreceived_changed !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_09] charreceived toggled when previous character was still pending");
        end
        // Still only one pending from the protocol perspective (the flag already indicates pending)
        // The second character is buffered but flag doesn't toggle again

        // Now read the first character - this acknowledges it
        read_data(read_val);

        // After reading, buffempty should toggle (consumer acknowledges)
        if (buffempty_changed !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] buffempty did not toggle after reading first pending character");
        end
        expected_buffempty = ~expected_buffempty;

        // After consumer acknowledges, the second pending character should cause
        // charreceived to toggle to indicate it
        // Wait a few cycles for the flag to update
        wait_clks(5);

        if (charreceived_changed !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle after reading to reveal second pending character");
        end
        pending_chars = 1;
        expected_charreceived = ~expected_charreceived;

        // Read the second character
        read_data(read_val);

        if (buffempty_changed !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] buffempty did not toggle after reading second character");
        end
        pending_chars = 0;
        expected_buffempty = ~expected_buffempty;

        $display("Test 2 PASSED");

        // ============================================
        // Test 3: Read event acknowledges pending character by toggling consumer flag
        // ============================================
        $display("Test 3: Read event toggles consumer flag (buffempty)");

        // Write data
        write_data(8'hC3);

        // Wait for completion
        wait_for_completion();

        // charreceived should toggle
        if (charreceived_changed !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle in test 3");
        end
        pending_chars = 1;
        expected_charreceived = ~expected_charreceived;

        // buffempty should be 0 (buffer has received data)
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_09] buffempty should be 0 after character received");
        end

        // Read the data - this should toggle buffempty (consumer flag)
        read_data(read_val);

        // Check that buffempty toggled (went from 0 to 1)
        if (buffempty_changed !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] buffempty did not toggle on read acknowledgment in test 3");
        end
        pending_chars = 0;
        expected_buffempty = ~expected_buffempty;

        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] buffempty should be 1 after read");
        end

        $display("Test 3 PASSED");

        // ============================================
        // Test 4: Multiple write-read sequences
        // ============================================
        $display("Test 4: Multiple sequential write-read operations");

        for (i = 0; i < 3; i++) begin
            logic [WORD_LEN-1:0] test_data;
            test_data = 8'h10 + i;

            // Write data
            write_data(test_data);

            // Wait for completion
            wait_for_completion();

            // Verify charreceived toggled
            if (charreceived_changed !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_09] charreceived did not toggle in sequential test iteration %0d", i);
            end
            pending_chars = 1;
            expected_charreceived = ~expected_charreceived;

            // Read data
            read_data(read_val);

            // Verify buffempty toggled
            if (buffempty_changed !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_09] buffempty did not toggle in sequential test iteration %0d", i);
            end
            pending_chars = 0;
            expected_buffempty = ~expected_buffempty;
        end

        $display("Test 4 PASSED");

        // ============================================
        // Test 5: Back-to-back writes without intermediate reads
        // ============================================
        $display("Test 5: Back-to-back writes - producer flag behavior");

        // Write first byte
        write_data(8'hAA);
        wait_for_completion();

        // Verify first toggle
        if (charreceived_changed !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle for first byte in back-to-back test");
        end
        pending_chars = 1;
        expected_charreceived = ~expected_charreceived;

        // Write second byte without reading first
        write_data(8'hBB);
        wait_for_completion();

        // charreceived should NOT have toggled again (first char still pending)
        if (charreceived_changed !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_09] charreceived toggled for second byte while first was pending");
        end

        // Read first byte - should cause buffempty toggle
        read_data(read_val);

        if (buffempty_changed !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] buffempty did not toggle after reading first of two pending chars");
        end
        expected_buffempty = ~expected_buffempty;

        // After consumer acknowledges, second pending char should cause charreceived toggle
        wait_clks(5);

        if (charreceived_changed !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle after reading first of two pending chars");
        end
        pending_chars = 1;
        expected_charreceived = ~expected_charreceived;

        // Read second byte
        read_data(read_val);

        if (buffempty_changed !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] buffempty did not toggle after reading second byte");
        end
        pending_chars = 0;
        expected_buffempty = ~expected_buffempty;

        $display("Test 5 PASSED");

        // ============================================
        // Test 6: Read when no character received
        // ============================================
        $display("Test 6: Read when buffer empty");

        // Ensure buffer is empty
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] Buffer should be empty before test 6");
        end

        // Attempt read from empty buffer
        rd <= 1'b1;
        @(posedge clk);
        rd <= 1'b0;
        @(posedge clk);

        // buffempty should not toggle (already empty)
        if (buffempty_changed !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_09] buffempty toggled on read from empty buffer");
        end

        $display("Test 6 PASSED");

        // ============================================
        // Test 7: Verify flag toggling with different SPI modes
        // ============================================
        $display("Test 7: Flag toggling with different SPI modes");

        for (m = 0; m < 4; m++) begin
            mode <= m;
            @(posedge clk);

            // Write data
            write_data(8'h55 + m);

            // Wait for completion
            wait_for_completion();

            if (charreceived_changed !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_09] charreceived did not toggle in mode %0d", m);
            end
            pending_chars = 1;
            expected_charreceived = ~expected_charreceived;

            // Read data
            read_data(read_val);

            if (buffempty_changed !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_09] buffempty did not toggle in mode %0d", m);
            end
            pending_chars = 0;
            expected_buffempty = ~expected_buffempty;
        end

        $display("Test 7 PASSED");

        // ============================================
        // Test 8: Verify flag toggling with LSB first
        // ============================================
        $display("Test 8: Flag toggling with LSB first");

        lsbfirst <= 1'b1;
        @(posedge clk);

        write_data(8'h99);
        wait_for_completion();

        if (charreceived_changed !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle with LSB first");
        end
        pending_chars = 1;
        expected_charreceived = ~expected_charreceived;

        read_data(read_val);

        if (buffempty_changed !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] buffempty did not toggle with LSB first");
        end
        pending_chars = 0;
        expected_buffempty = ~expected_buffempty;

        $display("Test 8 PASSED");

        // ============================================
        // Test 9: Verify flag toggling with different prescaler
        // ============================================
        $display("Test 9: Flag toggling with different prescaler");

        lsbfirst <= 1'b0;
        prescaller <= 3'd2;
        @(posedge clk);

        write_data(8'h77);
        wait_for_completion();

        if (charreceived_changed !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle with prescaler 2");
        end
        pending_chars = 1;
        expected_charreceived = ~expected_charreceived;

        read_data(read_val);

        if (buffempty_changed !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] buffempty did not toggle with prescaler 2");
        end
        pending_chars = 0;
        expected_buffempty = ~expected_buffempty;

        $display("Test 9 PASSED");

        // ============================================
        // Test 10: Reset behavior of flags
        // ============================================
        $display("Test 10: Reset clears pending state");

        // Write data but don't read
        write_data(8'hFF);
        wait_for_completion();

        // Verify charreceived toggled
        if (charreceived_changed !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle before reset test");
        end
        pending_chars = 1;
        expected_charreceived = ~expected_charreceived;

        // Apply reset
        reset_dut();

        // After reset, buffer should be empty
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] buffempty not empty after reset");
        end

        $display("Test 10 PASSED");

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_09]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_09] Simulation timeout - tests did not complete");
    end

endmodule
