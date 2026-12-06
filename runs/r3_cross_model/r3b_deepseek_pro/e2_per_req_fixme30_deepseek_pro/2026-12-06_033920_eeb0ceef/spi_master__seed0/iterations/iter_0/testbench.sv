`timescale 1ns/1ps

// ===== Requirement Group: REQ_01 =====
module tb_REQ_01;
    reg __req_done = 1'b0;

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

    // Bidirectional data bus control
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

    // Task to apply reset
    task automatic apply_reset();
        rst = 1'b1;
        repeat(4) @(posedge clk);
        rst = 1'b0;
        @(posedge clk);
    endtask

    // Task to check reset values
    task automatic check_reset_values();
        // Check buffempty is asserted (buffer empty)
        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] After reset, buffempty expected 1, got %b", buffempty); end
        end

        // Check ss is deasserted (high)
        if (ss !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] After reset, ss expected 1, got %b", ss); end
        end

        // Check senderr is deasserted
        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] After reset, senderr expected 0, got %b", senderr); end
        end

        // Check charreceived is deasserted
        if (charreceived !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] After reset, charreceived expected 0, got %b", charreceived); end
        end

        // Check sck is idle (depends on mode, default mode=0 => sck low)
        if (sck !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] After reset with mode=0, sck expected 0, got %b", sck); end
        end

        // Check mosi is high (idle state with ss deasserted)
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] After reset, mosi expected 1, got %b", mosi); end
        end
    endtask

    // Task to initialize inputs to known values
    task automatic init_inputs();
        wr = 1'b0;
        rd = 1'b0;
        prescaller = 3'b000;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;
        data_oe = 1'b0;
        data_drive = '0;
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        init_inputs();

        // ============================================
        // Scenario 1: reset_active
        // Verify that during active reset, outputs are in reset state
        // ============================================
        $display("Starting reset_active scenario");

        // Apply reset
        rst = 1'b1;
        repeat(2) @(posedge clk);

        // Check values during active reset
        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] During reset, buffempty expected 1, got %b", buffempty); end
        end
        if (ss !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] During reset, ss expected 1, got %b", ss); end
        end
        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] During reset, senderr expected 0, got %b", senderr); end
        end
        if (charreceived !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] During reset, charreceived expected 0, got %b", charreceived); end
        end
        if (sck !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] During reset, sck expected 0, got %b", sck); end
        end
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] During reset, mosi expected 1, got %b", mosi); end
        end

        // Release reset
        rst = 1'b0;
        @(posedge clk);

        // ============================================
        // Scenario 2: reset_released
        // Verify that after reset release, all internal state is properly initialized
        // ============================================
        $display("Starting reset_released scenario");

        // Check values immediately after reset release
        check_reset_values();

        // Verify that buffer is empty and we can write to it
        // (indirectly confirms internal buffer flags are reset)
        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] After reset release, buffer should be empty"); end
        end

        // Attempt a write to confirm buffer accepts data
        data_oe = 1'b1;
        data_drive = 8'hA5;
        wr = 1'b1;
        @(posedge clk);
        wr = 1'b0;
        data_oe = 1'b0;
        @(posedge clk);

        // After write, buffer should not be empty
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] After write, buffempty expected 0, got %b", buffempty); end
        end

        // Verify no error on valid write
        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] After valid write, senderr expected 0, got %b", senderr); end
        end

        // Wait for transaction to complete (or at least start)
        // The DUT should transition to busy state and begin SPI transaction
        repeat(20) @(posedge clk);

        // After some time, check that ss went low (transaction started)
        // Note: We don't check exact timing, just that the state machine is working
        // This confirms internal state was properly initialized

        // Apply reset again to verify clean re-initialization
        apply_reset();

        // Check values after second reset
        check_reset_values();

        // Verify buffer is empty after reset
        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] After second reset, buffempty expected 1, got %b", buffempty); end
        end

        // Verify no pending errors
        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] After second reset, senderr expected 0, got %b", senderr); end
        end

        // Verify charreceived is cleared
        if (charreceived !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] After second reset, charreceived expected 0, got %b", charreceived); end
        end

        // Test with different mode settings to ensure reset properly initializes mode-dependent signals
        // Set mode=3 (CPOL=1, CPHA=1) before reset
        mode = 2'b11;
        @(posedge clk);
        apply_reset();

        // After reset with mode=3, sck should be high (CPOL=1)
        if (sck !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] After reset with mode=3, sck expected 1 (CPOL=1), got %b", sck); end
        end

        // ss should still be high
        if (ss !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] After reset with mode=3, ss expected 1, got %b", ss); end
        end

        // mosi should be high
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] After reset with mode=3, mosi expected 1, got %b", mosi); end
        end

        // All checks passed
        $display("PASS: [REQ_01]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_03 =====
module tb_REQ_03;
    reg __req_done = 1'b0;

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

    // Task to apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        wr <= 1'b0;
        rd <= 1'b0;
        res_senderr <= 1'b0;
        data_oe <= 1'b0;
        data_drive <= '0;
        prescaller <= 3'd0;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b0;
        @(posedge clk);
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to write data to DUT
    task automatic write_data(input logic [WORD_LEN-1:0] value);
        data_oe <= 1'b1;
        data_drive <= value;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
    endtask

    // Task to wait for transmission completion
    task automatic wait_for_idle();
        // Wait until ss goes high and state returns to idle
        // We monitor ss to detect end of transaction
        while (ss !== 1'b1) begin
            @(posedge clk);
        end
        // Extra cycle for state to settle
        @(posedge clk);
    endtask

    // Task to clear senderr via res_senderr
    task automatic clear_senderr();
        res_senderr <= 1'b1;
        @(posedge clk);
        res_senderr <= 1'b0;
        @(posedge clk);
    endtask

    // Task to check senderr value
    task automatic check_senderr(input logic expected, input string msg);
        if (senderr !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] %s: senderr=%b, expected=%b", msg, senderr, expected); end
        end
    endtask

    // Task to check buffempty value
    task automatic check_buffempty(input logic expected, input string msg);
        if (buffempty !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] %s: buffempty=%b, expected=%b", msg, buffempty, expected); end
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        rst = 1'b1;
        wr = 1'b0;
        rd = 1'b0;
        res_senderr = 1'b0;
        data_oe = 1'b0;
        data_drive = '0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;

        // Apply reset
        apply_reset();

        // ============================================
        // Test 1: Reset clears senderr
        // ============================================
        $display("Test 1: Reset clears senderr");

        // Verify senderr is 0 after reset
        check_senderr(1'b0, "senderr should be 0 after reset");

        // Write first data (buffer empty, should succeed)
        write_data(8'hA5);
        check_buffempty(1'b0, "buffempty should be 0 after first write");
        check_senderr(1'b0, "senderr should be 0 after successful write");

        // Attempt second write while buffer is full (should trigger senderr)
        write_data(8'h5A);
        check_senderr(1'b1, "senderr should be 1 after write to full buffer");

        // Apply reset and verify senderr clears
        apply_reset();
        check_senderr(1'b0, "senderr should be 0 after reset");

        // ============================================
        // Test 2: res_senderr clears senderr
        // ============================================
        $display("Test 2: res_senderr clears senderr");

        // Write first data
        write_data(8'h3C);
        check_buffempty(1'b0, "buffempty should be 0 after first write");
        check_senderr(1'b0, "senderr should be 0 after successful write");

        // Attempt second write while buffer is full
        write_data(8'hC3);
        check_senderr(1'b1, "senderr should be 1 after write to full buffer");

        // Clear senderr using res_senderr
        clear_senderr();
        check_senderr(1'b0, "senderr should be 0 after res_senderr pulse");

        // ============================================
        // Test 3: Write when full (senderr assertion)
        // ============================================
        $display("Test 3: Write when full asserts senderr");

        // Apply reset to start clean
        apply_reset();
        check_senderr(1'b0, "senderr should be 0 after reset");
        check_buffempty(1'b1, "buffempty should be 1 after reset");

        // Write first data
        write_data(8'hAA);
        check_buffempty(1'b0, "buffempty should be 0 after first write");
        check_senderr(1'b0, "senderr should be 0 after first write");

        // Attempt second write while buffer is full
        write_data(8'hBB);
        check_senderr(1'b1, "senderr should be 1 after write to full buffer");

        // Verify senderr stays asserted even after multiple cycles
        @(posedge clk);
        @(posedge clk);
        check_senderr(1'b1, "senderr should remain 1 while buffer is full");

        // Wait for transmission to complete
        wait_for_idle();

        // After transmission, buffer should be empty again
        check_buffempty(1'b1, "buffempty should be 1 after transmission completes");

        // senderr should still be asserted (it's sticky until cleared)
        check_senderr(1'b1, "senderr should remain 1 after transmission (sticky)");

        // Clear senderr with res_senderr
        clear_senderr();
        check_senderr(1'b0, "senderr should be 0 after res_senderr pulse");

        // ============================================
        // Test 4: Multiple write-when-full scenarios
        // ============================================
        $display("Test 4: Multiple write-when-full scenarios");

        apply_reset();

        // Fill buffer
        write_data(8'h11);
        check_buffempty(1'b0, "buffempty should be 0 after write");
        check_senderr(1'b0, "senderr should be 0");

        // Write when full - first error
        write_data(8'h22);
        check_senderr(1'b1, "senderr should be 1 after first write-when-full");

        // Clear error
        clear_senderr();
        check_senderr(1'b0, "senderr should be 0 after clear");

        // Write when full again (buffer still full)
        write_data(8'h33);
        check_senderr(1'b1, "senderr should be 1 after second write-when-full");

        // Clear error again
        clear_senderr();
        check_senderr(1'b0, "senderr should be 0 after second clear");

        // Wait for transmission to complete
        wait_for_idle();

        // Now buffer is empty, write should succeed without error
        write_data(8'h44);
        check_buffempty(1'b0, "buffempty should be 0 after new write");
        check_senderr(1'b0, "senderr should be 0 after write to empty buffer");

        // ============================================
        // Test 5: Reset clears senderr while transmission in progress
        // ============================================
        $display("Test 5: Reset clears senderr during transmission");

        apply_reset();

        // Fill buffer
        write_data(8'h55);
        check_senderr(1'b0, "senderr should be 0 after write");

        // Write when full to set senderr
        write_data(8'h66);
        check_senderr(1'b1, "senderr should be 1 after write-when-full");

        // Apply reset during transmission
        apply_reset();
        check_senderr(1'b0, "senderr should be 0 after reset during transmission");
        check_buffempty(1'b1, "buffempty should be 1 after reset");

        // ============================================
        // Test 6: res_senderr only clears senderr, not buffempty
        // ============================================
        $display("Test 6: res_senderr only clears senderr");

        apply_reset();

        // Fill buffer
        write_data(8'h77);
        check_buffempty(1'b0, "buffempty should be 0 after write");

        // Write when full
        write_data(8'h88);
        check_senderr(1'b1, "senderr should be 1");

        // Clear senderr
        clear_senderr();
        check_senderr(1'b0, "senderr should be 0 after clear");

        // Buffer should still be full (transmission not complete)
        check_buffempty(1'b0, "buffempty should still be 0 after senderr clear");

        // Wait for transmission to complete
        wait_for_idle();
        check_buffempty(1'b1, "buffempty should be 1 after transmission");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_03]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_04 =====
module tb_REQ_04;
    reg __req_done = 1'b0;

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

    // Clock generation: 100MHz (10ns period)
    always #5 clk = ~clk;

    // Expected prescaler mapping: prescaller value -> terminal count
    // 0 -> 1, 1 -> 3, 2 -> 7, 3 -> 15, 4 -> 31, 5 -> 63, 6 -> 127, 7 -> 255
    function automatic integer get_terminal_count(input [2:0] p);
        case (p)
            3'd0: get_terminal_count = 1;
            3'd1: get_terminal_count = 3;
            3'd2: get_terminal_count = 7;
            3'd3: get_terminal_count = 15;
            3'd4: get_terminal_count = 31;
            3'd5: get_terminal_count = 63;
            3'd6: get_terminal_count = 127;
            3'd7: get_terminal_count = 255;
            default: get_terminal_count = 1;
        endcase
    endfunction

    // Task to reset the DUT
    task automatic reset_dut();
        rst <= 1'b1;
        wr <= 1'b0;
        rd <= 1'b0;
        data_drive <= 8'h00;
        data_oe <= 1'b0;
        prescaller <= 3'd0;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b1;
        res_senderr <= 1'b0;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to write a byte to the DUT
    task automatic write_byte(input [WORD_LEN-1:0] byte_in);
        // Wait until buffer is empty
        while (buffempty !== 1'b1) begin
            @(posedge clk);
        end
        // Drive data and assert wr
        data_drive <= byte_in;
        data_oe <= 1'b1;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
    endtask

    // Task to wait for a character to be received
    task automatic wait_charreceived();
        while (charreceived !== 1'b1) begin
            @(posedge clk);
        end
        // Clear charreceived by reading
        rd <= 1'b1;
        @(posedge clk);
        rd <= 1'b0;
        @(posedge clk);
    endtask

    // Task to measure SCK period in terms of clk cycles
    // Returns the number of clk cycles for one full SCK period (both high and low)
    task automatic measure_sck_period(output integer period);
        integer high_start, low_start, high_time, low_time;
        // Wait for SCK to go high
        while (sck !== 1'b1) begin
            @(posedge clk);
        end
        high_start = $time;
        // Wait for SCK to go low
        while (sck !== 1'b0) begin
            @(posedge clk);
        end
        low_start = $time;
        // Wait for SCK to go high again
        while (sck !== 1'b1) begin
            @(posedge clk);
        end
        high_time = low_start - high_start;
        low_time = $time - low_start;
        period = high_time + low_time;
    endtask

    // Test a specific prescaler value
    task automatic test_prescaler(input [2:0] pval);
        integer expected_terminal;
        integer measured_period;
        integer expected_period;
        integer tolerance;
        logic [WORD_LEN-1:0] tx_data;

        expected_terminal = get_terminal_count(pval);
        // Expected SCK period in clk cycles:
        // The prescaler counter counts from 0 to terminal_count, then toggles SCK.
        // One full SCK period = 2 * (terminal_count + 1) clk cycles
        expected_period = 2 * (expected_terminal + 1);
        tolerance = 2; // Allow small timing variation

        $display("Testing prescaler = %0d (expected terminal count = %0d, expected SCK period = %0d clk cycles)",
                 pval, expected_terminal, expected_period);

        // Reset and configure
        reset_dut();
        prescaller <= pval;
        lsbfirst <= 1'b0; // MSB first
        mode <= 2'b00;    // Mode 0
        miso <= 1'b1;     // Keep MISO high
        @(posedge clk);

        // Write a byte to start transmission
        tx_data = 8'hA5;
        write_byte(tx_data);

        // Wait for transmission to start (ss goes low)
        while (ss !== 1'b0) begin
            @(posedge clk);
        end

        // Measure SCK period
        measure_sck_period(measured_period);

        // Check if measured period matches expected
        if (measured_period < expected_period - tolerance || measured_period > expected_period + tolerance) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_04] Prescaler %0d: Expected SCK period ~%0d clk cycles, measured %0d clk cycles",
                   pval, expected_period, measured_period); end
        end else begin
            $display("PASS: Prescaler %0d: SCK period = %0d clk cycles (expected ~%0d)",
                     pval, measured_period, expected_period);
        end

        // Wait for transaction to complete
        wait_charreceived();
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        rst = 1'b1;
        wr = 1'b0;
        rd = 1'b0;
        data_drive = 8'h00;
        data_oe = 1'b0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b1;
        res_senderr = 1'b0;

        // Release reset
        @(posedge clk);
        rst = 1'b0;
        @(posedge clk);

        $display("==============================================");
        $display("Starting REQ_04: Prescaler Demultiplexer Tests");
        $display("==============================================");

        // Test all prescaler values 0 through 7
        for (int p = 0; p < 8; p++) begin
            test_prescaler(p[2:0]);
        end

        $display("==============================================");
        $display("PASS: [REQ_04]");
        $display("==============================================");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_04] Simulation timeout - test did not complete"); end
    end

endmodule

// ===== Requirement Group: REQ_07 =====
module tb_REQ_07;
    reg __req_done = 1'b0;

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
    logic [WORD_LEN-1:0] data_drv;
    logic data_oe;
    assign data = data_oe ? data_drv : {WORD_LEN{1'bz}};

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
    localparam CLK_PERIOD = 10;
    initial clk = 0;
    always #(CLK_PERIOD/2) clk = ~clk;

    // SPI mode parameters
    localparam MODE_0 = 2'b00; // CPOL=0, CPHA=0
    localparam MODE_1 = 2'b01; // CPOL=0, CPHA=1
    localparam MODE_2 = 2'b10; // CPOL=1, CPHA=0
    localparam MODE_3 = 2'b11; // CPOL=1, CPHA=1

    // Helper: wait for N clock cycles
    task automatic wait_clks(int n);
        repeat (n) @(posedge clk);
    endtask

    // Helper: reset DUT
    task automatic do_reset();
        rst <= 1;
        wr <= 0;
        rd <= 0;
        data_drv <= 0;
        data_oe <= 0;
        prescaller <= 3'd0;
        lsbfirst <= 0;
        mode <= MODE_0;
        miso <= 0;
        res_senderr <= 0;
        wait_clks(5);
        rst <= 0;
        wait_clks(2);
    endtask

    // Helper: write data to DUT buffer
    task automatic write_data(logic [WORD_LEN-1:0] val);
        // Wait until buffer is empty
        while (buffempty !== 1'b1) @(posedge clk);
        data_drv <= val;
        data_oe <= 1;
        wr <= 1;
        @(posedge clk);
        wr <= 0;
        data_oe <= 0;
        @(posedge clk);
    endtask

    // Helper: read data from DUT buffer
    task automatic read_data(output logic [WORD_LEN-1:0] val);
        rd <= 1;
        @(posedge clk);
        val = data;
        rd <= 0;
        @(posedge clk);
    endtask

    // Helper: wait for charreceived to toggle
    task automatic wait_charreceived();
        logic prev;
        prev = charreceived;
        // Wait for charreceived to change
        while (charreceived === prev) @(posedge clk);
    endtask

    // Helper: get SPI clock edge based on mode
    // Returns posedge or negedge event for sampling/shifting
    function automatic int get_shift_edge(logic [1:0] spi_mode);
        case (spi_mode)
            MODE_0: return 1; // posedge sck (CPHA=0, CPOL=0: shift on posedge)
            MODE_1: return 0; // negedge sck (CPHA=1, CPOL=0: shift on negedge)
            MODE_2: return 0; // negedge sck (CPHA=0, CPOL=1: shift on negedge)
            MODE_3: return 1; // posedge sck (CPHA=1, CPOL=1: shift on posedge)
            default: return 1;
        endcase
    endfunction

    // Helper: get capture edge (opposite of shift edge)
    function automatic int get_capture_edge(logic [1:0] spi_mode);
        return !get_shift_edge(spi_mode);
    endfunction

    // Helper: get idle sck level
    function automatic logic get_idle_sck(logic [1:0] spi_mode);
        case (spi_mode)
            MODE_0: return 0;
            MODE_1: return 0;
            MODE_2: return 1;
            MODE_3: return 1;
            default: return 0;
        endcase
    endfunction

    // Helper: wait for sck edge (posedge=1, negedge=0)
    task automatic wait_sck_edge(int edge_type);
        if (edge_type) begin
            @(posedge sck);
        end else begin
            @(negedge sck);
        end
    endtask

    // ============================================================
    // Test: msb_shift_miso_0 (MSB first, MISO=0)
    // ============================================================
    task automatic test_msb_shift_miso_0();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        logic [WORD_LEN-1:0] expected_rx;
        logic [WORD_LEN-1:0] shift_reg_model;
        int i;
        int shift_edge;
        int capture_edge;

        $display("Running test_msb_shift_miso_0...");

        do_reset();

        // Configure: MSB first, MODE_0, prescaler=0 (fastest)
        lsbfirst <= 0;
        mode <= MODE_0;
        prescaller <= 3'd0;

        tx_data = 8'b10110010;
        miso <= 0; // MISO driven low

        shift_edge = get_shift_edge(MODE_0);
        capture_edge = get_capture_edge(MODE_0);

        // Write data to start transaction
        write_data(tx_data);

        // Wait for SS to go low (transaction start)
        while (ss !== 1'b0) @(posedge clk);

        // Model the shift register behavior
        shift_reg_model = tx_data;

        // For MSB first, bits are shifted out MSB first
        // At each shift edge, shift_reg_model shifts left by 1,
        // and MISO (0) is captured at capture edge into LSB
        for (i = 0; i < WORD_LEN; i++) begin
            // Wait for shift edge
            wait_sck_edge(shift_edge);

            // Check MOSI matches MSB of shift_reg_model
            if (mosi !== shift_reg_model[WORD_LEN-1]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] msb_shift_miso_0: MOSI bit %0d mismatch. Expected %b, got %b",
                       i, shift_reg_model[WORD_LEN-1], mosi); end
            end

            // Shift out MSB
            shift_reg_model = {shift_reg_model[WORD_LEN-2:0], 1'b0};

            // Wait for capture edge
            wait_sck_edge(capture_edge);

            // Capture MISO=0 into LSB
            shift_reg_model[0] = 0;
        end

        // Wait for charreceived
        wait_charreceived();

        // Read received data
        read_data(rx_data);

        expected_rx = 8'b00000000; // All zeros from MISO

        if (rx_data !== expected_rx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] msb_shift_miso_0: Received data mismatch. Expected %b, got %b",
                   expected_rx, rx_data); end
        end

        $display("PASS: msb_shift_miso_0");
    endtask

    // ============================================================
    // Test: msb_shift_miso_1 (MSB first, MISO=1)
    // ============================================================
    task automatic test_msb_shift_miso_1();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        logic [WORD_LEN-1:0] expected_rx;
        logic [WORD_LEN-1:0] shift_reg_model;
        int i;
        int shift_edge;
        int capture_edge;

        $display("Running test_msb_shift_miso_1...");

        do_reset();

        // Configure: MSB first, MODE_1, prescaler=0
        lsbfirst <= 0;
        mode <= MODE_1;
        prescaller <= 3'd0;

        tx_data = 8'b01001101;
        miso <= 1; // MISO driven high

        shift_edge = get_shift_edge(MODE_1);
        capture_edge = get_capture_edge(MODE_1);

        // Write data to start transaction
        write_data(tx_data);

        // Wait for SS to go low
        while (ss !== 1'b0) @(posedge clk);

        shift_reg_model = tx_data;

        for (i = 0; i < WORD_LEN; i++) begin
            wait_sck_edge(shift_edge);

            if (mosi !== shift_reg_model[WORD_LEN-1]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] msb_shift_miso_1: MOSI bit %0d mismatch. Expected %b, got %b",
                       i, shift_reg_model[WORD_LEN-1], mosi); end
            end

            shift_reg_model = {shift_reg_model[WORD_LEN-2:0], 1'b0};

            wait_sck_edge(capture_edge);

            // Capture MISO=1 into LSB
            shift_reg_model[0] = 1;
        end

        wait_charreceived();
        read_data(rx_data);

        expected_rx = 8'b11111111; // All ones from MISO

        if (rx_data !== expected_rx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] msb_shift_miso_1: Received data mismatch. Expected %b, got %b",
                   expected_rx, rx_data); end
        end

        $display("PASS: msb_shift_miso_1");
    endtask

    // ============================================================
    // Test: lsb_shift_miso_0 (LSB first, MISO=0)
    // ============================================================
    task automatic test_lsb_shift_miso_0();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        logic [WORD_LEN-1:0] expected_rx;
        logic [WORD_LEN-1:0] shift_reg_model;
        int i;
        int shift_edge;
        int capture_edge;

        $display("Running test_lsb_shift_miso_0...");

        do_reset();

        // Configure: LSB first, MODE_2, prescaler=0
        lsbfirst <= 1;
        mode <= MODE_2;
        prescaller <= 3'd0;

        tx_data = 8'b11000110;
        miso <= 0; // MISO driven low

        shift_edge = get_shift_edge(MODE_2);
        capture_edge = get_capture_edge(MODE_2);

        write_data(tx_data);

        while (ss !== 1'b0) @(posedge clk);

        shift_reg_model = tx_data;

        // For LSB first, bits are shifted out LSB first
        // At each shift edge, shift_reg_model shifts right by 1,
        // and MISO (0) is captured at capture edge into MSB
        for (i = 0; i < WORD_LEN; i++) begin
            wait_sck_edge(shift_edge);

            // Check MOSI matches LSB of shift_reg_model
            if (mosi !== shift_reg_model[0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] lsb_shift_miso_0: MOSI bit %0d mismatch. Expected %b, got %b",
                       i, shift_reg_model[0], mosi); end
            end

            // Shift out LSB
            shift_reg_model = {1'b0, shift_reg_model[WORD_LEN-1:1]};

            wait_sck_edge(capture_edge);

            // Capture MISO=0 into MSB
            shift_reg_model[WORD_LEN-1] = 0;
        end

        wait_charreceived();
        read_data(rx_data);

        expected_rx = 8'b00000000;

        if (rx_data !== expected_rx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] lsb_shift_miso_0: Received data mismatch. Expected %b, got %b",
                   expected_rx, rx_data); end
        end

        $display("PASS: lsb_shift_miso_0");
    endtask

    // ============================================================
    // Test: lsb_shift_miso_1 (LSB first, MISO=1)
    // ============================================================
    task automatic test_lsb_shift_miso_1();
        logic [WORD_LEN-1:0] tx_data;
        logic [WORD_LEN-1:0] rx_data;
        logic [WORD_LEN-1:0] expected_rx;
        logic [WORD_LEN-1:0] shift_reg_model;
        int i;
        int shift_edge;
        int capture_edge;

        $display("Running test_lsb_shift_miso_1...");

        do_reset();

        // Configure: LSB first, MODE_3, prescaler=0
        lsbfirst <= 1;
        mode <= MODE_3;
        prescaller <= 3'd0;

        tx_data = 8'b00111001;
        miso <= 1; // MISO driven high

        shift_edge = get_shift_edge(MODE_3);
        capture_edge = get_capture_edge(MODE_3);

        write_data(tx_data);

        while (ss !== 1'b0) @(posedge clk);

        shift_reg_model = tx_data;

        for (i = 0; i < WORD_LEN; i++) begin
            wait_sck_edge(shift_edge);

            if (mosi !== shift_reg_model[0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] lsb_shift_miso_1: MOSI bit %0d mismatch. Expected %b, got %b",
                       i, shift_reg_model[0], mosi); end
            end

            shift_reg_model = {1'b0, shift_reg_model[WORD_LEN-1:1]};

            wait_sck_edge(capture_edge);

            // Capture MISO=1 into MSB
            shift_reg_model[WORD_LEN-1] = 1;
        end

        wait_charreceived();
        read_data(rx_data);

        expected_rx = 8'b11111111;

        if (rx_data !== expected_rx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] lsb_shift_miso_1: Received data mismatch. Expected %b, got %b",
                   expected_rx, rx_data); end
        end

        $display("PASS: lsb_shift_miso_1");
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        $display("Starting tb_REQ_07 tests...");

        test_msb_shift_miso_0();
        test_msb_shift_miso_1();
        test_lsb_shift_miso_0();
        test_lsb_shift_miso_1();

        $display("PASS: [REQ_07]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_08 =====
module tb_REQ_08;
    reg __req_done = 1'b0;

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
    logic [WORD_LEN-1:0] data_drv;
    logic data_drv_en;
    assign data = data_drv_en ? data_drv : {WORD_LEN{1'bz}};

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
    always #5 clk = ~clk; // 100 MHz clock

    // Test control
    initial begin
        $display("Starting SPI Master Testbench for REQ_08");
        run_tests();
        $display("ALL TESTS PASSED");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Main test sequence
    task automatic run_tests();
        // Test configurations
        test_mode_0_msb();
        test_mode_0_lsb();
        test_mode_1_msb();
        test_mode_1_lsb();
        test_mode_2_msb();
        test_mode_2_lsb();
        test_mode_3_msb();
        test_mode_3_lsb();
        test_prescaler_variations();
        test_consecutive_transfers();
        test_error_conditions();
    endtask

    // Helper task to reset DUT
    task automatic reset_dut();
        rst = 1;
        wr = 0;
        rd = 0;
        data_drv_en = 0;
        prescaller = 3'd0;
        lsbfirst = 0;
        mode = 2'd0;
        res_senderr = 0;
        miso = 0;
        @(posedge clk);
        rst = 0;
        @(posedge clk);
        // Clear any pending senderr
        res_senderr = 1;
        @(posedge clk);
        res_senderr = 0;
        @(posedge clk);
    endtask

    // Task to write data to DUT
    task automatic write_data(input [WORD_LEN-1:0] value);
        // Wait until buffer is empty
        while (!buffempty) @(posedge clk);
        data_drv_en = 1;
        data_drv = value;
        wr = 1;
        @(posedge clk);
        wr = 0;
        data_drv_en = 0;
        @(posedge clk);
    endtask

    // Task to read data from DUT
    task automatic read_data(output [WORD_LEN-1:0] value);
        // Wait for charreceived
        while (!charreceived) @(posedge clk);
        rd = 1;
        @(posedge clk);
        value = data;
        rd = 0;
        @(posedge clk);
    endtask

    // Task to provide MISO data during transfer
    task automatic provide_miso(input [WORD_LEN-1:0] miso_data, input bit lsb_first);
        integer i;
        if (lsb_first) begin
            for (i = 0; i < WORD_LEN; i++) begin
                // Wait for SCK edge where MISO is sampled
                // Sampling occurs on opposite phase of MOSI drive
                // We need to align with DUT's sampling point
                @(posedge clk); // Wait for internal state update
                // Provide bit
                miso = miso_data[i];
                // Wait for next SCK edge
                @(negedge sck or posedge sck);
            end
        end else begin
            for (i = WORD_LEN-1; i >= 0; i--) begin
                @(posedge clk);
                miso = miso_data[i];
                @(negedge sck or posedge sck);
            end
        end
    endtask

    // Task to verify MOSI output during transfer
    task automatic verify_mosi(input [WORD_LEN-1:0] expected_data, input bit lsb_first);
        integer i;
        logic expected_bit;
        if (lsb_first) begin
            for (i = 0; i < WORD_LEN; i++) begin
                expected_bit = expected_data[i];
                // Wait for MOSI to be driven (on appropriate SCK edge)
                @(posedge clk);
                // Check MOSI after it should be stable
                if (mosi !== expected_bit) begin
                    begin if (!__req_done) $fatal(1, "FAIL: MOSI bit %0d mismatch. Expected %b, got %b", i, expected_bit, mosi); end
                end
                // Wait for next SCK edge
                @(negedge sck or posedge sck);
            end
        end else begin
            for (i = WORD_LEN-1; i >= 0; i--) begin
                expected_bit = expected_data[i];
                @(posedge clk);
                if (mosi !== expected_bit) begin
                    begin if (!__req_done) $fatal(1, "FAIL: MOSI bit %0d mismatch. Expected %b, got %b", i, expected_bit, mosi); end
                end
                @(negedge sck or posedge sck);
            end
        end
    endtask

    // Test SPI Mode 0 (CPOL=0, CPHA=0) with MSB first
    task automatic test_mode_0_msb();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing Mode 0, MSB first");
        reset_dut();
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'd0; // Fastest clock

        tx_data = 8'hA5;
        expected_rx = 8'h5A;

        // Start write
        write_data(tx_data);

        // Provide MISO data and verify MOSI simultaneously
        fork
            begin
                provide_miso(expected_rx, 0);
            end
            begin
                verify_mosi(tx_data, 0);
            end
        join

        // Read received data
        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            begin if (!__req_done) $fatal(1, "FAIL: Mode 0 MSB received data mismatch. Expected %h, got %h", expected_rx, rx_data); end
        end
        $display("PASS: Mode 0, MSB first");
    endtask

    // Test SPI Mode 0 (CPOL=0, CPHA=0) with LSB first
    task automatic test_mode_0_lsb();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing Mode 0, LSB first");
        reset_dut();
        mode = 2'b00;
        lsbfirst = 1;
        prescaller = 3'd0;

        tx_data = 8'hA5;
        expected_rx = 8'h5A;

        write_data(tx_data);

        fork
            begin
                provide_miso(expected_rx, 1);
            end
            begin
                verify_mosi(tx_data, 1);
            end
        join

        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            begin if (!__req_done) $fatal(1, "FAIL: Mode 0 LSB received data mismatch. Expected %h, got %h", expected_rx, rx_data); end
        end
        $display("PASS: Mode 0, LSB first");
    endtask

    // Test SPI Mode 1 (CPOL=0, CPHA=1) with MSB first
    task automatic test_mode_1_msb();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing Mode 1, MSB first");
        reset_dut();
        mode = 2'b01;
        lsbfirst = 0;
        prescaller = 3'd0;

        tx_data = 8'hC3;
        expected_rx = 8'h3C;

        write_data(tx_data);

        fork
            begin
                provide_miso(expected_rx, 0);
            end
            begin
                verify_mosi(tx_data, 0);
            end
        join

        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            begin if (!__req_done) $fatal(1, "FAIL: Mode 1 MSB received data mismatch. Expected %h, got %h", expected_rx, rx_data); end
        end
        $display("PASS: Mode 1, MSB first");
    endtask

    // Test SPI Mode 1 (CPOL=0, CPHA=1) with LSB first
    task automatic test_mode_1_lsb();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing Mode 1, LSB first");
        reset_dut();
        mode = 2'b01;
        lsbfirst = 1;
        prescaller = 3'd0;

        tx_data = 8'hC3;
        expected_rx = 8'h3C;

        write_data(tx_data);

        fork
            begin
                provide_miso(expected_rx, 1);
            end
            begin
                verify_mosi(tx_data, 1);
            end
        join

        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            begin if (!__req_done) $fatal(1, "FAIL: Mode 1 LSB received data mismatch. Expected %h, got %h", expected_rx, rx_data); end
        end
        $display("PASS: Mode 1, LSB first");
    endtask

    // Test SPI Mode 2 (CPOL=1, CPHA=0) with MSB first
    task automatic test_mode_2_msb();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing Mode 2, MSB first");
        reset_dut();
        mode = 2'b10;
        lsbfirst = 0;
        prescaller = 3'd0;

        tx_data = 8'hF0;
        expected_rx = 8'h0F;

        write_data(tx_data);

        fork
            begin
                provide_miso(expected_rx, 0);
            end
            begin
                verify_mosi(tx_data, 0);
            end
        join

        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            begin if (!__req_done) $fatal(1, "FAIL: Mode 2 MSB received data mismatch. Expected %h, got %h", expected_rx, rx_data); end
        end
        $display("PASS: Mode 2, MSB first");
    endtask

    // Test SPI Mode 2 (CPOL=1, CPHA=0) with LSB first
    task automatic test_mode_2_lsb();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing Mode 2, LSB first");
        reset_dut();
        mode = 2'b10;
        lsbfirst = 1;
        prescaller = 3'd0;

        tx_data = 8'hF0;
        expected_rx = 8'h0F;

        write_data(tx_data);

        fork
            begin
                provide_miso(expected_rx, 1);
            end
            begin
                verify_mosi(tx_data, 1);
            end
        join

        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            begin if (!__req_done) $fatal(1, "FAIL: Mode 2 LSB received data mismatch. Expected %h, got %h", expected_rx, rx_data); end
        end
        $display("PASS: Mode 2, LSB first");
    endtask

    // Test SPI Mode 3 (CPOL=1, CPHA=1) with MSB first
    task automatic test_mode_3_msb();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing Mode 3, MSB first");
        reset_dut();
        mode = 2'b11;
        lsbfirst = 0;
        prescaller = 3'd0;

        tx_data = 8'hAA;
        expected_rx = 8'h55;

        write_data(tx_data);

        fork
            begin
                provide_miso(expected_rx, 0);
            end
            begin
                verify_mosi(tx_data, 0);
            end
        join

        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            begin if (!__req_done) $fatal(1, "FAIL: Mode 3 MSB received data mismatch. Expected %h, got %h", expected_rx, rx_data); end
        end
        $display("PASS: Mode 3, MSB first");
    endtask

    // Test SPI Mode 3 (CPOL=1, CPHA=1) with LSB first
    task automatic test_mode_3_lsb();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing Mode 3, LSB first");
        reset_dut();
        mode = 2'b11;
        lsbfirst = 1;
        prescaller = 3'd0;

        tx_data = 8'hAA;
        expected_rx = 8'h55;

        write_data(tx_data);

        fork
            begin
                provide_miso(expected_rx, 1);
            end
            begin
                verify_mosi(tx_data, 1);
            end
        join

        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            begin if (!__req_done) $fatal(1, "FAIL: Mode 3 LSB received data mismatch. Expected %h, got %h", expected_rx, rx_data); end
        end
        $display("PASS: Mode 3, LSB first");
    endtask

    // Test with different prescaler values
    task automatic test_prescaler_variations();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing prescaler variations");
        
        // Test with prescaler = 1 (slower clock)
        reset_dut();
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'd1;
        
        tx_data = 8'h12;
        expected_rx = 8'h34;
        
        write_data(tx_data);
        
        fork
            begin
                provide_miso(expected_rx, 0);
            end
            begin
                verify_mosi(tx_data, 0);
            end
        join        
        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            begin if (!__req_done) $fatal(1, "FAIL: Prescaler 1 data mismatch. Expected %h, got %h", expected_rx, rx_data); end
        end
        
        // Test with prescaler = 7 (slowest clock)
        reset_dut();
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'd7;
        
        tx_data = 8'h56;
        expected_rx = 8'h78;        
        write_data(tx_data);        
        fork
            begin
                provide_miso(expected_rx, 0);
            end
            begin
                verify_mosi(tx_data, 0);
            end
        join        
        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            begin if (!__req_done) $fatal(1, "FAIL: Prescaler 7 data mismatch. Expected %h, got %h", expected_rx, rx_data); end
        end
        
        $display("PASS: Prescaler variations");
    endtask

    // Test consecutive transfers
    task automatic test_consecutive_transfers();
        logic [WORD_LEN-1:0] tx_data1, tx_data2, rx_data1, rx_data2;
        logic [WORD_LEN-1:0] expected_rx1, expected_rx2;
        $display("Testing consecutive transfers");
        
        reset_dut();
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'd0;
        
        tx_data1 = 8'h11;
        expected_rx1 = 8'h22;
        tx_data2 = 8'h33;
        expected_rx2 = 8'h44;
        
        // First transfer
        write_data(tx_data1);
        fork
            begin
                provide_miso(expected_rx1, 0);
            end
            begin
                verify_mosi(tx_data1, 0);
            end
        join
        read_data(rx_data1);
        if (rx_data1 !== expected_rx1) begin
            begin if (!__req_done) $fatal(1, "FAIL: First consecutive transfer data mismatch. Expected %h, got %h", expected_rx1, rx_data1); end
        end
        
        // Second transfer immediately after
        write_data(tx_data2);
        fork
            begin
                provide_miso(expected_rx2, 0);
            end
            begin
                verify_mosi(tx_data2, 0);
            end
        join
        read_data(rx_data2);
        if (rx_data2 !== expected_rx2) begin
            begin if (!__req_done) $fatal(1, "FAIL: Second consecutive transfer data mismatch. Expected %h, got %h", expected_rx2, rx_data2); end
        end
        
        $display("PASS: Consecutive transfers");
    endtask

    // Test error conditions
    task automatic test_error_conditions();
        logic [WORD_LEN-1:0] tx_data, rx_data;
        $display("Testing error conditions");
        
        // Test write to full buffer
        reset_dut();
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'd7; // Slow clock to keep buffer busy
        
        tx_data = 8'hAA;
        write_data(tx_data); // This should start transfer
        
        // Try to write again while busy
        @(posedge clk);
        data_drv_en = 1;
        data_drv = 8'hBB;
        wr = 1;
        @(posedge clk);
        wr = 0;
        data_drv_en = 0;
        @(posedge clk);
        
        // Check senderr is asserted
        if (senderr !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: senderr not asserted on write to full buffer"); end
        end
        
        // Reset senderr
        res_senderr = 1;
        @(posedge clk);
        res_senderr = 0;
        @(posedge clk);
        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: senderr not cleared after res_senderr"); end
        end
        
        // Complete the transfer
        provide_miso(8'h00, 0);
        read_data(rx_data);
        
        // Test read from empty buffer
        @(posedge clk);
        rd = 1;
        @(posedge clk);
        rd = 0;
        @(posedge clk);
        // Should not cause error but buffempty should be high
        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: buffempty not asserted when buffer is empty"); end
        end
        
        $display("PASS: Error conditions");
    endtask

    // Monitor for unexpected behavior
    always @(posedge clk) begin
        // Check that ss is low during transfer
        if (dut.state == dut.state_busy && ss !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: ss not asserted during busy state"); end
        end
    end

endmodule

// ===== Requirement Group: REQ_09 =====
module tb_REQ_09;
    reg __req_done = 1'b0;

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

    // Track charreceived toggles
    logic prev_charreceived;
    int   charreceived_toggle_count;

    // Task to wait for charreceived to change
    task automatic wait_charreceived_change();
        logic current;
        current = charreceived;
        while (charreceived == current) begin
            @(posedge clk);
        end
    endtask

    // Task to perform a write operation
    task automatic do_write(input logic [WORD_LEN-1:0] value);
        // Wait until buffer is empty
        while (buffempty !== 1'b1) begin
            @(posedge clk);
        end
        // Drive data and assert wr
        data_drive = value;
        data_oe = 1'b1;
        wr = 1'b1;
        @(posedge clk);
        wr = 1'b0;
        data_oe = 1'b0;
        @(posedge clk);
    endtask

    // Task to perform a read operation
    task automatic do_read();
        rd = 1'b1;
        @(posedge clk);
        rd = 1'b0;
        @(posedge clk);
    endtask

    // Task to wait for a transaction to complete (charreceived toggles)
    task automatic wait_transaction_complete();
        wait_charreceived_change();
    endtask

    // Task to reset the DUT
    task automatic reset_dut();
        rst = 1'b1;
        repeat(4) @(posedge clk);
        rst = 1'b0;
        repeat(2) @(posedge clk);
    endtask

    // Task to clear senderr if set
    task automatic clear_senderr();
        if (senderr) begin
            res_senderr = 1'b1;
            @(posedge clk);
            res_senderr = 1'b0;
            @(posedge clk);
        end
    endtask

    // Initialization
    initial begin
        // Initialize signals
        clk = 0;
        rst = 0;
        wr = 0;
        rd = 0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;
        data_drive = 0;
        data_oe = 1'b0;
        prev_charreceived = 1'b0;
        charreceived_toggle_count = 0;

        // Apply reset
        reset_dut();

        // ============================================
        // Test 1: char_received_toggle
        // Description: On word completion, the producer flag (charreceived)
        // toggles to indicate a new character is available.
        // ============================================
        $display("Test 1: char_received_toggle");
        prev_charreceived = charreceived;
        charreceived_toggle_count = 0;

        // Write first byte
        do_write(8'hA5);
        // Wait for transaction to complete
        wait_transaction_complete();
        // Check that charreceived toggled
        if (charreceived == prev_charreceived) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_09] charreceived did not toggle after first transaction"); end
        end
        charreceived_toggle_count++;
        prev_charreceived = charreceived;
        $display("  charreceived toggled after first transaction (count=%0d)", charreceived_toggle_count);

        // Write second byte
        do_write(8'h5A);
        wait_transaction_complete();
        if (charreceived == prev_charreceived) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_09] charreceived did not toggle after second transaction"); end
        end
        charreceived_toggle_count++;
        prev_charreceived = charreceived;
        $display("  charreceived toggled after second transaction (count=%0d)", charreceived_toggle_count);

        // ============================================
        // Test 2: completion_with_unread_character
        // Description: If a previous character is still pending (not read),
        // a new word completion should NOT toggle charreceived again.
        // The flag should remain in its current state until read.
        // ============================================
        $display("Test 2: completion_with_unread_character");

        // Write a byte but do NOT read it
        do_write(8'h3C);
        wait_transaction_complete();
        if (charreceived == prev_charreceived) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_09] charreceived did not toggle for pending character"); end
        end
        prev_charreceived = charreceived;
        $display("  First character received, charreceived toggled");

        // Now write another byte while the first is still unread
        do_write(8'hC3);
        wait_transaction_complete();
        // charreceived should NOT toggle because previous character is still pending
        if (charreceived != prev_charreceived) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_09] charreceived toggled when previous character was still pending"); end
        end
        $display("  Second character completed, charreceived did NOT toggle (previous pending)");

        // ============================================
        // Test 3: read_clears_char
        // Description: A read event acknowledges a pending character by
        // toggling the consumer flag (charreceived). After reading,
        // charreceived should toggle back, indicating the character
        // has been consumed.
        // ============================================
        $display("Test 3: read_clears_char");

        // Read the first pending character
        prev_charreceived = charreceived;
        do_read();
        // After read, charreceived should toggle (consumer acknowledges)
        if (charreceived == prev_charreceived) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_09] charreceived did not toggle after read (consumer acknowledge)"); end
        end
        $display("  After first read, charreceived toggled (consumer acknowledged)");

        // Now the second character should still be pending
        // Read the second character
        prev_charreceived = charreceived;
        do_read();
        if (charreceived == prev_charreceived) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_09] charreceived did not toggle after second read"); end
        end
        $display("  After second read, charreceived toggled again");

        // ============================================
        // Test 4: Verify no spurious toggles on empty read
        // Description: Reading when no character is pending should not
        // cause charreceived to toggle.
        // ============================================
        $display("Test 4: read_when_no_pending_character");

        // Ensure buffer is empty and no character pending
        // Read again - should not toggle charreceived
        prev_charreceived = charreceived;
        do_read();
        if (charreceived != prev_charreceived) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_09] charreceived toggled on read with no pending character"); end
        end
        $display("  Read with no pending character did not toggle charreceived");

        // ============================================
        // Test 5: Multiple write-read sequences
        // Description: Verify correct toggling behavior over multiple
        // write-read cycles.
        // ============================================
        $display("Test 5: multiple_write_read_sequences");

        for (int i = 0; i < 4; i++) begin
            // Write
            do_write(8'(i));
            wait_transaction_complete();
            prev_charreceived = charreceived;
            // Read
            do_read();
            if (charreceived == prev_charreceived) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_09] charreceived did not toggle on read in sequence %0d", i); end
            end
        end
        $display("  Multiple write-read sequences passed");

        // ============================================
        // Test 6: Back-to-back writes without reads
        // Description: Write multiple bytes without reading any.
        // charreceived should toggle only on the first completion.
        // ============================================
        $display("Test 6: back_to_back_writes_without_reads");

        // Write first byte
        do_write(8'h11);
        wait_transaction_complete();
        prev_charreceived = charreceived;
        if (charreceived == 1'b0 && prev_charreceived == 1'b0) begin
            // This check is already covered; just tracking
        end
        $display("  First write completed, charreceived toggled");

        // Write second byte without reading first
        do_write(8'h22);
        wait_transaction_complete();
        if (charreceived != prev_charreceived) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_09] charreceived toggled on second back-to-back write without read"); end
        end
        $display("  Second write completed, charreceived did NOT toggle (previous pending)");

        // Write third byte without reading
        do_write(8'h33);
        wait_transaction_complete();
        if (charreceived != prev_charreceived) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_09] charreceived toggled on third back-to-back write without read"); end
        end
        $display("  Third write completed, charreceived did NOT toggle (previous pending)");

        // Now read all three
        for (int i = 0; i < 3; i++) begin
            prev_charreceived = charreceived;
            do_read();
            if (charreceived == prev_charreceived) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_09] charreceived did not toggle on read %0d after back-to-back writes", i); end
            end
        end
        $display("  All three reads toggled charreceived correctly");

        // ============================================
        // Test 7: Reset behavior
        // Description: After reset, charreceived should be stable and
        // new transactions should toggle correctly.
        // ============================================
        $display("Test 7: reset_behavior");

        reset_dut();
        prev_charreceived = charreceived;

        // Write and verify toggle
        do_write(8'hFF);
        wait_transaction_complete();
        if (charreceived == prev_charreceived) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_09] charreceived did not toggle after reset and write"); end
        end
        $display("  After reset, charreceived toggles correctly on new transaction");

        // Read and verify toggle
        prev_charreceived = charreceived;
        do_read();
        if (charreceived == prev_charreceived) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_09] charreceived did not toggle on read after reset"); end
        end
        $display("  After reset, read toggles charreceived correctly");

        // All tests passed
        $display("PASS: [REQ_09]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_12 =====
module tb_REQ_12;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;

    // DUT interface signals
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
    logic [WORD_LEN-1:0] data_drv;
    logic data_oe;
    assign data = data_oe ? data_drv : {WORD_LEN{1'bz}};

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

    // Task to drive data bus
    task drive_data(input logic [WORD_LEN-1:0] val);
        data_drv = val;
        data_oe = 1'b1;
    endtask

    task release_data();
        data_oe = 1'b0;
    endtask

    // Task to perform a write operation
    task do_write(input logic [WORD_LEN-1:0] val);
        @(negedge clk);
        drive_data(val);
        wr = 1'b1;
        @(negedge clk);
        wr = 1'b0;
        release_data();
    endtask

    // Task to wait until DUT is idle
    task wait_idle();
        // Wait for ss to go high and state to become idle
        // We can monitor ss and charreceived to know transaction is done
        @(posedge clk);
        while (ss === 1'b0) begin
            @(posedge clk);
        end
        // Extra cycle for safety
        @(posedge clk);
    endtask

    // Task to reset DUT
    task do_reset();
        rst = 1'b1;
        wr = 1'b0;
        rd = 1'b0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;
        release_data();
        repeat(4) @(posedge clk);
        rst = 1'b0;
        repeat(2) @(posedge clk);
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        do_reset();

        // ------------------------------------------------------------
        // Test 1: Verify MOSI is high when SS is deasserted (high)
        // ------------------------------------------------------------
        $display("Test 1: Check MOSI high when SS is deasserted");
        // After reset, SS should be high (deasserted)
        if (ss !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] SS expected high after reset, got %b", ss); end
        end
        // Check MOSI is high
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected high when SS deasserted, got %b", mosi); end
        end

        // ------------------------------------------------------------
        // Test 2: Verify MOSI reflects internal signal when SS is asserted (low)
        // We need to initiate a transaction and observe MOSI during transmission
        // ------------------------------------------------------------
        $display("Test 2: Check MOSI reflects internal MOSI when SS is asserted");

        // Configure for a known transaction
        prescaller = 3'd0;  // Fastest clock
        lsbfirst = 1'b0;    // MSB first
        mode = 2'b00;       // Mode 0
        miso = 1'b1;        // Drive MISO high to see clear pattern

        // Write data 0xA5 (10100101) - MSB first: 1,0,1,0,0,1,0,1
        do_write(8'hA5);

        // Wait for SS to go low (asserted)
        @(posedge clk);
        while (ss === 1'b1) begin
            @(posedge clk);
        end

        // Now SS is low, we should see MOSI toggling according to data
        // We'll sample MOSI at the appropriate edges based on mode 0
        // Mode 0: CPOL=0, CPHA=0 -> data sampled on rising edge of SCK,
        // data changes on falling edge. We'll check MOSI just after SCK falling edge.

        // Wait for first SCK falling edge (after SS assertion)
        // In mode 0, SCK starts low, first edge is rising, then falling
        // We need to wait for the first falling edge to see first bit
        @(negedge sck);  // First falling edge - first bit (MSB=1) should be on MOSI
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected 1 (MSB of 0xA5) on first bit, got %b", mosi); end
        end

        @(negedge sck);  // Second bit (0)
        if (mosi !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected 0 on second bit, got %b", mosi); end
        end

        @(negedge sck);  // Third bit (1)
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected 1 on third bit, got %b", mosi); end
        end

        @(negedge sck);  // Fourth bit (0)
        if (mosi !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected 0 on fourth bit, got %b", mosi); end
        end

        @(negedge sck);  // Fifth bit (0)
        if (mosi !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected 0 on fifth bit, got %b", mosi); end
        end

        @(negedge sck);  // Sixth bit (1)
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected 1 on sixth bit, got %b", mosi); end
        end

        @(negedge sck);  // Seventh bit (0)
        if (mosi !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected 0 on seventh bit, got %b", mosi); end
        end

        @(negedge sck);  // Eighth bit (1) - LSB
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected 1 (LSB of 0xA5) on eighth bit, got %b", mosi); end
        end

        // Wait for transaction to complete (SS goes high)
        wait_idle();

        // ------------------------------------------------------------
        // Test 3: Verify MOSI returns high after SS deasserts
        // ------------------------------------------------------------
        $display("Test 3: Check MOSI returns high after SS deasserts");
        if (ss !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] SS expected high after transaction, got %b", ss); end
        end
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected high after SS deasserted, got %b", mosi); end
        end

        // ------------------------------------------------------------
        // Test 4: Test with different data pattern (0x00) to see MOSI low during transaction
        // ------------------------------------------------------------
        $display("Test 4: Check MOSI with all-zero data when SS asserted");
        do_write(8'h00);
        @(posedge clk);
        while (ss === 1'b1) begin
            @(posedge clk);
        end

        // Check first bit after SS assertion
        @(negedge sck);
        if (mosi !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected 0 for all-zero data, got %b", mosi); end
        end

        // Wait for completion
        wait_idle();

        // Verify MOSI high again
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected high after all-zero transaction, got %b", mosi); end
        end

        // ------------------------------------------------------------
        // Test 5: Test with LSB first mode
        // ------------------------------------------------------------
        $display("Test 5: Check MOSI with LSB first mode");
        lsbfirst = 1'b1;  // LSB first
        // Write 0xC3 (11000011) - LSB first: 1,1,0,0,0,0,1,1
        do_write(8'hC3);

        @(posedge clk);
        while (ss === 1'b1) begin
            @(posedge clk);
        end

        // Check LSB first bit order
        @(negedge sck);  // First bit: LSB=1
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected 1 (LSB of 0xC3) on first bit, got %b", mosi); end
        end

        @(negedge sck);  // Second bit: 1
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected 1 on second bit, got %b", mosi); end
        end

        @(negedge sck);  // Third bit: 0
        if (mosi !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected 0 on third bit, got %b", mosi); end
        end

        wait_idle();

        // Verify MOSI high after transaction
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected high after LSB-first transaction, got %b", mosi); end
        end

        // ------------------------------------------------------------
        // Test 6: Test with SPI Mode 3 (CPOL=1, CPHA=1)
        // ------------------------------------------------------------
        $display("Test 6: Check MOSI behavior with SPI Mode 3");
        mode = 2'b11;  // Mode 3
        lsbfirst = 1'b0;  // MSB first
        // Write 0x5A (01011010)
        do_write(8'h5A);

        @(posedge clk);
        while (ss === 1'b1) begin
            @(posedge clk);
        end

        // In mode 3, SCK starts high, first edge is falling, data changes on rising edge
        // We'll check MOSI after SCK rising edge (when data is stable)
        @(posedge sck);  // First rising edge - first bit (MSB=0)
        if (mosi !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected 0 (MSB of 0x5A) in mode 3, got %b", mosi); end
        end

        @(posedge sck);  // Second bit (1)
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected 1 in mode 3, got %b", mosi); end
        end

        wait_idle();

        // Verify MOSI high after transaction
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected high after mode 3 transaction, got %b", mosi); end
        end

        // ------------------------------------------------------------
        // Test 7: Verify MOSI during idle state between transactions
        // ------------------------------------------------------------
        $display("Test 7: Check MOSI stays high during idle between transactions");
        // Already idle, check MOSI
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected high during idle, got %b", mosi); end
        end

        // Do another transaction
        mode = 2'b00;
        do_write(8'hFF);
        wait_idle();

        // Check MOSI after transaction
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI expected high after second transaction, got %b", mosi); end
        end

        $display("PASS: [REQ_12]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module spi_master_combined_tb;
    tb_REQ_01 u_REQ_01();
    tb_REQ_03 u_REQ_03();
    tb_REQ_04 u_REQ_04();
    tb_REQ_07 u_REQ_07();
    tb_REQ_08 u_REQ_08();
    tb_REQ_09 u_REQ_09();
    tb_REQ_12 u_REQ_12();

    initial begin
        wait (u_REQ_01.__req_done && u_REQ_03.__req_done && u_REQ_04.__req_done && u_REQ_07.__req_done && u_REQ_08.__req_done && u_REQ_09.__req_done && u_REQ_12.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
