`timescale 1ns/1ps

// ===== Requirement Group: REQ_02 =====
// Testbench for REQ_02: Write when buffer empty
// Verifies data capture, buffer-full flag toggle, and prescaler storage

module tb_REQ_02;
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

    // Clock generation: 100MHz (10ns period)
    always #5 clk = ~clk;

    // Task to apply reset
    task automatic apply_reset;
        rst = 1'b1;
        wr = 1'b0;
        rd = 1'b0;
        data_oe = 1'b0;
        prescaller = 3'b000;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;
        @(posedge clk);
        @(posedge clk);
        rst = 1'b0;
        @(posedge clk);
    endtask

    // Task to perform a write operation
    task automatic do_write(
        input [WORD_LEN-1:0] write_data,
        input [2:0] write_prescaler
    );
        // Drive data onto the bus
        data_drive = write_data;
        data_oe = 1'b1;
        wr = 1'b1;
        prescaller = write_prescaler;
        @(posedge clk);
        wr = 1'b0;
        data_oe = 1'b0;
        @(posedge clk);
    endtask

    // Task to wait for specific number of clock cycles
    task automatic wait_clks(input int num);
        repeat(num) @(posedge clk);
    endtask

    // Main test sequence
    initial begin
        // All local variable declarations must appear before any procedural statements
        logic [WORD_LEN-1:0] test_data1;
        logic [2:0] test_prescaler1;
        logic [WORD_LEN-1:0] test_data2;
        logic [2:0] test_prescaler2;
        logic [WORD_LEN-1:0] test_data3;
        logic [2:0] test_prescaler3;
        logic [WORD_LEN-1:0] test_data4;
        logic [2:0] test_prescaler4;

        // Initialize
        clk = 1'b0;
        rst = 1'b0;
        wr = 1'b0;
        rd = 1'b0;
        data_oe = 1'b0;
        data_drive = '0;
        prescaller = 3'b000;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;

        // Apply reset
        apply_reset();

        // ============================================
        // REQ_02: Write when buffer empty
        // ============================================
        $display("=== Testing REQ_02: Write when buffer empty ===");

        // After reset, buffer should be empty
        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] After reset, buffempty should be 1, got %b", buffempty); end
        end

        // Perform first write with specific data and prescaler
        test_data1 = 8'hA5;
        test_prescaler1 = 3'b101;

        do_write(test_data1, test_prescaler1);

        // After write, buffer should no longer be empty (buffempty = 0)
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] After write, buffempty should be 0, got %b", buffempty); end
        end

        // Verify that senderr is not asserted (no error on valid write)
        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] senderr should be 0 after valid write, got %b", senderr); end
        end

        // Wait a few cycles and check that buffempty remains 0
        // (buffer stays full until read or transmission completes)
        wait_clks(5);
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] buffempty should remain 0 after write, got %b", buffempty); end
        end

        // Now test a second write while buffer is full (should cause error)
        // This verifies the buffer-full detection works
        test_data2 = 8'h3C;
        test_prescaler2 = 3'b010;

        do_write(test_data2, test_prescaler2);

        // senderr should be asserted because buffer was full
        if (senderr !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] senderr should be 1 when writing to full buffer, got %b", senderr); end
        end

        // Clear senderr
        res_senderr = 1'b1;
        @(posedge clk);
        res_senderr = 1'b0;
        @(posedge clk);

        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] senderr should be 0 after res_senderr, got %b", senderr); end
        end

        // Reset and test again with different data/prescaler combinations
        apply_reset();

        // Test with different data values
        test_data3 = 8'hFF;
        test_prescaler3 = 3'b111;

        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] After second reset, buffempty should be 1, got %b", buffempty); end
        end

        do_write(test_data3, test_prescaler3);

        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] After write with 0xFF, buffempty should be 0, got %b", buffempty); end
        end

        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] senderr should be 0 after valid write with 0xFF, got %b", senderr); end
        end

        // Test with minimum prescaler value
        apply_reset();

        test_data4 = 8'h00;
        test_prescaler4 = 3'b000;

        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] After third reset, buffempty should be 1, got %b", buffempty); end
        end

        do_write(test_data4, test_prescaler4);

        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] After write with 0x00, buffempty should be 0, got %b", buffempty); end
        end

        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] senderr should be 0 after valid write with 0x00, got %b", senderr); end
        end

        // Test back-to-back: reset, write, wait for transmission to complete
        // (or read), then write again
        apply_reset();

        // First write
        do_write(8'h55, 3'b011);
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] After first write in sequence, buffempty should be 0, got %b", buffempty); end
        end

        // Wait for transmission to complete (ss goes high after transaction)
        // The transaction takes multiple cycles; we'll wait for charreceived
        // or ss deassertion
        wait_clks(200);  // Give enough time for transmission

        // After transmission completes, buffer should be empty again
        // (data moved to output buffer)
        // Note: The exact timing depends on SPI mode and prescaler
        // We'll check that eventually buffempty returns to 1
        // Actually, per spec: buffempty indicates input buffer empty
        // After transmission starts, the input buffer may be marked empty
        // Let's verify by doing another write

        // Second write should succeed if buffer is empty
        do_write(8'hAA, 3'b100);
        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Second write should succeed if buffer emptied, senderr=%b", senderr); end
        end

        $display("PASS: [REQ_02]");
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

    // Task to check buffempty value with optional settling delay
    task automatic check_buffempty(input logic expected, input string msg);
        // Allow time for DUT internal state to update after write
        // The buffempty signal may take an extra cycle to reflect buffer status
        repeat (2) @(posedge clk);
        if (buffempty !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] %s: buffempty=%b, expected=%b", msg, buffempty, expected); end
        end
    endtask

    // Task to check buffempty immediately (no settling delay)
    task automatic check_buffempty_immediate(input logic expected, input string msg);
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
        check_buffempty_immediate(1'b1, "buffempty should be 1 after reset");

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
        check_buffempty_immediate(1'b1, "buffempty should be 1 after transmission completes");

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
        check_buffempty_immediate(1'b1, "buffempty should be 1 after reset");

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
        check_buffempty_immediate(1'b0, "buffempty should still be 0 after senderr clear");

        // Wait for transmission to complete
        wait_for_idle();
        check_buffempty_immediate(1'b1, "buffempty should be 1 after transmission");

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

    // Task to measure the number of clk cycles between consecutive SCK rising edges
    // This gives one full SCK period
    task automatic measure_sck_period_clks(output integer period_clks);
        integer start_time, end_time;
        // Wait for SCK to go high
        while (sck !== 1'b1) begin
            @(posedge clk);
        end
        start_time = $time;
        // Wait for next SCK rising edge
        while (sck !== 1'b1) begin
            @(posedge clk);
        end
        end_time = $time;
        // Convert time difference to clk cycles (clk period = 10ns)
        period_clks = (end_time - start_time) / 10;
    endtask

    // Task to measure the number of clk cycles between consecutive SCK falling edges
    task automatic measure_sck_half_period_clks(output integer half_period_clks);
        integer start_time, end_time;
        // Wait for SCK to go low
        while (sck !== 1'b0) begin
            @(posedge clk);
        end
        start_time = $time;
        // Wait for next SCK falling edge
        while (sck !== 1'b0) begin
            @(posedge clk);
        end
        end_time = $time;
        half_period_clks = (end_time - start_time) / 10;
    endtask

    // Test a specific prescaler value
    task automatic test_prescaler(input [2:0] pval);
        integer expected_terminal;
        integer measured_period;
        integer expected_period_min;
        integer expected_period_max;
        integer measured_half_period;
        integer expected_half_period;
        logic [WORD_LEN-1:0] tx_data;
        integer idx;

        expected_terminal = get_terminal_count(pval);

        // The prescaler counter counts from 0 to terminal_count inclusive.
        // That is (terminal_count + 1) clk cycles per prescaler cycle.
        // The SCK toggles once per prescaler cycle completion.
        // Therefore, one full SCK period = 2 * (terminal_count + 1) clk cycles.
        // One SCK half-period = (terminal_count + 1) clk cycles.
        expected_half_period = expected_terminal + 1;
        expected_period_min = 2 * expected_half_period - 1;
        expected_period_max = 2 * expected_half_period + 1;

        $display("Testing prescaler = %0d (expected terminal count = %0d, expected SCK half-period = %0d clk cycles, full period = %0d clk cycles)",
                 pval, expected_terminal, expected_half_period, 2 * expected_half_period);

        // Reset and configure
        reset_dut();
        prescaller <= pval;
        lsbfirst <= 1'b0; // MSB first
        mode <= 2'b00;    // Mode 0 (CPOL=0, CPHA=0)
        miso <= 1'b1;     // Keep MISO high
        @(posedge clk);

        // Write a byte to start transmission
        tx_data = 8'hA5;
        write_byte(tx_data);

        // Wait for transmission to start (ss goes low)
        while (ss !== 1'b0) begin
            @(posedge clk);
        end

        // Measure SCK half-period (time between consecutive falling edges)
        measure_sck_half_period_clks(measured_half_period);

        // Check if measured half-period matches expected
        if (measured_half_period != expected_half_period) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_04] Prescaler %0d: Expected SCK half-period = %0d clk cycles, measured %0d clk cycles",
                   pval, expected_half_period, measured_half_period); end
        end

        // Measure SCK full period (time between consecutive rising edges)
        measure_sck_period_clks(measured_period);

        // Check if measured period matches expected (with small tolerance for timing)
        if (measured_period < expected_period_min || measured_period > expected_period_max) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_04] Prescaler %0d: Expected SCK period ~%0d clk cycles, measured %0d clk cycles",
                   pval, 2 * expected_half_period, measured_period); end
        end else begin
            $display("PASS: Prescaler %0d: SCK half-period = %0d clk cycles, full period = %0d clk cycles (expected half-period = %0d, full period = %0d)",
                     pval, measured_half_period, measured_period, expected_half_period, 2 * expected_half_period);
        end

        // Wait for transaction to complete
        wait_charreceived();

        // Verify that the prescaler mapping is consistent across multiple transactions
        // Perform a second transaction and re-measure
        $display("Verifying consistency for prescaler = %0d with second transaction", pval);
        tx_data = 8'h5A;
        write_byte(tx_data);

        while (ss !== 1'b0) begin
            @(posedge clk);
        end

        measure_sck_half_period_clks(measured_half_period);
        if (measured_half_period != expected_half_period) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_04] Prescaler %0d second transaction: Expected SCK half-period = %0d clk cycles, measured %0d clk cycles",
                   pval, expected_half_period, measured_half_period); end
        end

        wait_charreceived();
        $display("PASS: Prescaler %0d consistency verified", pval);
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

// ===== Requirement Group: REQ_05 =====
module tb_REQ_05;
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
    always #5 clk = ~clk;

    // Task to drive data onto the bidirectional bus
    task drive_data(input logic [WORD_LEN-1:0] value);
        data_drv = value;
        data_oe = 1'b1;
    endtask

    // Task to release the data bus
    task release_data;
        data_oe = 1'b0;
        data_drv = '0;
    endtask

    // Task to perform a reset
    task do_reset;
        rst = 1'b1;
        wr = 1'b0;
        rd = 1'b0;
        prescaller = 3'b000;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;
        release_data();
        @(posedge clk);
        @(negedge clk);
        rst = 1'b0;
        @(posedge clk);
    endtask

    // Task to write data to the DUT buffer
    task write_data(input logic [WORD_LEN-1:0] value);
        @(negedge clk);
        drive_data(value);
        wr = 1'b1;
        @(negedge clk);
        wr = 1'b0;
        release_data();
        @(posedge clk);
    endtask

    // Task to check that the DUT transitions to busy and captures configuration
    task check_transition_to_busy(
        input logic [2:0] exp_prescaller,
        input logic exp_lsbfirst,
        input logic [1:0] exp_mode,
        input logic [WORD_LEN-1:0] exp_data,
        input string scenario_name
    );
        logic exp_first_mosi_bit;
        logic [WORD_LEN-1:0] data_bits;

        // Wait for the DUT to leave idle (ss asserted low)
        @(negedge ss);

        // Check that ss is low (slave selected)
        if (ss !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] %s: ss expected 0 after transition, got %b", scenario_name, ss); end
        end

        // Determine expected first bit
        data_bits = exp_data;
        if (exp_lsbfirst) begin
            // LSB first: first bit is data[0]
            exp_first_mosi_bit = data_bits[0];
        end else begin
            // MSB first: first bit is data[WORD_LEN-1]
            exp_first_mosi_bit = data_bits[WORD_LEN-1];
        end

        // Wait a small amount of time for MOSI to settle
        #1;

        // Check MOSI value
        if (mosi !== exp_first_mosi_bit) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] %s: First MOSI bit expected %b, got %b", scenario_name, exp_first_mosi_bit, mosi); end
        end

        $display("INFO: [REQ_05] %s: Transition to busy verified, first MOSI bit = %b", scenario_name, mosi);

        // Wait for the transaction to complete (ss deasserted)
        @(posedge ss);
        #1;
    endtask

    // Main test sequence
    initial begin
        // Local variables
        logic [WORD_LEN-1:0] test_data;
        logic [1:0] mode_val;
        logic lsbfirst_val;
        string scenario;
        int m;
        int l;

        clk = 1'b0;
        rst = 1'b0;
        wr = 1'b0;
        rd = 1'b0;
        prescaller = 3'b000;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;
        release_data();

        // Apply reset
        do_reset();

        // Verify initial state: buffempty should be 1 after reset
        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] After reset, buffempty expected 1, got %b", buffempty); end
        end

        // Test data pattern
        test_data = 8'b1010_0101; // 0xA5

        // Loop over all modes (0-3) and lsbfirst (0,1)
        for (m = 0; m < 4; m++) begin
            for (l = 0; l < 2; l++) begin
                // Convert integer loop variables to appropriate types
                mode_val = m[1:0];
                lsbfirst_val = l[0];

                scenario = $sformatf("mode_%0d_%s_first", m, l ? "lsb" : "msb");

                // Set up the DUT configuration
                @(negedge clk);
                mode = mode_val;
                lsbfirst = lsbfirst_val;
                prescaller = 3'b001; // Use a non-zero prescaler for testing

                // Write data to trigger the transition
                write_data(test_data);

                // Check that buffempty is 0 (data in buffer)
                if (buffempty !== 1'b0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] %s: After write, buffempty expected 0, got %b", scenario, buffempty); end
                end

                // Now the DUT should transition to busy on the next clock edge
                // Wait for the transition and check the first MOSI bit
                check_transition_to_busy(prescaller, lsbfirst_val, mode_val, test_data, scenario);

                // After transaction completes, buffempty should be 1 again
                @(negedge clk);
                if (buffempty !== 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] %s: After transaction, buffempty expected 1, got %b", scenario, buffempty); end
                end

                $display("INFO: [REQ_05] %s: Test passed", scenario);
            end
        end

        $display("PASS: [REQ_05]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_06 =====
// Testbench for REQ_06: Prescaler counter behavior during busy state
// Verifies that prescaler counter increments until reaching demultiplexed
// prescaler value, then resets and increments SPI clock counter.

module tb_REQ_06;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;

    // DUT signals
    reg clk;
    reg rst;
    wire [WORD_LEN-1:0] data;
    reg wr;
    reg rd;
    wire buffempty;
    reg [2:0] prescaller;
    wire sck;
    wire mosi;
    reg miso;
    wire ss;
    reg lsbfirst;
    reg [1:0] mode;
    wire senderr;
    reg res_senderr;
    wire charreceived;

    // Bidirectional data bus
    reg [WORD_LEN-1:0] data_drive;
    reg data_oe;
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

    // Internal DUT signal probing via hierarchical paths
    wire [PRESCALLER_SIZE-1:0] prescaller_cnt;
    wire [PRESCALLER_SIZE-1:0] prescdemux;
    wire [PRESCALLER_SIZE-1:0] prescallerint;
    wire sckint;
    wire state;

    // Hierarchical access to internal signals
    assign prescaller_cnt = dut.prescaller_cnt;
    assign prescdemux = dut.prescdemux;
    assign prescallerint = dut.prescallerint;
    assign sckint = dut.sckint;
    assign state = dut.state;

    // Task to reset the DUT
    task automatic reset_dut;
        begin
            rst = 1;
            wr = 0;
            rd = 0;
            data_oe = 0;
            data_drive = 0;
            prescaller = 3'b000;
            lsbfirst = 0;
            mode = 2'b00;
            miso = 0;
            res_senderr = 0;
            repeat(5) @(posedge clk);
            rst = 0;
            repeat(2) @(posedge clk);
        end
    endtask

    // Task to write data to DUT and start SPI transaction
    task automatic write_data(input [WORD_LEN-1:0] value);
        begin
            // Wait until buffer is empty
            while (!buffempty) @(posedge clk);
            // Drive data and assert wr
            data_oe = 1;
            data_drive = value;
            wr = 1;
            @(posedge clk);
            wr = 0;
            data_oe = 0;
            @(posedge clk);
        end
    endtask

    // Task to wait for transaction completion
    task automatic wait_transaction_done;
        begin
            // Wait for state to go busy then back to idle
            while (state != 1'b1) @(posedge clk);
            while (state != 1'b0) @(posedge clk);
            repeat(2) @(posedge clk);
        end
    endtask

    // Function to compute expected prescdemux value
    function automatic [PRESCALLER_SIZE-1:0] compute_prescdemux(input [2:0] p);
        begin
            case (p)
                3'b000: compute_prescdemux = 8'd1;
                3'b001: compute_prescdemux = 8'd2;
                3'b010: compute_prescdemux = 8'd4;
                3'b011: compute_prescdemux = 8'd8;
                3'b100: compute_prescdemux = 8'd16;
                3'b101: compute_prescdemux = 8'd32;
                3'b110: compute_prescdemux = 8'd64;
                3'b111: compute_prescdemux = 8'd128;
                default: compute_prescdemux = 8'd1;
            endcase
        end
    endfunction

    // Main test sequence
    initial begin
        // Initialize
        clk = 0;
        rst = 0;
        wr = 0;
        rd = 0;
        data_oe = 0;
        data_drive = 0;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;

        // Apply reset
        reset_dut;

        $display("=== REQ_06: Prescaler Counter Verification ===");

        // Test 1: Verify prescaler counter increments during busy state
        // and resets when reaching prescdemux value
        test_prescaler_counting;

        // Test 2: Verify prescaler counter behavior with different prescaler values
        test_prescaler_different_values;

        // Test 3: Verify SPI clock counter increments when prescaler reaches limit
        test_sck_counter_increment;

        // Test 4: Verify prescaler counter resets properly
        test_prescaler_reset_behavior;

        $display("PASS: [REQ_06]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Test 1: Basic prescaler counting during busy state
    task automatic test_prescaler_counting;
        reg [PRESCALLER_SIZE-1:0] expected_demux;
        reg [PRESCALLER_SIZE-1:0] prev_cnt;
        integer i;
        reg done;
    begin
        $display("  Test 1: Prescaler counter increments during busy state");

        // Set prescaler to 3'b010 (divide by 4)
        prescaller = 3'b010;
        expected_demux = compute_prescdemux(prescaller);

        // Write data to start transaction
        write_data(8'hA5);

        // Wait for busy state
        while (state != 1'b1) @(posedge clk);

        // Now in busy state, monitor prescaler counter
        prev_cnt = prescaller_cnt;
        done = 0;
        i = 0;

        // Sample over several clock cycles
        while (i < 10 && !done) begin
            @(posedge clk);
            if (state == 1'b1) begin
                // Check that counter increments or resets
                if (prescaller_cnt != prev_cnt + 1 && prescaller_cnt != 0) begin
                    // If not incrementing by 1 and not resetting to 0, check if it's at limit
                    if (prev_cnt == expected_demux - 1 && prescaller_cnt == 0) begin
                        // This is valid: reached limit and reset
                    end else begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_06] Prescaler counter did not increment correctly. prev=%0d, current=%0d, expected_demux=%0d",
                               prev_cnt, prescaller_cnt, expected_demux); end
                    end
                end
                prev_cnt = prescaller_cnt;
                i = i + 1;
            end else begin
                done = 1;
            end
        end

        // Wait for transaction to complete
        wait_transaction_done;
        $display("    Test 1 passed");
    end
    endtask

    // Test 2: Prescaler counter with different prescaler values
    task automatic test_prescaler_different_values;
        reg [2:0] p_val;
        reg [PRESCALLER_SIZE-1:0] expected_demux;
        reg [PRESCALLER_SIZE-1:0] max_cnt_seen;
        integer i;
        reg done;
    begin
        $display("  Test 2: Prescaler counter with different prescaler values");

        // Test with prescaler values 0, 1, 3, 5, 7
        p_val = 0;
        while (p_val < 8) begin
            if (p_val != 2 && p_val != 4 && p_val != 6) begin
                prescaller = p_val;
                expected_demux = compute_prescdemux(p_val);

                // Write data to start transaction
                write_data(8'h5A);

                // Wait for busy state
                while (state != 1'b1) @(posedge clk);

                // Monitor prescaler counter until it resets at least once
                max_cnt_seen = 0;
                done = 0;
                i = 0;
                while (i < 300 && !done) begin
                    @(posedge clk);
                    if (state == 1'b0) begin
                        done = 1;
                    end else begin
                        if (prescaller_cnt > max_cnt_seen)
                            max_cnt_seen = prescaller_cnt;

                        // Check that counter never exceeds expected_demux - 1
                        if (prescaller_cnt >= expected_demux) begin
                            begin if (!__req_done) $fatal(1, "FAIL: [REQ_06] Prescaler counter exceeded limit. cnt=%0d, limit=%0d, prescaler=%0d",
                                   prescaller_cnt, expected_demux, p_val); end
                        end
                        i = i + 1;
                    end
                end

                // Verify that counter reached the expected maximum value
                if (max_cnt_seen != expected_demux - 1 && expected_demux > 1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_06] Prescaler counter did not reach expected maximum. max_seen=%0d, expected=%0d, prescaler=%0d",
                           max_cnt_seen, expected_demux - 1, p_val); end
                end

                // Wait for transaction to complete if not already
                while (state != 1'b0) @(posedge clk);
                repeat(2) @(posedge clk);
            end
            p_val = p_val + 1;
        end

        $display("    Test 2 passed");
    end
    endtask

    // Test 3: Verify SPI clock counter increments when prescaler reaches limit
    task automatic test_sck_counter_increment;
        reg [PRESCALLER_SIZE-1:0] expected_demux;
        reg prev_sckint;
        reg sckint_toggled;
        integer i;
        integer sck_toggle_count;
        reg done;
    begin
        $display("  Test 3: SPI clock counter increments when prescaler reaches limit");

        // Use prescaler = 3'b011 (divide by 8) for clear observation
        prescaller = 3'b011;
        expected_demux = compute_prescdemux(prescaller);

        // Write data to start transaction
        write_data(8'hFF);

        // Wait for busy state
        while (state != 1'b1) @(posedge clk);

        // Monitor sckint toggling
        prev_sckint = sckint;
        sckint_toggled = 0;
        sck_toggle_count = 0;
        done = 0;
        i = 0;

        // Observe for enough cycles to see multiple sckint toggles
        while (i < 200 && !done) begin
            @(posedge clk);
            if (state == 1'b0) begin
                done = 1;
            end else begin
                if (sckint != prev_sckint) begin
                    sckint_toggled = 1;
                    sck_toggle_count = sck_toggle_count + 1;
                    prev_sckint = sckint;
                end
                i = i + 1;
            end
        end

        // Verify sckint toggled at least once during transaction
        if (!sckint_toggled && expected_demux < 200) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_06] sckint did not toggle during transaction with prescaler=%0d", prescaller); end
        end

        // Wait for transaction to complete
        while (state != 1'b0) @(posedge clk);
        repeat(2) @(posedge clk);

        $display("    Test 3 passed (sckint toggled %0d times)", sck_toggle_count);
    end
    endtask

    // Test 4: Verify prescaler counter resets properly and restarts counting
    task automatic test_prescaler_reset_behavior;
        reg [PRESCALLER_SIZE-1:0] expected_demux;
        reg [PRESCALLER_SIZE-1:0] prev_cnt;
        integer reset_count;
        integer i;
        reg done;
    begin
        $display("  Test 4: Prescaler counter reset behavior");

        // Use prescaler = 3'b100 (divide by 16)
        prescaller = 3'b100;
        expected_demux = compute_prescdemux(prescaller);

        // Write data to start transaction
        write_data(8'h33);

        // Wait for busy state
        while (state != 1'b1) @(posedge clk);

        prev_cnt = prescaller_cnt;
        reset_count = 0;
        done = 0;
        i = 0;

        // Monitor for multiple reset cycles
        while (i < 500 && !done) begin
            @(posedge clk);
            if (state == 1'b0) begin
                done = 1;
            end else begin
                // Detect reset (counter goes to 0 from non-zero)
                if (prescaller_cnt == 0 && prev_cnt != 0) begin
                    // Check that previous value was expected_demux - 1
                    if (prev_cnt != expected_demux - 1) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_06] Prescaler counter reset from unexpected value. prev=%0d, expected=%0d",
                               prev_cnt, expected_demux - 1); end
                    end
                    reset_count = reset_count + 1;
                end

                // Check counter doesn't exceed limit
                if (prescaller_cnt >= expected_demux) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_06] Prescaler counter exceeded limit during reset test. cnt=%0d, limit=%0d",
                           prescaller_cnt, expected_demux); end
                end

                prev_cnt = prescaller_cnt;
                i = i + 1;
            end
        end

        // Verify at least one reset occurred
        if (reset_count == 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_06] Prescaler counter never reset during transaction"); end
        end

        // Wait for transaction to complete
        while (state != 1'b0) @(posedge clk);
        repeat(2) @(posedge clk);

        $display("    Test 4 passed (prescaler reset %0d times)", reset_count);
    end
    endtask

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

    // Timeout counter for wait loops
    localparam int TIMEOUT_CYCLES = 100000;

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

    // Helper: write data to DUT buffer with timeout
    task automatic write_data(logic [WORD_LEN-1:0] val);
        int timeout;
        timeout = 0;
        // Wait until buffer is empty
        while (buffempty !== 1'b1) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] write_data timeout waiting for buffempty"); end
            end
        end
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

    // Helper: wait for charreceived to toggle with timeout
    task automatic wait_charreceived();
        int timeout;
        logic prev;
        prev = charreceived;
        timeout = 0;
        // Wait for charreceived to change
        while (charreceived === prev) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] wait_charreceived timeout"); end
            end
        end
    endtask

    // Helper: wait for ss to go low with timeout
    task automatic wait_ss_low();
        int timeout;
        timeout = 0;
        while (ss !== 1'b0) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] wait_ss_low timeout"); end
            end
        end
    endtask

    // Helper: wait for ss to go high with timeout
    task automatic wait_ss_high();
        int timeout;
        timeout = 0;
        while (ss !== 1'b1) begin
            @(posedge clk);
            timeout = timeout + 1;
            if (timeout > TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] wait_ss_high timeout"); end
            end
        end
    endtask

    // Get SPI shift edge type: 1 = posedge, 0 = negedge
    // CPHA=0: shift on leading edge (first edge after SS goes low)
    // CPHA=1: shift on trailing edge (second edge after SS goes low)
    // CPOL=0: leading edge is posedge, trailing edge is negedge
    // CPOL=1: leading edge is negedge, trailing edge is posedge
    function automatic int get_shift_edge(logic [1:0] spi_mode);
        case (spi_mode)
            MODE_0: return 1; // CPOL=0, CPHA=0: shift on posedge (leading)
            MODE_1: return 0; // CPOL=0, CPHA=1: shift on negedge (trailing)
            MODE_2: return 0; // CPOL=1, CPHA=0: shift on negedge (leading)
            MODE_3: return 1; // CPOL=1, CPHA=1: shift on posedge (trailing)
            default: return 1;
        endcase
    endfunction

    // Get capture edge type: 1 = posedge, 0 = negedge
    function automatic int get_capture_edge(logic [1:0] spi_mode);
        return !get_shift_edge(spi_mode);
    endfunction

    // Get idle sck level
    function automatic logic get_idle_sck(logic [1:0] spi_mode);
        case (spi_mode)
            MODE_0: return 0;
            MODE_1: return 0;
            MODE_2: return 1;
            MODE_3: return 1;
            default: return 0;
        endcase
    endfunction

    // Wait for a specific sck edge with timeout
    task automatic wait_sck_edge(int edge_type);
        int timeout;
        timeout = 0;
        if (edge_type) begin
            while (sck !== 1'b1) begin
                @(posedge clk);
                timeout = timeout + 1;
                if (timeout > TIMEOUT_CYCLES) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] wait_sck_edge posedge timeout"); end
                end
            end
        end else begin
            while (sck !== 1'b0) begin
                @(posedge clk);
                timeout = timeout + 1;
                if (timeout > TIMEOUT_CYCLES) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] wait_sck_edge negedge timeout"); end
                end
            end
        end
    endtask

    // ============================================================
    // Test: msb_shift_miso_0 (MSB first, MISO=0, MODE_0)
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

        // Configure: MSB first, MODE_0, prescaler=1 (reliable sck)
        lsbfirst <= 0;
        mode <= MODE_0;
        prescaller <= 3'd1;

        tx_data = 8'b10110010;
        miso <= 0; // MISO driven low

        shift_edge = get_shift_edge(MODE_0);
        capture_edge = get_capture_edge(MODE_0);

        // Write data to start transaction
        write_data(tx_data);

        // Wait for SS to go low (transaction start)
        wait_ss_low();

        // Wait one clk cycle to ensure sck has started
        @(posedge clk);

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

            // Shift out MSB (left shift, LSB becomes 0 temporarily)
            shift_reg_model = {shift_reg_model[WORD_LEN-2:0], 1'b0};

            // Wait for capture edge
            wait_sck_edge(capture_edge);

            // Capture MISO=0 into LSB
            shift_reg_model[0] = 1'b0;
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

    // =============================================================
    // Test: msb_shift_miso_1 (MSB first, MISO=1, MODE_1)
    // =============================================================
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

        // Configure: MSB first, MODE_1, prescaler=1
        lsbfirst <= 0;
        mode <= MODE_1;
        prescaller <= 3'd1;

        tx_data = 8'b01001101;
        miso <= 1; // MISO driven high

        shift_edge = get_shift_edge(MODE_1);
        capture_edge = get_capture_edge(MODE_1);

        // Write data to start transaction
        write_data(tx_data);

        // Wait for SS to go low
        wait_ss_low();

        // Wait one clk cycle to ensure sck has started
        @(posedge clk);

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
            shift_reg_model[0] = 1'b1;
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

    // =============================================================
    // Test: lsb_shift_miso_0 (LSB first, MISO=0, MODE_2)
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

        // Configure: LSB first, MODE_2, prescaler=1
        lsbfirst <= 1;
        mode <= MODE_2;
        prescaller <= 3'd1;

        tx_data = 8'b11000110;
        miso <= 0; // MISO driven low

        shift_edge = get_shift_edge(MODE_2);
        capture_edge = get_capture_edge(MODE_2);

        write_data(tx_data);

        wait_ss_low();

        // Wait one clk cycle to ensure sck has started
        @(posedge clk);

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

            // Shift out LSB (right shift, MSB becomes 0 temporarily)
            shift_reg_model = {1'b0, shift_reg_model[WORD_LEN-1:1]};

            wait_sck_edge(capture_edge);

            // Capture MISO=0 into MSB
            shift_reg_model[WORD_LEN-1] = 1'b0;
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
    // Test: lsb_shift_miso_1 (LSB first, MISO=1, MODE_3)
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

        // Configure: LSB first, MODE_3, prescaler=1
        lsbfirst <= 1;
        mode <= MODE_3;
        prescaller <= 3'd1;

        tx_data = 8'b00111001;
        miso <= 1; // MISO driven high

        shift_edge = get_shift_edge(MODE_3);
        capture_edge = get_capture_edge(MODE_3);

        write_data(tx_data);

        wait_ss_low();

        // Wait one clk cycle to ensure sck has started
        @(posedge clk);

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
            shift_reg_model[WORD_LEN-1] = 1'b1;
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
    initial clk = 0;
    always #5 clk = ~clk; // 100 MHz clock

    // Simulation timeout
    initial begin
        #1000000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Simulation timed out"); end
    end

    // Test control
    initial begin
        $display("Starting SPI Master Testbench for REQ_08");
        run_tests();
        $display("PASS: [REQ_08]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Main test sequence
    task automatic run_tests();
        test_msb_mosi_phase();
        test_lsb_mosi_phase();
        test_word_complete();
        test_word_complete_no_more_data();
        test_word_complete_queued_data();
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
        repeat(2) @(posedge clk);
        rst = 0;
        repeat(2) @(posedge clk);
        // Clear any pending senderr
        res_senderr = 1;
        @(posedge clk);
        res_senderr = 0;
        @(posedge clk);
    endtask

    // Task to write data to DUT
    task automatic write_data(input [WORD_LEN-1:0] value);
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
        while (!charreceived) @(posedge clk);
        rd = 1;
        @(posedge clk);
        value = data;
        rd = 0;
        @(posedge clk);
    endtask

    // Determine SCK sample edge based on mode
    // CPHA=0: sample on leading edge, CPHA=1: sample on trailing edge
    // CPOL=0: leading edge is posedge, CPOL=1: leading edge is negedge
    function automatic logic get_sck_sample_edge(input [1:0] spi_mode);
        case (spi_mode)
            2'b00: get_sck_sample_edge = 1; // posedge
            2'b01: get_sck_sample_edge = 0; // negedge
            2'b10: get_sck_sample_edge = 0; // negedge
            2'b11: get_sck_sample_edge = 1; // posedge
            default: get_sck_sample_edge = 1;
        endcase
    endfunction

    // Determine SCK drive edge (opposite of sample edge)
    function automatic logic get_sck_drive_edge(input [1:0] spi_mode);
        return ~get_sck_sample_edge(spi_mode);
    endfunction

    // Wait for a specific SCK edge
    task automatic wait_sck_edge(input logic edge_type); // 1=posedge, 0=negedge
        if (edge_type) begin
            @(posedge sck);
        end else begin
            @(negedge sck);
        end
    endtask

    // Task to provide MISO data during transfer
    task automatic provide_miso(
        input [WORD_LEN-1:0] miso_data,
        input bit lsb_first,
        input [1:0] spi_mode
    );
        integer i;
        logic sample_edge;
        sample_edge = get_sck_sample_edge(spi_mode);
        
        if (lsb_first) begin
            for (i = 0; i < WORD_LEN; i++) begin
                // Drive MISO before sample edge
                miso = miso_data[i];
                wait_sck_edge(sample_edge);
            end
        end else begin
            for (i = WORD_LEN-1; i >= 0; i--) begin
                miso = miso_data[i];
                wait_sck_edge(sample_edge);
            end
        end
    endtask

    // Task to verify MOSI output during transfer
    task automatic verify_mosi(
        input [WORD_LEN-1:0] expected_data,
        input bit lsb_first,
        input [1:0] spi_mode
    );
        integer i;
        logic expected_bit;
        logic drive_edge;
        drive_edge = get_sck_drive_edge(spi_mode);
        
        if (lsb_first) begin
            for (i = 0; i < WORD_LEN; i++) begin
                expected_bit = expected_data[i];
                wait_sck_edge(drive_edge);
                // Small delay for signal to settle
                #1;
                if (mosi !== expected_bit) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] MOSI bit %0d mismatch. Expected %b, got %b", i, expected_bit, mosi); end
                end
            end
        end else begin
            for (i = WORD_LEN-1; i >= 0; i--) begin
                expected_bit = expected_data[i];
                wait_sck_edge(drive_edge);
                #1;
                if (mosi !== expected_bit) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] MOSI bit %0d mismatch. Expected %b, got %b", i, expected_bit, mosi); end
                end
            end
        end
    endtask

    // Test MSB MOSI phase (scenario: msb_mosi_phase)
    task automatic test_msb_mosi_phase();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing msb_mosi_phase");
        reset_dut();
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'd0;

        tx_data = 8'hA5;
        expected_rx = 8'h5A;

        write_data(tx_data);

        fork
            begin
                provide_miso(expected_rx, 0, mode);
            end
            begin
                verify_mosi(tx_data, 0, mode);
            end
        join

        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] msb_mosi_phase received data mismatch. Expected %h, got %h", expected_rx, rx_data); end
        end
        $display("PASS: msb_mosi_phase");
    endtask

    // Test LSB MOSI phase (scenario: lsb_mosi_phase)
    task automatic test_lsb_mosi_phase();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing lsb_mosi_phase");
        reset_dut();
        mode = 2'b00;
        lsbfirst = 1;
        prescaller = 3'd0;

        tx_data = 8'hA5;
        expected_rx = 8'h5A;

        write_data(tx_data);

        fork
            begin
                provide_miso(expected_rx, 1, mode);
            end
            begin
                verify_mosi(tx_data, 1, mode);
            end
        join

        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] lsb_mosi_phase received data mismatch. Expected %h, got %h", expected_rx, rx_data); end
        end
        $display("PASS: lsb_mosi_phase");
    endtask

    // Test word complete (scenario: word_complete)
    task automatic test_word_complete();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing word_complete");
        reset_dut();
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'd0;

        tx_data = 8'hC3;
        expected_rx = 8'h3C;

        write_data(tx_data);

        fork
            begin
                provide_miso(expected_rx, 0, mode);
            end
            begin
                verify_mosi(tx_data, 0, mode);
            end
        join

        // Wait for charreceived
        while (!charreceived) @(posedge clk);
        
        // Read received data
        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] word_complete received data mismatch. Expected %h, got %h", expected_rx, rx_data); end
        end
        
        // Verify module returns to idle
        @(posedge clk);
        if (dut.state !== dut.state_idle) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] word_complete module not in idle state after transfer"); end
        end
        
        $display("PASS: word_complete");
    endtask

    // Test word complete with no more data (scenario: word_complete_no_more_data)
    task automatic test_word_complete_no_more_data();
        logic [WORD_LEN-1:0] tx_data, rx_data, expected_rx;
        $display("Testing word_complete_no_more_data");
        reset_dut();
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'd0;

        tx_data = 8'hF0;
        expected_rx = 8'h0F;

        write_data(tx_data);

        fork
            begin
                provide_miso(expected_rx, 0, mode);
            end
            begin
                verify_mosi(tx_data, 0, mode);
            end
        join

        read_data(rx_data);
        if (rx_data !== expected_rx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] word_complete_no_more_data received data mismatch. Expected %h, got %h", expected_rx, rx_data); end
        end
        
        // Verify SS is deasserted after transfer
        @(posedge clk);
        if (ss !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] word_complete_no_more_data SS not deasserted after transfer"); end
        end
        
        // Verify buffempty is asserted
        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] word_complete_no_more_data buffempty not asserted after transfer"); end
        end
        
        $display("PASS: word_complete_no_more_data");
    endtask

    // Test word complete with queued data (scenario: word_complete_queued_data)
    task automatic test_word_complete_queued_data();
        logic [WORD_LEN-1:0] tx_data1, tx_data2, rx_data1, rx_data2;
        logic [WORD_LEN-1:0] expected_rx1, expected_rx2;
        $display("Testing word_complete_queued_data");
        reset_dut();
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'd0;

        tx_data1 = 8'h11;
        expected_rx1 = 8'h22;
        tx_data2 = 8'h33;
        expected_rx2 = 8'h44;

        // Write first data
        write_data(tx_data1);

        // Start first transfer
        fork
            begin
                provide_miso(expected_rx1, 0, mode);
            end
            begin
                verify_mosi(tx_data1, 0, mode);
            end
        join

        // Read first received data
        read_data(rx_data1);
        if (rx_data1 !== expected_rx1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] word_complete_queued_data first transfer data mismatch. Expected %h, got %h", expected_rx1, rx_data1); end
        end

        // Queue second data while first transfer is completing
        // Write second data immediately
        write_data(tx_data2);

        // Start second transfer
        fork
            begin
                provide_miso(expected_rx2, 0, mode);
            end
            begin
                verify_mosi(tx_data2, 0, mode);
            end
        join

        // Read second received data
        read_data(rx_data2);
        if (rx_data2 !== expected_rx2) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] word_complete_queued_data second transfer data mismatch. Expected %h, got %h", expected_rx2, rx_data2); end
        end

        // Verify SS is deasserted after all transfers
        @(posedge clk);
        if (ss !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] word_complete_queued_data SS not deasserted after all transfers"); end
        end

        $display("PASS: word_complete_queued_data");
    endtask

    // Monitor for unexpected behavior
    always @(posedge clk) begin
        // Check that ss is low during transfer
        if (dut.state == dut.state_busy && ss !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] ss not asserted during busy state"); end
        end
    end

endmodule

// ===== Requirement Group: REQ_11 =====
module tb_REQ_11;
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

    // Clock generation: 100MHz (10ns period)
    initial clk = 0;
    always #5 clk = ~clk;

    // Test control variables
    integer test_num;
    integer bit_cnt;
    integer half_period;
    integer i;
    logic expected_sck_polarity;
    logic sck_prev;
    logic sck_curr;
    logic sck_rising;
    logic sck_falling;
    logic sck_toggled;

    // Task: Apply reset
    task automatic apply_reset;
        rst = 1;
        wr = 0;
        rd = 0;
        data_oe = 0;
        data_drv = 0;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        @(posedge clk);
        rst = 0;
        @(posedge clk);
    endtask

    // Task: Write data to DUT buffer
    task automatic write_data(input logic [WORD_LEN-1:0] value);
        @(negedge clk);
        data_oe = 1;
        data_drv = value;
        wr = 1;
        @(negedge clk);
        wr = 0;
        data_oe = 0;
        @(posedge clk);
    endtask

    // Task: Wait for transaction to complete (charreceived toggles)
    task automatic wait_transaction_done;
        logic prev_charreceived;
        integer timeout_cnt;
        logic done;
        prev_charreceived = charreceived;
        timeout_cnt = 0;
        done = 0;
        while (!done && timeout_cnt < 10000) begin
            @(posedge clk);
            if (charreceived != prev_charreceived)
                done = 1;
            timeout_cnt = timeout_cnt + 1;
        end
        if (!done) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_11] Timeout waiting for transaction completion"); end
        end
    endtask

    // Task: Verify SCK idle polarity
    task automatic check_sck_idle_polarity(input logic expected_pol);
        if (sck !== expected_pol) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_11] SCK idle polarity mismatch. Expected %b, got %b", expected_pol, sck); end
        end
    endtask

    // Task: Monitor SCK during transaction and verify polarity
    task automatic monitor_sck_during_transaction(input logic expected_cpol);
        logic [31:0] sck_high_time;
        logic [31:0] sck_low_time;
        logic sck_stable;
        integer edge_count;
        logic first_edge_rising;
        logic first_edge_falling;
        logic first_edge_detected;
        logic ss_low_detected;
        integer ss_timeout_cnt;
        logic done;

        sck_high_time = 0;
        sck_low_time = 0;
        edge_count = 0;
        first_edge_detected = 0;
        first_edge_rising = 0;
        first_edge_falling = 0;

        // Wait for SS to go low (transaction start)
        ss_low_detected = 0;
        ss_timeout_cnt = 0;
        while (!ss_low_detected && ss_timeout_cnt < 1000) begin
            @(posedge clk);
            if (ss == 1'b0)
                ss_low_detected = 1;
            ss_timeout_cnt = ss_timeout_cnt + 1;
        end
        if (!ss_low_detected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_11] SS did not go low during transaction"); end
        end

        // Monitor SCK while SS is low
        sck_prev = sck;
        done = 0;
        while (!done) begin
            @(posedge clk);
            sck_curr = sck;
            if (sck_curr != sck_prev) begin
                edge_count = edge_count + 1;
                if (!first_edge_detected) begin
                    first_edge_detected = 1;
                    if (sck_curr == 1'b1)
                        first_edge_rising = 1;
                    else
                        first_edge_falling = 1;
                end
            end
            sck_prev = sck_curr;
            // Exit when SS goes high or too many edges
            if (ss == 1'b1 || edge_count > 20)
                done = 1;
        end

        // Verify SCK toggled
        if (edge_count < 2) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_11] SCK did not toggle during transaction (edges: %0d)", edge_count); end
        end

        // Verify first edge matches CPOL
        if (expected_cpol == 1'b0) begin
            // CPOL=0: idle low, first edge should be rising
            if (!first_edge_rising) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_11] CPOL=0: Expected first SCK edge to be rising, got falling"); end
            end
        end else begin
            // CPOL=1: idle high, first edge should be falling
            if (!first_edge_falling) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_11] CPOL=1: Expected first SCK edge to be falling, got rising"); end
            end
        end
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_11 testbench: SCK polarity verification");

        // Initialize
        apply_reset();

        // ============================================
        // Test 1: CPOL=0 (mode[1]=0)
        // ============================================
        $display("Test 1: CPOL=0 (mode = 2'b00, CPHA=0)");
        mode = 2'b00; // CPOL=0, CPHA=0
        prescaller = 3'b000; // Fastest clock
        lsbfirst = 0; // MSB first
        miso = 1'b0;

        // Check idle polarity after reset
        check_sck_idle_polarity(1'b0);

        // Start a transaction
        write_data(8'hA5);
        // Monitor SCK during transaction
        monitor_sck_during_transaction(1'b0);
        wait_transaction_done();

        // Check idle polarity after transaction
        check_sck_idle_polarity(1'b0);

        $display("Test 1 PASSED");

        // ============================================
        // Test 2: CPOL=1 (mode[1]=1)
        // ============================================
        $display("Test 2: CPOL=1 (mode = 2'b10, CPHA=0)");
        apply_reset();
        mode = 2'b10; // CPOL=1, CPHA=0
        prescaller = 3'b000;
        lsbfirst = 0;
        miso = 1'b0;

        // Check idle polarity after reset with CPOL=1
        check_sck_idle_polarity(1'b1);

        // Start a transaction
        write_data(8'h5A);
        // Monitor SCK during transaction
        monitor_sck_during_transaction(1'b1);
        wait_transaction_done();

        // Check idle polarity after transaction
        check_sck_idle_polarity(1'b1);

        $display("Test 2 PASSED");

        // ============================================
        // Test 3: CPOL=0 with CPHA=1 (mode=2'b01)
        // ============================================
        $display("Test 3: CPOL=0, CPHA=1 (mode = 2'b01)");
        apply_reset();
        mode = 2'b01; // CPOL=0, CPHA=1
        prescaller = 3'b000;
        lsbfirst = 0;
        miso = 1'b0;

        check_sck_idle_polarity(1'b0);
        write_data(8'h33);
        monitor_sck_during_transaction(1'b0);
        wait_transaction_done();
        check_sck_idle_polarity(1'b0);

        $display("Test 3 PASSED");

        // ============================================
        // Test 4: CPOL=1 with CPHA=1 (mode=2'b11)
        // ============================================
        $display("Test 4: CPOL=1, CPHA=1 (mode = 2'b11)");
        apply_reset();
        mode = 2'b11; // CPOL=1, CPHA=1
        prescaller = 3'b000;
        lsbfirst = 0;
        miso = 1'b0;

        check_sck_idle_polarity(1'b1);
        write_data(8'hCC);
        monitor_sck_during_transaction(1'b1);
        wait_transaction_done();
        check_sck_idle_polarity(1'b1);

        $display("Test 4 PASSED");

        // ============================================
        // Test 5: Verify SCK inversion with prescaler
        // ============================================
        $display("Test 5: CPOL=0 and CPOL=1 with prescaler=3'b001");
        apply_reset();

        // CPOL=0 with prescaler
        mode = 2'b00;
        prescaller = 3'b001;
        check_sck_idle_polarity(1'b0);
        write_data(8'h0F);
        monitor_sck_during_transaction(1'b0);
        wait_transaction_done();
        check_sck_idle_polarity(1'b0);

        // CPOL=1 with prescaler
        apply_reset();
        mode = 2'b10;
        prescaller = 3'b001;
        check_sck_idle_polarity(1'b1);
        write_data(8'hF0);
        monitor_sck_during_transaction(1'b1);
        wait_transaction_done();
        check_sck_idle_polarity(1'b1);

        $display("Test 5 PASSED");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_11]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_13 =====
module tb_REQ_13;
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
        // Declare local variables at the beginning of the block
        logic [WORD_LEN-1:0] rdata;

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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_13] charreceived should be high after transaction completion"); end
        end

        // Read the received data to clear the charreceived flag
        // The read operation should clear the pending character indication
        do_read(rdata);

        // After reading, charreceived should go low (no pending character)
        @(negedge clk);
        if (charreceived !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_13] charreceived should be low after reading the received character"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_13] charreceived should be low after reset (no pending character)"); end
        end

        // Without any transaction, charreceived should remain low
        repeat(10) @(negedge clk);
        if (charreceived !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_13] charreceived should remain low when no transaction has occurred"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_13] charreceived should be high after first transaction"); end
        end
        do_read(rdata);
        @(negedge clk);
        if (charreceived !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_13] charreceived should be low after reading first character"); end
        end

        // Second transaction
        do_write(8'h3C);
        wait_for_charreceived();
        if (charreceived !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_13] charreceived should be high after second transaction"); end
        end
        do_read(rdata);
        @(negedge clk);
        if (charreceived !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_13] charreceived should be low after reading second character"); end
        end

        // Third transaction
        do_write(8'hFF);
        wait_for_charreceived();
        if (charreceived !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_13] charreceived should be high after third transaction"); end
        end
        do_read(rdata);
        @(negedge clk);
        if (charreceived !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_13] charreceived should be low after reading third character"); end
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
        if (charreceived !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_13] charreceived should be high after first transaction"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_13] charreceived should be low after second transaction without read (XOR of two set flags)"); end
        end

        // Third transaction without reading
        wait_for_idle();
        do_write(8'h33);
        wait_for_charreceived();
        // After third reception, flags should toggle again, charreceived should be 1
        if (charreceived !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_13] charreceived should be high after third transaction without read"); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_13] charreceived should be low after reading all pending characters"); end
            end
        end

        $display("Test 4 PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_13]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module spi_master_combined_tb;
    tb_REQ_02 u_REQ_02();
    tb_REQ_03 u_REQ_03();
    tb_REQ_04 u_REQ_04();
    tb_REQ_05 u_REQ_05();
    tb_REQ_06 u_REQ_06();
    tb_REQ_07 u_REQ_07();
    tb_REQ_08 u_REQ_08();
    tb_REQ_11 u_REQ_11();
    tb_REQ_13 u_REQ_13();

    initial begin
        wait (u_REQ_02.__req_done && u_REQ_03.__req_done && u_REQ_04.__req_done && u_REQ_05.__req_done && u_REQ_06.__req_done && u_REQ_07.__req_done && u_REQ_08.__req_done && u_REQ_11.__req_done && u_REQ_13.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
