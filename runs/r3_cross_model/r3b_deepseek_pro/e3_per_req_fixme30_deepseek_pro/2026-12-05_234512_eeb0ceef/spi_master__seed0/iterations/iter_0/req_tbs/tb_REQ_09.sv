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

    // Track charreceived toggles
    logic prev_charreceived;
    logic charreceived_toggled;
    logic charreceived_prev_val;

    // Track buffempty toggles
    logic prev_buffempty;
    logic buffempty_toggled;
    logic buffempty_prev_val;

    // Edge detection
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            prev_charreceived <= 1'b0;
            charreceived_toggled <= 1'b0;
            charreceived_prev_val <= 1'b0;
            prev_buffempty <= 1'b1;
            buffempty_toggled <= 1'b0;
            buffempty_prev_val <= 1'b1;
        end else begin
            prev_charreceived <= charreceived;
            prev_buffempty <= buffempty;
            charreceived_prev_val <= charreceived;
            buffempty_prev_val <= buffempty;
            if (prev_charreceived != charreceived)
                charreceived_toggled <= 1'b1;
            if (prev_buffempty != buffempty)
                buffempty_toggled <= 1'b1;
        end
    end

    // Task to reset DUT
    task automatic reset_dut();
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
        charreceived_toggled <= 1'b0;
        buffempty_toggled <= 1'b0;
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

    // Task to wait for transaction completion
    task automatic wait_for_completion();
        // Wait for charreceived to toggle
        charreceived_toggled <= 1'b0;
        while (!charreceived_toggled) @(posedge clk);
        charreceived_toggled <= 1'b0;
    endtask

    // Task to wait for specific number of clock cycles
    task automatic wait_clks(input int n);
        repeat (n) @(posedge clk);
    endtask

    // Main test sequence
    initial begin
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

        // Check that charreceived toggled (producer flag)
        if (charreceived_toggled !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle on first word completion");
        end

        // Read the received data to acknowledge
        automatic logic [WORD_LEN-1:0] read_val;
        read_data(read_val);

        $display("Test 1 PASSED");

        // ============================================
        // Test 2: Producer flag does NOT toggle if previous character is pending
        // ============================================
        $display("Test 2: Producer flag does not toggle if previous character is pending");

        // Write first data byte
        write_data(8'h5A);

        // Wait for first transaction to complete
        wait_for_completion();

        // DO NOT read the first character (leave it pending)
        // Write second data byte immediately
        write_data(8'h3C);

        // Wait for second transaction to complete
        wait_for_completion();

        // charreceived should have toggled for first completion
        // but should NOT toggle again for second completion because first is still pending
        // The flag toggles only if no previous character is pending
        // After first completion, charreceived toggled. After second, it should not toggle again
        // because the first character was never read.

        // We need to check that charreceived did not toggle a second time
        // Since we cleared charreceived_toggled after first wait, it should still be 0
        if (charreceived_toggled !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_09] charreceived toggled when previous character was still pending");
        end

        // Now read the first character
        read_data(read_val);

        // After reading, the pending character is acknowledged
        // The second character should now be indicated by another toggle
        // Wait for the toggle
        charreceived_toggled <= 1'b0;
        // The second character was already received, so charreceived should already reflect it
        // Actually, after reading the first, the flag should toggle to indicate the second pending char
        // Check if charreceived toggles after the read
        wait_clks(5);
        if (charreceived_toggled !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle after reading pending character to reveal next pending");
        end

        // Read the second character
        read_data(read_val);

        $display("Test 2 PASSED");

        // ============================================
        // Test 3: Read event acknowledges pending character by toggling consumer flag
        // ============================================
        $display("Test 3: Read event toggles consumer flag (buffempty)");

        // Write data
        write_data(8'hC3);

        // Wait for completion
        wait_for_completion();

        // buffempty should be 0 (buffer has received data)
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_09] buffempty should be 0 after character received");
        end

        // Read the data - this should toggle buffempty (consumer flag)
        buffempty_toggled <= 1'b0;
        read_data(read_val);

        // Check that buffempty toggled (went from 0 to 1)
        if (buffempty_toggled !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] buffempty did not toggle on read acknowledgment");
        end

        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] buffempty should be 1 after read");
        end

        $display("Test 3 PASSED");

        // ============================================
        // Test 4: Multiple write-read sequences
        // ============================================
        $display("Test 4: Multiple sequential write-read operations");

        for (int i = 0; i < 3; i++) begin
            automatic logic [WORD_LEN-1:0] test_data = 8'h10 + i;

            // Write data
            write_data(test_data);

            // Wait for completion
            wait_for_completion();

            // Verify charreceived toggled
            if (charreceived_toggled !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_09] charreceived did not toggle in sequential test iteration %0d", i);
            end

            // Read data
            read_data(read_val);

            // Verify buffempty toggled
            if (buffempty_toggled !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_09] buffempty did not toggle in sequential test iteration %0d", i);
            end

            buffempty_toggled <= 1'b0;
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
        if (charreceived_toggled !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle for first byte in back-to-back test");
        end

        // Write second byte without reading first
        write_data(8'hBB);
        wait_for_completion();

        // charreceived should NOT have toggled again (first char still pending)
        if (charreceived_toggled !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_09] charreceived toggled for second byte while first was pending");
        end

        // Read first byte - should cause toggle to indicate second byte
        charreceived_toggled <= 1'b0;
        read_data(read_val);

        wait_clks(5);
        if (charreceived_toggled !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle after reading first of two pending chars");
        end

        // Read second byte
        read_data(read_val);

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
        buffempty_toggled <= 1'b0;
        rd <= 1'b1;
        @(posedge clk);
        rd <= 1'b0;
        @(posedge clk);

        // buffempty should not toggle (already empty)
        if (buffempty_toggled !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_09] buffempty toggled on read from empty buffer");
        end

        $display("Test 6 PASSED");

        // ============================================
        // Test 7: Verify flag toggling with different SPI modes
        // ============================================
        $display("Test 7: Flag toggling with different SPI modes");

        for (int m = 0; m < 4; m++) begin
            mode <= m;
            @(posedge clk);

            // Write data
            write_data(8'h55 + m);

            // Wait for completion
            wait_for_completion();

            if (charreceived_toggled !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_09] charreceived did not toggle in mode %0d", m);
            end

            // Read data
            read_data(read_val);

            if (buffempty_toggled !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_09] buffempty did not toggle in mode %0d", m);
            end

            buffempty_toggled <= 1'b0;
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

        if (charreceived_toggled !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle with LSB first");
        end

        read_data(read_val);

        if (buffempty_toggled !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] buffempty did not toggle with LSB first");
        end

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

        if (charreceived_toggled !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle with prescaler 2");
        end

        read_data(read_val);

        if (buffempty_toggled !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] buffempty did not toggle with prescaler 2");
        end

        $display("Test 9 PASSED");

        // ============================================
        // Test 10: Reset behavior of flags
        // ============================================
        $display("Test 10: Reset clears pending state");

        // Write data but don't read
        write_data(8'hFF);
        wait_for_completion();

        // Verify charreceived toggled
        if (charreceived_toggled !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_09] charreceived did not toggle before reset test");
        end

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
