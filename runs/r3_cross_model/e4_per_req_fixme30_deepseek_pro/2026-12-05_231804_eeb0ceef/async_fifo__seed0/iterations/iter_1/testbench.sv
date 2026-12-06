`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
// Testbench for REQ_RESET requirement
// Verifies active-low reset behavior for write and read domains
module tb_REQ_RESET;
    reg __req_done = 1'b0;

    // DUT parameters
    parameter W = 8;
    parameter DP = 4;
    parameter WR_FAST = 1;
    parameter RD_FAST = 1;
    parameter FULL_DP = DP;
    parameter EMPTY_DP = 0;
    parameter AW = 2;  // DP=4 => AW=2

    // Testbench signals
    reg             wr_clk;
    reg             wr_reset_n;
    reg             wr_en;
    reg  [W-1:0]    wr_data;
    wire            full;
    wire            afull;
    reg             rd_clk;
    reg             rd_reset_n;
    reg             rd_en;
    wire            empty;
    wire            aempty;
    wire [W-1:0]    rd_data;

    // Clock generation
    always #5 wr_clk = ~wr_clk;   // 100 MHz write clock
    always #7 rd_clk = ~rd_clk;   // ~71.4 MHz read clock (asymmetric for async testing)

    // DUT instantiation
    async_fifo #(
        .W(W),
        .DP(DP),
        .WR_FAST(WR_FAST),
        .RD_FAST(RD_FAST),
        .FULL_DP(FULL_DP),
        .EMPTY_DP(EMPTY_DP)
    ) dut (
        .wr_clk(wr_clk),
        .wr_reset_n(wr_reset_n),
        .wr_en(wr_en),
        .wr_data(wr_data),
        .full(full),
        .afull(afull),
        .rd_clk(rd_clk),
        .rd_reset_n(rd_reset_n),
        .rd_en(rd_en),
        .empty(empty),
        .aempty(aempty),
        .rd_data(rd_data)
    );

    // Task: Apply global reset to both domains and wait for stabilization
    task automatic apply_global_reset();
        begin
            wr_clk = 0;
            rd_clk = 0;
            wr_reset_n = 0;
            rd_reset_n = 0;
            wr_en = 0;
            rd_en = 0;
            wr_data = 8'h00;

            // Hold both domains in reset for several cycles
            repeat(10) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end

            // Release both resets simultaneously away from clock edges
            @(negedge wr_clk);
            @(negedge rd_clk);
            wr_reset_n = 1;
            rd_reset_n = 1;

            // Wait for reset propagation and synchronization to settle
            repeat(20) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end
        end
    endtask

    // Task: Apply write reset and check write domain outputs
    task automatic check_write_reset();
        integer i;
        begin
            $display("[REQ_RESET] Testing write reset behavior...");

            // Start from a known state: global reset first
            apply_global_reset();

            // Verify post-global-reset state
            if (full !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] full should be 0 after global reset, got %b", full); end
            end
            if (afull !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] afull should be 0 after global reset, got %b", afull); end
            end
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty should be 1 after global reset, got %b", empty); end
            end
            if (aempty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] aempty should be 1 after global reset, got %b", aempty); end
            end

            // Now apply write-only reset while read domain stays active
            @(negedge wr_clk);
            wr_reset_n = 0;

            // Hold write domain in reset for several cycles
            repeat(5) @(posedge wr_clk);

            // During write reset, full and afull should be 0
            if (full !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] full should be 0 during write reset, got %b", full); end
            end
            if (afull !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] afull should be 0 during write reset, got %b", afull); end
            end

            // Try to write during reset - should be ignored
            wr_en = 1;
            wr_data = 8'hAA;
            @(posedge wr_clk);
            @(negedge wr_clk);
            wr_en = 0;

            // Release write reset away from clock edge
            @(negedge wr_clk);
            wr_reset_n = 1;

            // Wait for reset propagation and synchronization
            repeat(20) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end

            // After write reset release, full should still be 0
            if (full !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] full should be 0 after write reset release, got %b", full); end
            end
            if (afull !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] afull should be 0 after write reset release, got %b", afull); end
            end

            $display("[REQ_RESET] Write reset test passed");
        end
    endtask

    // Task: Apply read reset and check read domain outputs
    task automatic check_read_reset();
        integer i;
        begin
            $display("[REQ_RESET] Testing read reset behavior...");

            // Start from a known state: global reset first
            apply_global_reset();

            // Verify post-global-reset state
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty should be 1 after global reset, got %b", empty); end
            end
            if (aempty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] aempty should be 1 after global reset, got %b", aempty); end
            end

            // Now apply read-only reset while write domain stays active
            @(negedge rd_clk);
            rd_reset_n = 0;

            // Hold read domain in reset for several cycles
            repeat(5) @(posedge rd_clk);

            // During read reset, empty and aempty should be 1
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty should be 1 during read reset, got %b", empty); end
            end
            if (aempty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] aempty should be 1 during read reset, got %b", aempty); end
            end

            // Try to read during reset - should be ignored
            rd_en = 1;
            @(posedge rd_clk);
            @(negedge rd_clk);
            rd_en = 0;

            // Release read reset away from clock edge
            @(negedge rd_clk);
            rd_reset_n = 1;

            // Wait for reset propagation and synchronization
            repeat(20) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end

            // After read reset release, empty should still be 1
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty should be 1 after read reset release, got %b", empty); end
            end
            if (aempty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] aempty should be 1 after read reset release, got %b", aempty); end
            end

            $display("[REQ_RESET] Read reset test passed");
        end
    endtask

    // Task: Test both domains reset simultaneously, then released
    task automatic check_both_reset_release();
        integer i;
        reg [W-1:0] test_data;
        begin
            $display("[REQ_RESET] Testing both domains reset and release...");

            // Apply global reset
            apply_global_reset();

            // Check outputs after global reset
            if (full !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] full should be 0 after both reset release, got %b", full); end
            end
            if (afull !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] afull should be 0 after both reset release, got %b", afull); end
            end
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty should be 1 after both reset release, got %b", empty); end
            end
            if (aempty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] aempty should be 1 after both reset release, got %b", aempty); end
            end

            // Verify FIFO is functional after reset by writing and reading
            // Write one data item
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = 8'h5A;
            @(posedge wr_clk);
            @(negedge wr_clk);
            wr_en = 0;

            // Wait for synchronization
            repeat(15) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end

            // Check that FIFO is not empty
            if (empty !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty should be 0 after write following reset, got %b", empty); end
            end

            // Read the data back
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            @(negedge rd_clk);
            rd_en = 0;

            // Wait for read data to settle
            repeat(5) @(posedge rd_clk);

            // Check read data
            if (rd_data !== 8'h5A) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] read data mismatch after reset: expected 0x5A, got 0x%02X", rd_data); end
            end

            // Check FIFO is empty again
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty should be 1 after read following reset, got %b", empty); end
            end

            $display("[REQ_RESET] Both reset release test passed");
        end
    endtask

    // Task: Test write pointer reset while read domain active
    task automatic check_write_ptr_reset();
        integer i;
        reg [W-1:0] test_data;
        begin
            $display("[REQ_RESET] Testing write pointer reset with read domain active...");

            // Start with global reset to initialize both domains
            apply_global_reset();

            // Write two data items
            for (i = 0; i < 2; i = i + 1) begin
                @(negedge wr_clk);
                wr_en = 1;
                wr_data = 8'h10 + i;
                @(posedge wr_clk);
                @(negedge wr_clk);
                wr_en = 0;
                repeat(2) @(posedge wr_clk);
            end

            // Wait for synchronization
            repeat(15) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end

            // Verify not empty
            if (empty !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty should be 0 after writes, got %b", empty); end
            end

            // Now reset only write domain
            @(negedge wr_clk);
            wr_reset_n = 0;
            repeat(5) @(posedge wr_clk);

            // During write reset, full should be 0
            if (full !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] full should be 0 during write-only reset, got %b", full); end
            end

            // Release write reset
            @(negedge wr_clk);
            wr_reset_n = 1;

            // Wait for synchronization
            repeat(20) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end

            // After write reset, the write pointer is reset to 0
            // The read domain still has its pointer, so FIFO state depends on implementation
            // Drain the FIFO by reading until empty
            while (empty !== 1'b1) begin
                @(negedge rd_clk);
                rd_en = 1;
                @(posedge rd_clk);
                @(negedge rd_clk);
                rd_en = 0;
                repeat(2) @(posedge rd_clk);
            end

            // Now write fresh data and verify it can be read correctly
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = 8'h99;
            @(posedge wr_clk);
            @(negedge wr_clk);
            wr_en = 0;

            repeat(15) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end

            if (empty !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty should be 0 after write following write reset, got %b", empty); end
            end

            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            @(negedge rd_clk);
            rd_en = 0;

            repeat(5) @(posedge rd_clk);

            if (rd_data !== 8'h99) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] read data mismatch after write reset: expected 0x99, got 0x%02X", rd_data); end
            end

            $display("[REQ_RESET] Write pointer reset test passed");
        end
    endtask

    // Task: Test read pointer reset while write domain active
    task automatic check_read_ptr_reset();
        integer i;
        reg [W-1:0] test_data;
        begin
            $display("[REQ_RESET] Testing read pointer reset with write domain active...");

            // Start with global reset to initialize both domains
            apply_global_reset();

            // Write two data items
            for (i = 0; i < 2; i = i + 1) begin
                @(negedge wr_clk);
                wr_en = 1;
                wr_data = 8'h20 + i;
                @(posedge wr_clk);
                @(negedge wr_clk);
                wr_en = 0;
                repeat(2) @(posedge wr_clk);
            end

            // Wait for synchronization
            repeat(15) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end

            // Read one item to advance read pointer
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            @(negedge rd_clk);
            rd_en = 0;
            repeat(5) @(posedge rd_clk);

            // Now reset only read domain
            @(negedge rd_clk);
            rd_reset_n = 0;
            repeat(5) @(posedge rd_clk);

            // During read reset, empty should be 1
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty should be 1 during read-only reset, got %b", empty); end
            end

            // Release read reset
            @(negedge rd_clk);
            rd_reset_n = 1;

            // Wait for synchronization
            repeat(20) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end

            // After read reset, the read pointer is reset to 0
            // Drain the FIFO by reading until empty
            while (empty !== 1'b1) begin
                @(negedge rd_clk);
                rd_en = 1;
                @(posedge rd_clk);
                @(negedge rd_clk);
                rd_en = 0;
                repeat(2) @(posedge rd_clk);
            end

            // Now write fresh data and verify it can be read correctly
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = 8'hDD;
            @(posedge wr_clk);
            @(negedge wr_clk);
            wr_en = 0;

            repeat(15) begin
                @(posedge wr_clk);
                @(posedge rd_clk);
            end

            if (empty !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty should be 0 after write following read reset, got %b", empty); end
            end

            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            @(negedge rd_clk);
            rd_en = 0;

            repeat(5) @(posedge rd_clk);

            if (rd_data !== 8'hDD) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] read data mismatch after read reset: expected 0xDD, got 0x%02X", rd_data); end
            end

            $display("[REQ_RESET] Read pointer reset test passed");
        end
    endtask

    // Main test sequence
    initial begin
        $display("========================================");
        $display("Starting REQ_RESET testbench");
        $display("========================================");

        // Initialize signals
        wr_clk = 0;
        rd_clk = 0;
        wr_reset_n = 1;
        rd_reset_n = 1;
        wr_en = 0;
        rd_en = 0;
        wr_data = 8'h00;

        // Run all reset tests
        check_write_reset();
        check_read_reset();
        check_both_reset_release();
        check_write_ptr_reset();
        check_read_ptr_reset();

        $display("========================================");
        $display("PASS: [REQ_RESET]");
        $display("ALL TESTS PASSED");
        $display("========================================");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WRITE =====
// Testbench for REQ_WRITE: Verifies write operations in async_fifo
// Covers: write_zero, write_nonzero, write_disabled, write_last_address

module tb_REQ_WRITE;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = 2;  // DP=4 => AW=2

    // Testbench signals
    reg             wr_clk;
    reg             wr_reset_n;
    reg             wr_en;
    reg  [W-1:0]    wr_data;
    wire            full;
    wire            afull;
    reg             rd_clk;
    reg             rd_reset_n;
    reg             rd_en;
    wire            empty;
    wire            aempty;
    wire [W-1:0]    rd_data;

    // Expected state tracking
    reg [W-1:0]     expected_mem [0:DP-1];
    reg [AW:0]      expected_wr_ptr;  // extra bit for full detection
    reg [AW:0]      expected_rd_ptr;
    reg [W-1:0]     expected_rd_data;  // module-level for cross-task access
    integer         i;

    // DUT instantiation
    async_fifo #(
        .W(W),
        .DP(DP),
        .WR_FAST(WR_FAST),
        .RD_FAST(RD_FAST),
        .FULL_DP(FULL_DP),
        .EMPTY_DP(EMPTY_DP)
    ) dut (
        .wr_clk(wr_clk),
        .wr_reset_n(wr_reset_n),
        .wr_en(wr_en),
        .wr_data(wr_data),
        .full(full),
        .afull(afull),
        .rd_clk(rd_clk),
        .rd_reset_n(rd_reset_n),
        .rd_en(rd_en),
        .empty(empty),
        .aempty(aempty),
        .rd_data(rd_data)
    );

    // Clock generation
    always #5 wr_clk = ~wr_clk;   // 100 MHz write clock
    always #7 rd_clk = ~rd_clk;   // ~71.4 MHz read clock (asymmetric for async testing)

    // Task: Initialize all state
    task automatic init_state;
        begin
            wr_clk = 0;
            rd_clk = 0;
            wr_reset_n = 0;
            rd_reset_n = 0;
            wr_en = 0;
            rd_en = 0;
            wr_data = 0;
            expected_wr_ptr = 0;
            expected_rd_ptr = 0;
            expected_rd_data = 0;
            for (i = 0; i < DP; i = i + 1) begin
                expected_mem[i] = 0;
            end
            // Apply reset
            repeat(5) @(posedge wr_clk);
            repeat(5) @(posedge rd_clk);
            wr_reset_n = 1;
            rd_reset_n = 1;
            repeat(2) @(posedge wr_clk);
            repeat(2) @(posedge rd_clk);
        end
    endtask

    // Task: Perform a write operation and update expected state
    task automatic do_write(input [W-1:0] data);
        begin
            @(negedge wr_clk);  // Drive away from sampling edge
            wr_en = 1;
            wr_data = data;
            @(negedge wr_clk);
            wr_en = 0;
            // Update expected state
            expected_mem[expected_wr_ptr[AW-1:0]] = data;
            expected_wr_ptr = expected_wr_ptr + 1;
        end
    endtask

    // Task: Perform a read operation and update expected state
    task automatic do_read;
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(negedge rd_clk);
            rd_en = 0;
            expected_rd_data = expected_mem[expected_rd_ptr[AW-1:0]];
            expected_rd_ptr = expected_rd_ptr + 1;
        end
    endtask

    // Task: Check that DUT outputs match expected state
    task automatic check_state(input string test_name);
        reg [AW:0] wr_cnt;
        reg [AW:0] rd_cnt;
        reg        expected_full;
        reg        expected_empty;
        reg        expected_afull;
        reg        expected_aempty;
        begin
            // Wait for synchronization to settle
            repeat(10) @(posedge wr_clk);
            repeat(10) @(posedge rd_clk);

            // Calculate expected full/empty based on expected pointers
            wr_cnt = expected_wr_ptr - expected_rd_ptr;
            rd_cnt = expected_wr_ptr - expected_rd_ptr;

            expected_full = (wr_cnt >= DP) ? 1'b1 : 1'b0;
            expected_empty = (rd_cnt == 0) ? 1'b1 : 1'b0;
            expected_afull = (wr_cnt >= (DP - 1)) ? 1'b1 : 1'b0;
            expected_aempty = (rd_cnt <= 1) ? 1'b1 : 1'b0;

            // Check full/empty/afull/aempty
            if (full !== expected_full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] %s: full mismatch. Expected %b, got %b",
                       test_name, expected_full, full); end
            end
            if (empty !== expected_empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] %s: empty mismatch. Expected %b, got %b",
                       test_name, expected_empty, empty); end
            end
            if (afull !== expected_afull) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] %s: afull mismatch. Expected %b, got %b",
                       test_name, expected_afull, afull); end
            end
            if (aempty !== expected_aempty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] %s: aempty mismatch. Expected %b, got %b",
                       test_name, expected_aempty, aempty); end
            end
        end
    endtask

    // Task: Verify read data matches expected value
    task automatic verify_read_data(input string test_name);
        begin
            repeat(5) @(posedge rd_clk);  // Wait for read data to settle
            if (rd_data !== expected_rd_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] %s: rd_data mismatch. Expected %h, got %h",
                       test_name, expected_rd_data, rd_data); end
            end
        end
    endtask

    // Task: Reset and verify empty state
    task automatic verify_reset;
        begin
            wr_reset_n = 0;
            rd_reset_n = 0;
            repeat(5) @(posedge wr_clk);
            repeat(5) @(posedge rd_clk);
            wr_reset_n = 1;
            rd_reset_n = 1;
            repeat(10) @(posedge wr_clk);
            repeat(10) @(posedge rd_clk);
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] After reset, empty should be 1, got %b", empty); end
            end
            if (full !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] After reset, full should be 0, got %b", full); end
            end
            expected_wr_ptr = 0;
            expected_rd_ptr = 0;
            expected_rd_data = 0;
            for (i = 0; i < DP; i = i + 1) begin
                expected_mem[i] = 0;
            end
        end
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_WRITE tests...");

        // Initialize
        init_state();
        verify_reset();

        // Test 1: write_zero
        $display("Test 1: write_zero");
        do_write(8'h00);
        check_state("write_zero");
        do_read();
        verify_read_data("write_zero");

        // Test 2: write_nonzero
        $display("Test 2: write_nonzero");
        do_write(8'hA5);
        check_state("write_nonzero");
        do_read();
        verify_read_data("write_nonzero");

        // Test 3: write_disabled
        $display("Test 3: write_disabled");
        // Record current expected state before disabled write attempt
        // Attempt write with wr_en=0
        @(negedge wr_clk);
        wr_en = 0;
        wr_data = 8'hFF;
        @(negedge wr_clk);
        // State should not change - check that pointers haven't advanced
        check_state("write_disabled");
        // Verify that the data at the current write pointer was not overwritten
        // by reading the next entry (which should be whatever was there before)
        do_read();
        verify_read_data("write_disabled");

        // Test 4: write_last_address
        $display("Test 4: write_last_address");
        // Fill FIFO to last address (DP-1 = 3)
        // We already have 0 entries (both written entries were read back)
        // Write 4 entries to fill to DP=4
        do_write(8'h11);
        do_write(8'h22);
        do_write(8'h33);
        do_write(8'h44);
        check_state("write_last_address");

        // Verify full condition
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] write_last_address: FIFO should be full, got full=%b", full); end
        end

        // Test 5: Write when full (should be ignored)
        $display("Test 5: write_when_full");
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 8'hFF;
        @(negedge wr_clk);
        wr_en = 0;
        // State should not change (write pointer should not advance)
        // Check that full remains and data not corrupted
        repeat(10) @(posedge wr_clk);
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] write_when_full: full should remain 1, got %b", full); end
        end
        // Read back all entries to verify they weren't corrupted
        for (i = 0; i < DP; i = i + 1) begin
            do_read();
            verify_read_data("write_when_full");
        end

        // Test 6: Write after reading (wrap-around)
        $display("Test 6: write_after_read");
        // FIFO should be empty now
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] write_after_read: FIFO should be empty, got empty=%b", empty); end
        end
        // Write new data
        do_write(8'h5A);
        check_state("write_after_read");
        do_read();
        verify_read_data("write_after_read");

        // Test 7: Multiple writes and reads interleaved
        $display("Test 7: interleaved_write_read");
        // Write two entries
        do_write(8'h6B);
        do_write(8'h7C);
        check_state("interleaved_write_read");
        // Read them back
        do_read();
        verify_read_data("interleaved_write_read_0");
        do_read();
        verify_read_data("interleaved_write_read_1");

        // Test 8: Write pointer wrap-around
        $display("Test 8: write_pointer_wraparound");
        // FIFO should be empty now
        // Write DP+1 entries to test wrap-around, reading one between to make room
        do_write(8'h10);
        do_write(8'h20);
        do_write(8'h30);
        do_write(8'h40);
        // Read one to make room
        do_read();
        verify_read_data("wraparound_read_0");
        // Write one more (should wrap around to address 0)
        do_write(8'h50);
        check_state("write_pointer_wraparound");
        // Read remaining entries
        do_read();
        verify_read_data("wraparound_read_1");
        do_read();
        verify_read_data("wraparound_read_2");
        do_read();
        verify_read_data("wraparound_read_3");
        do_read();
        verify_read_data("wraparound_read_4");

        // Test 9: Verify almost full and almost empty thresholds
        $display("Test 9: afull_aempty_thresholds");
        // FIFO should be empty now
        // Write entries until almost full (DP-1 = 3 entries)
        do_write(8'hAA);
        do_write(8'hBB);
        do_write(8'hCC);
        repeat(10) @(posedge wr_clk);
        repeat(10) @(posedge rd_clk);
        if (afull !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] afull_aempty: afull should be 1 when DP-1 entries, got %b", afull); end
        end
        // Read until almost empty (1 entry left)
        do_read();
        verify_read_data("afull_aempty_read_0");
        do_read();
        verify_read_data("afull_aempty_read_1");
        repeat(10) @(posedge rd_clk);
        if (aempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] afull_aempty: aempty should be 1 when 1 entry left, got %b", aempty); end
        end
        // Read last entry
        do_read();
        verify_read_data("afull_aempty_read_2");
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] afull_aempty: empty should be 1 after reading all entries, got %b", empty); end
        end

        // All tests passed
        $display("PASS: [REQ_WRITE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Timeout - simulation did not complete"); end
    end

endmodule

// ===== Requirement Group: REQ_READ =====
// Testbench for REQ_READ: Legal enabled reads retrieve stored data in FIFO order
// and advance the read pointer.
module tb_REQ_READ;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = 2;  // DP=4 => AW=2

    // Testbench signals
    reg             wr_clk;
    reg             wr_reset_n;
    reg             wr_en;
    reg  [W-1:0]    wr_data;
    wire            full;
    wire            afull;
    reg             rd_clk;
    reg             rd_reset_n;
    reg             rd_en;
    wire            empty;
    wire            aempty;
    wire [W-1:0]    rd_data;

    // Expected data tracking
    reg [W-1:0]     expected_fifo [0:DP-1];
    reg [AW:0]      expected_wr_ptr;   // extra bit for full/empty tracking
    reg [AW:0]      expected_rd_ptr;
    reg [W-1:0]     expected_rd_data;
    reg             expected_empty;
    reg             expected_full;
    reg             expected_aempty;
    reg             expected_afull;

    // Clock generation
    localparam WR_CLK_PERIOD = 10;
    localparam RD_CLK_PERIOD = 13;  // different period for async

    // DUT instantiation
    async_fifo #(
        .W(W),
        .DP(DP),
        .WR_FAST(WR_FAST),
        .RD_FAST(RD_FAST),
        .FULL_DP(FULL_DP),
        .EMPTY_DP(EMPTY_DP)
    ) dut (
        .wr_clk     (wr_clk),
        .wr_reset_n (wr_reset_n),
        .wr_en      (wr_en),
        .wr_data    (wr_data),
        .full       (full),
        .afull      (afull),
        .rd_clk     (rd_clk),
        .rd_reset_n (rd_reset_n),
        .rd_en      (rd_en),
        .empty      (empty),
        .aempty     (aempty),
        .rd_data    (rd_data)
    );

    // Clock generation
    initial begin
        wr_clk = 0;
        forever #(WR_CLK_PERIOD/2) wr_clk = ~wr_clk;
    end

    initial begin
        rd_clk = 0;
        forever #(RD_CLK_PERIOD/2) rd_clk = ~rd_clk;
    end

    // Function to compute FIFO count from pointers
    function automatic [AW:0] fifo_count(
        input [AW:0] wr_ptr,
        input [AW:0] rd_ptr
    );
        fifo_count = wr_ptr - rd_ptr;
    endfunction

    // Function to update expected flags based on current pointers
    task automatic update_expected_flags();
        reg [AW:0] count;
        count = fifo_count(expected_wr_ptr, expected_rd_ptr);

        // Empty: count == 0
        expected_empty = (count == 0) ? 1'b1 : 1'b0;

        // Full: count >= DP
        expected_full = (count >= DP[AW:0]) ? 1'b1 : 1'b0;

        // Aempty: count <= EMPTY_DP
        expected_aempty = (count <= EMPTY_DP[AW:0]) ? 1'b1 : 1'b0;

        // Afull: count >= FULL_DP
        expected_afull = (count >= FULL_DP[AW:0]) ? 1'b1 : 1'b0;
    endtask

    // Helper: reset both domains
    task automatic reset_all();
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        // Wait several cycles in each domain
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        // Wait for reset to propagate
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
        // Initialize expected state
        expected_wr_ptr = 0;
        expected_rd_ptr = 0;
        expected_rd_data = 0;
        update_expected_flags();
    endtask

    // Helper: write one word into FIFO (write domain)
    task automatic do_write(input [W-1:0] data);
        // Wait until not full
        while (full) @(posedge wr_clk);
        @(negedge wr_clk);  // drive away from edge
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
        // Update expected state
        expected_fifo[expected_wr_ptr[AW-1:0]] = data;
        expected_wr_ptr = expected_wr_ptr + 1;
        update_expected_flags();
    endtask

    // Helper: read one word from FIFO (read domain)
    task automatic do_read();
        // Wait until not empty
        while (empty) @(posedge rd_clk);
        @(negedge rd_clk);  // drive away from edge
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        // Update expected state
        expected_rd_data = expected_fifo[expected_rd_ptr[AW-1:0]];
        expected_rd_ptr = expected_rd_ptr + 1;
        update_expected_flags();
    endtask

    // Helper: wait for read data to settle and check
    task automatic check_read_data(input [W-1:0] expected);
        reg [W-1:0] captured;
        // Wait a few read cycles for synchronization
        repeat(5) @(posedge rd_clk);
        captured = rd_data;
        if (captured !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Read data mismatch. Expected 0x%0h, got 0x%0h",
                   expected, captured); end
        end
    endtask

    // Helper: check empty/almost empty flags
    task automatic check_empty_flags();
        @(negedge rd_clk);
        if (empty !== expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Empty flag mismatch. Expected %b, got %b",
                   expected_empty, empty); end
        end
        if (aempty !== expected_aempty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Aempty flag mismatch. Expected %b, got %b",
                   expected_aempty, aempty); end
        end
    endtask

    // Helper: check full/almost full flags
    task automatic check_full_flags();
        @(negedge wr_clk);
        if (full !== expected_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Full flag mismatch. Expected %b, got %b",
                   expected_full, full); end
        end
        if (afull !== expected_afull) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Afull flag mismatch. Expected %b, got %b",
                   expected_afull, afull); end
        end
    endtask

    // Main test sequence
    initial begin
        integer i;
        reg [W-1:0] test_data [0:DP-1];

        // Initialize test data
        for (i = 0; i < DP; i = i + 1) begin
            test_data[i] = 8'hA0 + i;
        end

        // Reset
        reset_all();

        // Check initial empty state
        check_empty_flags();
        if (empty !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO should be empty after reset"); end
        end
        if (aempty !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO should be almost empty after reset"); end
        end

        // ============================================
        // Scenario: read_disabled
        // Verify that when rd_en=0, no read occurs and data remains stable
        // ============================================
        $display("Test: read_disabled");

        // Write one word
        do_write(test_data[0]);
        check_full_flags();

        // Wait for synchronization
        repeat(10) @(posedge rd_clk);

        // Ensure rd_en is low
        rd_en = 0;
        @(negedge rd_clk);

        // Check that empty deasserts after write propagates
        repeat(10) @(posedge rd_clk);
        if (empty !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Empty should be 0 after write (read_disabled)"); end
        end

        // ============================================
        // Scenario: read_enabled (basic read)
        // ============================================
        $display("Test: read_enabled");

        // Now do a proper read
        do_read();
        check_read_data(test_data[0]);
        check_empty_flags();

        // ============================================
        // Scenario: read_zero (read when empty - should be prevented by empty flag)
        // ============================================
        $display("Test: read_zero");

        // FIFO should be empty now
        if (empty !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO should be empty before read_zero test"); end
        end

        // Attempt read while empty - rd_en should be ignored
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;

        // Wait and verify empty remains asserted
        repeat(5) @(posedge rd_clk);
        if (empty !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Empty should remain 1 after attempted read from empty FIFO"); end
        end

        // ============================================
        // Scenario: read_nonzero (read multiple entries in order)
        // ============================================
        $display("Test: read_nonzero");

        // Fill FIFO completely
        for (i = 0; i < DP; i = i + 1) begin
            do_write(test_data[i]);
        end
        check_full_flags();

        // Verify full
        if (full !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO should be full after writing DP entries"); end
        end

        // Read all entries and verify order
        for (i = 0; i < DP; i = i + 1) begin
            do_read();
            check_read_data(test_data[i]);
        end
        check_empty_flags();

        // Verify empty
        if (empty !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] FIFO should be empty after reading all entries"); end
        end

        // ============================================
        // Scenario: read_last_address (wrap-around read)
        // ============================================
        $display("Test: read_last_address");

        // Write DP entries
        for (i = 0; i < DP; i = i + 1) begin
            do_write(test_data[i]);
        end

        // Read DP-1 entries (leave one)
        for (i = 0; i < DP-1; i = i + 1) begin
            do_read();
            check_read_data(test_data[i]);
        end

        // Now write one more (should go to last address, wrapping)
        do_write(8'hFF);
        check_full_flags();

        // Read the remaining original entry
        do_read();
        check_read_data(test_data[DP-1]);

        // Read the new entry
        do_read();
        check_read_data(8'hFF);
        check_empty_flags();

        // ============================================
        // Additional: Verify read pointer advancement through multiple wraps
        // ============================================
        $display("Test: read_pointer_wraparound");

        // Write and read multiple times to exercise pointer wrap
        for (i = 0; i < DP*3; i = i + 1) begin
            do_write(i[W-1:0]);
            do_read();
            check_read_data(i[W-1:0]);
        end
        check_empty_flags();

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_READ]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_FULL_FLAGS =====
// Testbench for REQ_FULL_FLAGS
// Verifies full, almost-full assertion and deassertion
module tb_REQ_FULL_FLAGS;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = 2;  // DP=4 => AW=2

    // Testbench signals
    reg             wr_clk;
    reg             wr_reset_n;
    reg             wr_en;
    reg  [W-1:0]    wr_data;
    wire            full;
    wire            afull;
    reg             rd_clk;
    reg             rd_reset_n;
    reg             rd_en;
    wire            empty;
    wire            aempty;
    wire [W-1:0]    rd_data;

    // Clock generation
    // Write clock: 100MHz (10ns period)
    always #5 wr_clk = ~wr_clk;
    // Read clock: 75MHz (13.33ns period) - asynchronous
    always #6.667 rd_clk = ~rd_clk;

    // DUT instantiation
    async_fifo #(
        .W(W),
        .DP(DP),
        .WR_FAST(WR_FAST),
        .RD_FAST(RD_FAST),
        .FULL_DP(FULL_DP),
        .EMPTY_DP(EMPTY_DP)
    ) dut (
        .wr_clk(wr_clk),
        .wr_reset_n(wr_reset_n),
        .wr_en(wr_en),
        .wr_data(wr_data),
        .full(full),
        .afull(afull),
        .rd_clk(rd_clk),
        .rd_reset_n(rd_reset_n),
        .rd_en(rd_en),
        .empty(empty),
        .aempty(aempty),
        .rd_data(rd_data)
    );

    // Expected state tracking
    integer wr_count;       // Number of words written
    integer rd_count;       // Number of words read
    integer fifo_occupancy; // wr_count - rd_count

    // Task: Apply write reset
    task automatic wr_reset();
        @(negedge wr_clk);
        wr_reset_n = 0;
        wr_en = 0;
        wr_data = 0;
        @(negedge wr_clk);
        wr_reset_n = 1;
        @(negedge wr_clk);
    endtask

    // Task: Apply read reset
    task automatic rd_reset();
        @(negedge rd_clk);
        rd_reset_n = 0;
        rd_en = 0;
        @(negedge rd_clk);
        rd_reset_n = 1;
        @(negedge rd_clk);
    endtask

    // Task: Write one word to FIFO
    task automatic do_write(input [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
        wr_count = wr_count + 1;
        fifo_occupancy = wr_count - rd_count;
    endtask

    // Task: Read one word from FIFO
    task automatic do_read();
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        rd_count = rd_count + 1;
        fifo_occupancy = wr_count - rd_count;
    endtask

    // Task: Wait for synchronization (allow signals to propagate across clock domains)
    task automatic wait_sync();
        repeat(10) @(negedge wr_clk);
        repeat(10) @(negedge rd_clk);
    endtask

    // Task: Check full flag
    task automatic check_full(input logic expected, input string scenario);
        repeat(5) @(negedge wr_clk);
        if (full !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] %s: full = %b, expected %b (occupancy=%0d)",
                   scenario, full, expected, fifo_occupancy); end
        end
    endtask

    // Task: Check afull flag
    task automatic check_afull(input logic expected, input string scenario);
        repeat(5) @(negedge wr_clk);
        if (afull !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] %s: afull = %b, expected %b (occupancy=%0d)",
                   scenario, afull, expected, fifo_occupancy); end
        end
    endtask

    // Task: Check both full and afull
    task automatic check_flags(input logic exp_full, input logic exp_afull, input string scenario);
        repeat(5) @(negedge wr_clk);
        if (full !== exp_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] %s: full = %b, expected %b (occupancy=%0d)",
                   scenario, full, exp_full, fifo_occupancy); end
        end
        if (afull !== exp_afull) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] %s: afull = %b, expected %b (occupancy=%0d)",
                   scenario, afull, exp_afull, fifo_occupancy); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        wr_clk = 0;
        rd_clk = 0;
        wr_reset_n = 1;
        rd_reset_n = 1;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        wr_count = 0;
        rd_count = 0;
        fifo_occupancy = 0;

        // Apply resets
        wr_reset();
        rd_reset();
        wait_sync();

        // After reset, FIFO should be empty, not full, not afull
        check_flags(1'b0, 1'b0, "after_reset");

        // ============================================
        // Scenario: full_asserted
        // Fill FIFO until full is asserted
        // afull is "almost full" (nearing capacity), not "at capacity"
        // When full=1, afull should be 0 (condition escalated to full)
        // ============================================
        $display("--- Testing full_asserted ---");
        // DP=4, so full at occupancy=4
        // Write 4 words
        do_write(8'hA1);
        do_write(8'hA2);
        do_write(8'hA3);
        do_write(8'hA4);
        wait_sync();
        // At full, afull is deasserted because FIFO is past "almost full"
        check_flags(1'b1, 1'b0, "full_asserted");

        // ============================================
        // Scenario: full_deasserted
        // Read one word, full should deassert
        // ============================================
        $display("--- Testing full_deasserted ---");
        do_read();
        wait_sync();
        // After one read, occupancy = 3, not full, but afull should assert (DP-1=3)
        check_flags(1'b0, 1'b1, "full_deasserted_afull_asserted");

        // Read another word, occupancy = 2, afull should deassert
        do_read();
        wait_sync();
        check_flags(1'b0, 1'b0, "full_deasserted_afull_deasserted");

        // ============================================
        // Scenario: almost_full
        // Fill to DP-1, verify afull asserted, full not asserted
        // ============================================
        $display("--- Testing almost_full ---");
        // Current occupancy = 2 (after 2 reads from full)
        // Write 1 more to reach occupancy=3 (DP-1)
        do_write(8'hB1);
        wait_sync();
        check_flags(1'b0, 1'b1, "almost_full_at_3");

        // Write one more to reach full (occupancy=4)
        do_write(8'hB2);
        wait_sync();
        // At full, afull deasserts
        check_flags(1'b1, 1'b0, "full_after_almost_full");

        // ============================================
        // Scenario: not_almost_full
        // Read down to occupancy=2, verify afull deasserted
        // ============================================
        $display("--- Testing not_almost_full ---");
        do_read(); // occupancy = 3
        wait_sync();
        check_flags(1'b0, 1'b1, "still_afull_at_3");

        do_read(); // occupancy = 2
        wait_sync();
        check_flags(1'b0, 1'b0, "not_almost_full_at_2");

        // ============================================
        // Additional corner: Fill again, verify flags
        // ============================================
        $display("--- Testing refill ---");
        do_write(8'hC1); // occupancy = 3
        wait_sync();
        check_flags(1'b0, 1'b1, "refill_afull");

        do_write(8'hC2); // occupancy = 4
        wait_sync();
        check_flags(1'b1, 1'b0, "refill_full");

        // ============================================
        // Corner: Write when full should be ignored
        // ============================================
        $display("--- Testing write_when_full ---");
        do_write(8'hFF); // Attempt write when full
        wait_sync();
        // Flags should remain full and afull deasserted
        check_flags(1'b1, 1'b0, "write_when_full_flags_unchanged");

        // Read all to empty
        do_read(); // occupancy = 3
        do_read(); // occupancy = 2
        do_read(); // occupancy = 1
        do_read(); // occupancy = 0
        wait_sync();
        check_flags(1'b0, 1'b0, "empty_after_all_reads");

        // ============================================
        // Corner: Rapid write/read sequences
        // ============================================
        $display("--- Testing rapid sequence ---");
        // Write 2, check not afull
        do_write(8'hD1); // occupancy = 1
        do_write(8'hD2); // occupancy = 2
        wait_sync();
        check_flags(1'b0, 1'b0, "rapid_occupancy_2");

        // Write 1 more, check afull
        do_write(8'hD3); // occupancy = 3
        wait_sync();
        check_flags(1'b0, 1'b1, "rapid_afull");

        // Read 1, occupancy=2, afull should deassert
        do_read(); // occupancy = 2
        wait_sync();
        check_flags(1'b0, 1'b0, "rapid_not_afull_after_read");

        // Write 2 to fill
        do_write(8'hD4); // occupancy = 3
        do_write(8'hD5); // occupancy = 4
        wait_sync();
        check_flags(1'b1, 1'b0, "rapid_full");

        // Read 2, occupancy=2
        do_read();
        do_read();
        wait_sync();
        check_flags(1'b0, 1'b0, "rapid_not_full_not_afull");

        // ============================================
        // Corner: Verify afull threshold is DP-1
        // ============================================
        $display("--- Testing afull threshold boundary ---");
        // Empty FIFO
        do_write(8'hE1); // occupancy = 1
        wait_sync();
        check_flags(1'b0, 1'b0, "afull_boundary_1");

        do_write(8'hE2); // occupancy = 2
        wait_sync();
        check_flags(1'b0, 1'b0, "afull_boundary_2");

        do_write(8'hE3); // occupancy = 3 (DP-1)
        wait_sync();
        check_flags(1'b0, 1'b1, "afull_boundary_3");

        do_write(8'hE4); // occupancy = 4 (DP, full)
        wait_sync();
        check_flags(1'b1, 1'b0, "afull_boundary_4_full");

        // Read back to verify transitions
        do_read(); // occupancy = 3
        wait_sync();
        check_flags(1'b0, 1'b1, "afull_boundary_back_to_3");

        do_read(); // occupancy = 2
        wait_sync();
        check_flags(1'b0, 1'b0, "afull_boundary_back_to_2");

        // All tests passed
        $display("PASS: [REQ_FULL_FLAGS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_EMPTY_FLAGS =====
module tb_REQ_EMPTY_FLAGS;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = (DP == 2)   ? 1 : 
                    (DP == 4)   ? 2 :
                    (DP == 8)   ? 3 :
                    (DP == 16)  ? 4 :
                    (DP == 32)  ? 5 :
                    (DP == 64)  ? 6 :
                    (DP == 128) ? 7 :
                    (DP == 256) ? 8 : 0;

    // Testbench signals
    reg             wr_clk;
    reg             wr_reset_n;
    reg             wr_en;
    reg  [W-1:0]    wr_data;
    wire            full;
    wire            afull;
    reg             rd_clk;
    reg             rd_reset_n;
    reg             rd_en;
    wire            empty;
    wire            aempty;
    wire [W-1:0]    rd_data;

    // DUT instantiation
    async_fifo #(
        .W(W),
        .DP(DP),
        .WR_FAST(WR_FAST),
        .RD_FAST(RD_FAST),
        .FULL_DP(FULL_DP),
        .EMPTY_DP(EMPTY_DP)
    ) dut (
        .wr_clk(wr_clk),
        .wr_reset_n(wr_reset_n),
        .wr_en(wr_en),
        .wr_data(wr_data),
        .full(full),
        .afull(afull),
        .rd_clk(rd_clk),
        .rd_reset_n(rd_reset_n),
        .rd_en(rd_en),
        .empty(empty),
        .aempty(aempty),
        .rd_data(rd_data)
    );

    // Clock generation
    always #5 wr_clk = ~wr_clk;   // 100 MHz write clock
    always #7 rd_clk = ~rd_clk;   // ~71.4 MHz read clock

    // Expected state tracking
    reg [W-1:0] expected_fifo [0:DP-1];
    reg [AW:0]  expected_wr_ptr;
    reg [AW:0]  expected_rd_ptr;
    reg [AW:0]  expected_count;

    // Task to reset both domains and wait for synchronization to settle
    task automatic reset_all();
        integer i;
        wr_reset_n = 1'b0;
        rd_reset_n = 1'b0;
        wr_en = 1'b0;
        rd_en = 1'b0;
        wr_data = '0;
        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        expected_count = '0;
        // Hold reset for several cycles
        repeat(10) begin
            @(posedge wr_clk);
            @(posedge rd_clk);
        end
        wr_reset_n = 1'b1;
        rd_reset_n = 1'b1;
        // Wait for synchronization to settle across both clock domains.
        // The two-stage synchronizers plus Gray code conversion require
        // multiple cycles in each domain. Allow ample time.
        repeat(20) begin
            @(posedge wr_clk);
            @(posedge rd_clk);
        end
    endtask

    // Task to write one word
    task automatic write_word(input [W-1:0] data);
        @(posedge wr_clk);
        wr_en = 1'b1;
        wr_data = data;
        @(posedge wr_clk);
        wr_en = 1'b0;
        // Update expected state
        expected_fifo[expected_wr_ptr[AW-1:0]] = data;
        expected_wr_ptr = expected_wr_ptr + 1'b1;
        expected_count = expected_count + 1'b1;
    endtask

    // Task to read one word
    task automatic read_word(output [W-1:0] data);
        @(posedge rd_clk);
        rd_en = 1'b1;
        @(posedge rd_clk);
        rd_en = 1'b0;
        data = rd_data;
        // Update expected state
        expected_rd_ptr = expected_rd_ptr + 1'b1;
        expected_count = expected_count - 1'b1;
    endtask

    // Task to wait for empty flag to be asserted
    task automatic wait_empty_asserted();
        integer timeout;
        timeout = 0;
        while (!empty && timeout < 1000) begin
            @(posedge rd_clk);
            timeout = timeout + 1;
        end
        if (timeout >= 1000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Timeout waiting for empty assertion"); end
        end
    endtask

    // Task to wait for empty flag to be deasserted
    task automatic wait_empty_deasserted();
        integer timeout;
        timeout = 0;
        while (empty && timeout < 1000) begin
            @(posedge rd_clk);
            timeout = timeout + 1;
        end
        if (timeout >= 1000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Timeout waiting for empty deassertion"); end
        end
    endtask

    // Task to wait for aempty flag to be asserted
    task automatic wait_aempty_asserted();
        integer timeout;
        timeout = 0;
        while (!aempty && timeout < 1000) begin
            @(posedge rd_clk);
            timeout = timeout + 1;
        end
        if (timeout >= 1000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Timeout waiting for aempty assertion"); end
        end
    endtask

    // Task to wait for aempty flag to be deasserted
    task automatic wait_aempty_deasserted();
        integer timeout;
        timeout = 0;
        while (aempty && timeout < 1000) begin
            @(posedge rd_clk);
            timeout = timeout + 1;
        end
        if (timeout >= 1000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Timeout waiting for aempty deassertion"); end
        end
    endtask

    // Task to check empty flag state
    task automatic check_empty(input logic expected_val, input string reason);
        if (empty !== expected_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty flag mismatch: expected %b, got %b. Reason: %s",
                   expected_val, empty, reason); end
        end
    endtask

    // Task to check aempty flag state
    task automatic check_aempty(input logic expected_val, input string reason);
        if (aempty !== expected_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty flag mismatch: expected %b, got %b. Reason: %s",
                   expected_val, aempty, reason); end
        end
    endtask

    // Task to check read data
    task automatic check_rd_data(input [W-1:0] expected_val, input string reason);
        if (rd_data !== expected_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] rd_data mismatch: expected %h, got %h. Reason: %s",
                   expected_val, rd_data, reason); end
        end
    endtask

    // Main test sequence
    initial begin
        reg [W-1:0] rd_val;

        // Initialize clocks
        wr_clk = 1'b0;
        rd_clk = 1'b0;

        // Reset the DUT and wait for synchronization to settle
        reset_all();

        // After reset and synchronization, FIFO should be empty.
        // Use wait tasks to allow flags to propagate through synchronizers.
        wait_empty_asserted();
        check_empty(1'b1, "after reset, FIFO should be empty");

        wait_aempty_asserted();
        check_aempty(1'b1, "after reset, empty FIFO implies aempty");

        // ============================================
        // Test 1: empty_asserted
        // Verify empty flag is asserted when FIFO is empty
        // ============================================
        $display("Test 1: empty_asserted");

        // Write one word, then read it back to make FIFO empty again
        write_word(8'hAA);
        // After write, not empty
        wait_empty_deasserted();
        check_empty(1'b0, "after write, FIFO not empty");
        // count=1, aempty should be asserted (1 <= EMPTY_DP + 1 = 1)
        wait_aempty_asserted();
        check_aempty(1'b1, "after one write, count=1, aempty should be asserted");

        // Read the word back
        read_word(rd_val);
        check_rd_data(8'hAA, "read back written data");

        // Now FIFO should be empty
        wait_empty_asserted();
        check_empty(1'b1, "after reading all data, FIFO should be empty");
        wait_aempty_asserted();
        check_aempty(1'b1, "empty FIFO implies aempty");

        // ============================================
        // Test 2: empty_deasserted
        // Verify empty flag is deasserted when data is written
        // ============================================
        $display("Test 2: empty_deasserted");

        // FIFO is currently empty
        check_empty(1'b1, "before write, FIFO empty");

        // Write one word
        write_word(8'h55);

        // Wait for empty to deassert
        wait_empty_deasserted();
        check_empty(1'b0, "after write, empty should be deasserted");

        // Read it back to empty for next test
        read_word(rd_val);
        check_rd_data(8'h55, "read back data in empty_deasserted test");
        wait_empty_asserted();

        // ============================================
        // Test 3: almost_empty
        // Verify aempty is asserted when count <= EMPTY_DP + 1
        // EMPTY_DP = 0, so aempty when count <= 1
        // ============================================
        $display("Test 3: almost_empty");

        // FIFO is empty, aempty should be asserted
        wait_aempty_asserted();
        check_aempty(1'b1, "empty FIFO, aempty asserted");

        // Write one word -> count = 1, aempty should still be asserted
        write_word(8'h11);
        wait_aempty_asserted();
        check_aempty(1'b1, "count=1, aempty should be asserted (1 <= 1)");

        // Write second word -> count = 2, aempty should be deasserted
        write_word(8'h22);
        wait_aempty_deasserted();
        check_aempty(1'b0, "count=2, aempty should be deasserted (2 > 1)");

        // Read one word -> count = 1, aempty should be asserted again
        read_word(rd_val);
        check_rd_data(8'h11, "read first word in almost_empty test");
        wait_aempty_asserted();
        check_aempty(1'b1, "count=1, aempty should be re-asserted");

        // Read second word -> count = 0, aempty should remain asserted
        read_word(rd_val);
        check_rd_data(8'h22, "read second word in almost_empty test");
        wait_empty_asserted();
        wait_aempty_asserted();
        check_aempty(1'b1, "count=0, aempty should remain asserted");

        // ============================================
        // Test 4: not_almost_empty
        // Verify aempty is deasserted when count > EMPTY_DP + 1
        // ============================================
        $display("Test 4: not_almost_empty");

        // Fill FIFO with 3 words (DP=4, so max is 4, but we only need >1)
        write_word(8'h33);
        write_word(8'h44);
        write_word(8'h55);

        // count = 3, aempty should be deasserted
        wait_aempty_deasserted();
        check_aempty(1'b0, "count=3, aempty should be deasserted");

        // Read one word -> count = 2, aempty still deasserted
        read_word(rd_val);
        check_rd_data(8'h33, "read first word in not_almost_empty test");
        check_aempty(1'b0, "count=2, aempty should still be deasserted");

        // Read another word -> count = 1, aempty should assert
        read_word(rd_val);
        check_rd_data(8'h44, "read second word in not_almost_empty test");
        wait_aempty_asserted();
        check_aempty(1'b1, "count=1, aempty should be asserted");

        // Read last word -> count = 0, aempty remains asserted
        read_word(rd_val);
        check_rd_data(8'h55, "read third word in not_almost_empty test");
        wait_empty_asserted();
        wait_aempty_asserted();
        check_aempty(1'b1, "count=0, aempty remains asserted");

        // ============================================
        // Additional corner case: Write and read multiple times
        // to ensure flags track correctly through transitions
        // ============================================
        $display("Test 5: flag transitions with multiple operations");

        // Write 2 words
        write_word(8'hA1);
        write_word(8'hA2);
        wait_empty_deasserted();
        check_empty(1'b0, "after 2 writes, not empty");
        wait_aempty_deasserted();
        check_aempty(1'b0, "count=2, aempty deasserted");

        // Read 1 word -> count=1, aempty asserted
        read_word(rd_val);
        check_rd_data(8'hA1, "read A1");
        wait_aempty_asserted();
        check_aempty(1'b1, "count=1, aempty asserted");
        check_empty(1'b0, "count=1, not empty");

        // Write another word -> count=2, aempty deasserted
        write_word(8'hA3);
        wait_aempty_deasserted();
        check_aempty(1'b0, "count=2, aempty deasserted again");

        // Read 2 words -> count=0, empty and aempty asserted
        read_word(rd_val);
        check_rd_data(8'hA2, "read A2");
        read_word(rd_val);
        check_rd_data(8'hA3, "read A3");
        wait_empty_asserted();
        check_empty(1'b1, "count=0, empty asserted");
        wait_aempty_asserted();
        check_aempty(1'b1, "count=0, aempty asserted");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_EMPTY_FLAGS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_CLOCK_DOMAIN_SYNC =====
// Testbench for REQ_CLOCK_DOMAIN_SYNC
// Verifies Gray-coded pointer synchronization across clock domains
module tb_REQ_CLOCK_DOMAIN_SYNC;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = (DP == 2)   ? 1 : 
                    (DP == 4)   ? 2 :
                    (DP == 8)   ? 3 :
                    (DP == 16)  ? 4 :
                    (DP == 32)  ? 5 :
                    (DP == 64)  ? 6 :
                    (DP == 128) ? 7 :
                    (DP == 256) ? 8 : 0;

    // Testbench signals
    reg             wr_clk;
    reg             wr_reset_n;
    reg             wr_en;
    reg  [W-1:0]    wr_data;
    wire            full;
    wire            afull;
    reg             rd_clk;
    reg             rd_reset_n;
    reg             rd_en;
    wire            empty;
    wire            aempty;
    wire [W-1:0]    rd_data;

    // Clock generation
    localparam WR_CLK_PERIOD = 10;
    localparam RD_CLK_PERIOD = 13;  // Different period for async domains

    // DUT instantiation
    async_fifo #(
        .W(W),
        .DP(DP),
        .WR_FAST(WR_FAST),
        .RD_FAST(RD_FAST),
        .FULL_DP(FULL_DP),
        .EMPTY_DP(EMPTY_DP)
    ) dut (
        .wr_clk(wr_clk),
        .wr_reset_n(wr_reset_n),
        .wr_en(wr_en),
        .wr_data(wr_data),
        .full(full),
        .afull(afull),
        .rd_clk(rd_clk),
        .rd_reset_n(rd_reset_n),
        .rd_en(rd_en),
        .empty(empty),
        .aempty(aempty),
        .rd_data(rd_data)
    );

    // Clock generation
    initial wr_clk = 0;
    always #(WR_CLK_PERIOD/2) wr_clk = ~wr_clk;

    initial rd_clk = 0;
    always #(RD_CLK_PERIOD/2) rd_clk = ~rd_clk;

    // Helper function: binary to Gray code
    function [AW:0] bin2gray(input [AW:0] bin);
        bin2gray = bin ^ (bin >> 1);
    endfunction

    // Helper function: Gray to binary
    function [AW:0] gray2bin(input [AW:0] gray);
        integer i;
        reg [AW:0] bin;
        bin[AW] = gray[AW];
        for (i = AW-1; i >= 0; i = i - 1) begin
            bin[i] = bin[i+1] ^ gray[i];
        end
        gray2bin = bin;
    endfunction

    // Task: reset both domains
    task automatic reset_dut();
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
    endtask

    // Task: write one word (drives on negedge to avoid races)
    task automatic write_word(input [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
    endtask

    // Task: read one word (samples on negedge to avoid races)
    task automatic read_word(output [W-1:0] data);
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        data = rd_data;
        rd_en = 0;
    endtask

    // Task: wait for write-to-read synchronization
    // The write pointer must propagate through 2-stage synchronizer
    // to the read domain. We wait enough read clock cycles.
    task automatic sync_wr_to_rd();
        repeat(30) @(posedge rd_clk);
    endtask

    // Task: wait for read-to-write synchronization
    // The read pointer must propagate through 2-stage synchronizer
    // to the write domain.
    task automatic sync_rd_to_wr();
        repeat(30) @(posedge wr_clk);
    endtask

    // Task: wait for full bidirectional synchronization
    task automatic sync_both();
        repeat(30) @(posedge rd_clk);
        repeat(30) @(posedge wr_clk);
    endtask

    // Main test sequence
    initial begin
        reg [W-1:0] readback_data;
        reg [W-1:0] expected_data;
        integer i;
        integer wr_ptr_expected;
        integer rd_ptr_expected;
        
        $display("Starting REQ_CLOCK_DOMAIN_SYNC tests...");
        
        // Initialize expected pointers
        wr_ptr_expected = 0;
        rd_ptr_expected = 0;
        
        // Reset the DUT
        reset_dut();
        
        // Verify reset state: FIFO should be empty
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] After reset, empty should be high"); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] After reset, full should be low"); end
        end
        
        // ============================================
        // Scenario 1: read_pointer_pending
        // Description: Write data, then read it back.
        // The read pointer should synchronize to the write domain
        // and the write pointer should synchronize to the read domain.
        // ============================================
        $display("Test: read_pointer_pending");
        
        // Write 3 words
        for (i = 0; i < 3; i = i + 1) begin
            write_word(8'hA0 + i);
            wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        end
        
        // Wait for write pointer to synchronize to read domain
        sync_wr_to_rd();
        
        // Verify empty is deasserted (data is available)
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending: empty should be low after writes and sync"); end
        end
        
        // Read back 3 words
        for (i = 0; i < 3; i = i + 1) begin
            read_word(readback_data);
            expected_data = 8'hA0 + i;
            if (readback_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending: Data mismatch at i=%0d. Expected %h, got %h", 
                       i, expected_data, readback_data); end
            end
            rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        end
        
        // Wait for read pointer to synchronize to write domain
        sync_rd_to_wr();
        
        // Verify empty after reading all
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending: FIFO should be empty after reading all data"); end
        end
        
        $display("PASS: read_pointer_pending");
        
        // ============================================
        // Scenario 2: read_pointer_aligned
        // Description: Write and read exactly DP words,
        // bringing pointers back to alignment.
        // ============================================
        $display("Test: read_pointer_aligned");
        
        // Write DP words
        for (i = 0; i < DP; i = i + 1) begin
            write_word(8'hB0 + i);
            wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        end
        
        // Wait for synchronization
        sync_wr_to_rd();
        
        // Verify full (wrote DP words, none read)
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned: FIFO should be full after writing DP words"); end
        end
        
        // Read DP words
        for (i = 0; i < DP; i = i + 1) begin
            read_word(readback_data);
            expected_data = 8'hB0 + i;
            if (readback_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned: Data mismatch at i=%0d. Expected %h, got %h", 
                       i, expected_data, readback_data); end
            end
            rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        end
        
        // Wait for synchronization
        sync_rd_to_wr();
        
        // After reading DP words, pointers should be aligned (both at same position)
        // FIFO should be empty
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned: FIFO should be empty when pointers aligned"); end
        end
        
        $display("PASS: read_pointer_aligned");
        
        // ============================================
        // Scenario 3: write_pointer_pending
        // Description: Write data until full,
        // verify that write pointer synchronization works
        // when there is pending data to be read.
        // ============================================
        $display("Test: write_pointer_pending");
        
        // Write DP words to fill the FIFO
        for (i = 0; i < DP; i = i + 1) begin
            write_word(8'hC0 + i);
            wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        end
        
        // Wait for synchronization
        sync_wr_to_rd();
        
        // FIFO should be full
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending: FIFO should be full after writing DP words"); end
        end
        
        // Read one word to make space
        read_word(readback_data);
        expected_data = 8'hC0;
        if (readback_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending: Data mismatch. Expected %h, got %h", 
                   expected_data, readback_data); end
        end
        rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        
        // Wait for read pointer to synchronize to write domain
        // so write domain sees the freed space
        sync_rd_to_wr();
        
        // Now write one more word (should succeed since we freed one slot)
        write_word(8'hD0);
        wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        
        // Wait for write pointer to synchronize to read domain
        sync_wr_to_rd();
        
        // Read back remaining words (C1, C2, C3, D0)
        for (i = 1; i < DP; i = i + 1) begin
            read_word(readback_data);
            expected_data = 8'hC0 + i;
            if (readback_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending: Data mismatch at i=%0d. Expected %h, got %h", 
                       i, expected_data, readback_data); end
            end
            rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        end
        
        // Read the last word (D0)
        read_word(readback_data);
        expected_data = 8'hD0;
        if (readback_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending: Data mismatch for last word. Expected %h, got %h", 
                   expected_data, readback_data); end
        end
        rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        
        // Wait for synchronization
        sync_rd_to_wr();
        
        // FIFO should be empty
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending: FIFO should be empty after reading all data"); end
        end
        
        $display("PASS: write_pointer_pending");
        
        // ============================================
        // Scenario 4: write_pointer_aligned
        // Description: Fill FIFO completely, then read completely.
        // Pointers wrap around and align again.
        // ============================================
        $display("Test: write_pointer_aligned");
        
        // Write DP words to fill
        for (i = 0; i < DP; i = i + 1) begin
            write_word(8'hE0 + i);
            wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        end
        
        // Wait for synchronization
        sync_wr_to_rd();
        
        // Verify full
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned: FIFO should be full"); end
        end
        
        // Read all DP words
        for (i = 0; i < DP; i = i + 1) begin
            read_word(readback_data);
            expected_data = 8'hE0 + i;
            if (readback_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned: Data mismatch at i=%0d. Expected %h, got %h", 
                       i, expected_data, readback_data); end
            end
            rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        end
        
        // Wait for synchronization
        sync_rd_to_wr();
        
        // FIFO should be empty and pointers aligned
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned: FIFO should be empty after reading all data"); end
        end
        
        $display("PASS: write_pointer_aligned");
        
        // ============================================
        // Additional corner case: Wrap-around test
        // Write more than DP words to test pointer wrap-around
        // ============================================
        $display("Test: pointer_wraparound");
        
        // Reset to start fresh
        reset_dut();
        wr_ptr_expected = 0;
        rd_ptr_expected = 0;
        
        // Write 2 words
        write_word(8'h10);
        wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        write_word(8'h11);
        wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        
        // Wait for synchronization
        sync_wr_to_rd();
        
        // Read one
        read_word(readback_data);
        if (readback_data !== 8'h10) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] pointer_wraparound: Data mismatch. Expected 10, got %h", readback_data); end
        end
        rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        
        // Wait for read pointer to sync to write domain
        sync_rd_to_wr();
        
        // Write more (now we have space)
        write_word(8'h12);
        wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        write_word(8'h13);
        wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        write_word(8'h14);
        wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        
        // Wait for synchronization
        sync_wr_to_rd();
        
        // Read remaining
        read_word(readback_data);
        if (readback_data !== 8'h11) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] pointer_wraparound: Data mismatch. Expected 11, got %h", readback_data); end
        end
        rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        
        read_word(readback_data);
        if (readback_data !== 8'h12) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] pointer_wraparound: Data mismatch. Expected 12, got %h", readback_data); end
        end
        rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        
        read_word(readback_data);
        if (readback_data !== 8'h13) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] pointer_wraparound: Data mismatch. Expected 13, got %h", readback_data); end
        end
        rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        
        read_word(readback_data);
        if (readback_data !== 8'h14) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] pointer_wraparound: Data mismatch. Expected 14, got %h", readback_data); end
        end
        rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        
        // Wait for synchronization
        sync_rd_to_wr();
        
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] pointer_wraparound: FIFO should be empty"); end
        end
        
        $display("PASS: pointer_wraparound");
        
        // ============================================
        // Additional corner case: Almost full and almost empty
        // Verify that afull and aempty signals work correctly
        // with synchronized pointers
        // ============================================
        $display("Test: almost_full_empty_sync");
        
        reset_dut();
        wr_ptr_expected = 0;
        rd_ptr_expected = 0;
        
        // Write DP-1 words (should trigger afull)
        for (i = 0; i < DP-1; i = i + 1) begin
            write_word(8'h50 + i);
            wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        end
        
        // Wait for synchronization
        sync_wr_to_rd();
        
        // Should be almost full (DP-1 out of DP)
        if (afull !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] almost_full_empty_sync: afull should be high with DP-1 words"); end
        end
        
        // Write one more to make full
        write_word(8'h50 + (DP-1));
        wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        
        sync_wr_to_rd();
        
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] almost_full_empty_sync: full should be high"); end
        end
        
        // Read one word
        read_word(readback_data);
        if (readback_data !== 8'h50) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] almost_full_empty_sync: Data mismatch. Expected 50, got %h", readback_data); end
        end
        rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        
        sync_rd_to_wr();
        sync_wr_to_rd();
        
        // Should be almost full again (DP-1 words now)
        if (afull !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] almost_full_empty_sync: afull should be high after reading one from full"); end
        end
        
        // Read until almost empty (1 word left)
        for (i = 1; i < DP-1; i = i + 1) begin
            read_word(readback_data);
            expected_data = 8'h50 + i;
            if (readback_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] almost_full_empty_sync: Data mismatch at i=%0d. Expected %h, got %h", 
                       i, expected_data, readback_data); end
            end
            rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        end
        
        sync_rd_to_wr();
        sync_wr_to_rd();
        
        // Should be almost empty (1 word left)
        if (aempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] almost_full_empty_sync: aempty should be high with 1 word left"); end
        end
        
        // Read last word
        read_word(readback_data);
        expected_data = 8'h50 + (DP-1);
        if (readback_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] almost_full_empty_sync: Data mismatch. Expected %h, got %h", 
                   expected_data, readback_data); end
        end
        rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        
        sync_rd_to_wr();
        
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] almost_full_empty_sync: FIFO should be empty"); end
        end
        
        $display("PASS: almost_full_empty_sync");
        
        // ============================================
        // Additional corner case: Continuous write/read with different clock rates
        // to stress synchronization
        // ============================================
        $display("Test: continuous_async_stress");
        
        reset_dut();
        wr_ptr_expected = 0;
        rd_ptr_expected = 0;
        
        // Write 2 words
        write_word(8'hAA);
        wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        write_word(8'hBB);
        wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        
        // Wait for synchronization
        sync_wr_to_rd();
        
        // Verify not empty
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] continuous_async_stress: empty should be low after writes"); end
        end
        
        // Read them back
        read_word(readback_data);
        if (readback_data !== 8'hAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] continuous_async_stress: Data mismatch. Expected AA, got %h", readback_data); end
        end
        rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        
        read_word(readback_data);
        if (readback_data !== 8'hBB) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] continuous_async_stress: Data mismatch. Expected BB, got %h", readback_data); end
        end
        rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        
        sync_rd_to_wr();
        
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] continuous_async_stress: FIFO should be empty"); end
        end
        
        $display("PASS: continuous_async_stress");
        
        // ============================================
        // Additional corner case: Verify Gray code pointer synchronization
        // by filling FIFO, reading, and checking data integrity
        // across multiple wrap-around cycles
        // ============================================
        $display("Test: multi_wraparound_sync");
        
        reset_dut();
        wr_ptr_expected = 0;
        rd_ptr_expected = 0;
        
        // Perform multiple fill-and-drain cycles
        // This stresses the Gray code pointer synchronization
        // as pointers wrap around multiple times
        for (i = 0; i < 3; i = i + 1) begin
            integer j;
            reg [W-1:0] base_data;
            base_data = 8'h20 + (i * 16);
            
            // Write DP words
            for (j = 0; j < DP; j = j + 1) begin
                write_word(base_data + j);
                wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
            end
            
            // Wait for synchronization
            sync_wr_to_rd();
            
            // Verify full
            if (full !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] multi_wraparound_sync: FIFO should be full in cycle %0d", i); end
            end
            
            // Read DP words
            for (j = 0; j < DP; j = j + 1) begin
                read_word(readback_data);
                expected_data = base_data + j;
                if (readback_data !== expected_data) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] multi_wraparound_sync: Data mismatch cycle %0d j=%0d. Expected %h, got %h", 
                           i, j, expected_data, readback_data); end
                end
                rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
            end
            
            // Wait for synchronization
            sync_rd_to_wr();
            
            // Verify empty
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] multi_wraparound_sync: FIFO should be empty in cycle %0d", i); end
            end
        end
        
        $display("PASS: multi_wraparound_sync");
        
        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_POINTER_WRAPAROUND =====
module tb_REQ_POINTER_WRAPAROUND;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = 2; // DP=4 => AW=2

    // Testbench signals
    logic wr_clk;
    logic wr_reset_n;
    logic wr_en;
    logic [W-1:0] wr_data;
    logic full;
    logic afull;
    logic rd_clk;
    logic rd_reset_n;
    logic rd_en;
    logic empty;
    logic aempty;
    logic [W-1:0] rd_data;

    // DUT instantiation
    async_fifo #(
        .W(W),
        .DP(DP),
        .WR_FAST(WR_FAST),
        .RD_FAST(RD_FAST),
        .FULL_DP(FULL_DP),
        .EMPTY_DP(EMPTY_DP)
    ) dut (
        .wr_clk(wr_clk),
        .wr_reset_n(wr_reset_n),
        .wr_en(wr_en),
        .wr_data(wr_data),
        .full(full),
        .afull(afull),
        .rd_clk(rd_clk),
        .rd_reset_n(rd_reset_n),
        .rd_en(rd_en),
        .empty(empty),
        .aempty(aempty),
        .rd_data(rd_data)
    );

    // Clock generation
    // Write clock: period 10ns
    always #5 wr_clk = ~wr_clk;
    // Read clock: period 12ns (slightly different to exercise async)
    always #6 rd_clk = ~rd_clk;

    // Expected data model
    logic [W-1:0] expected_data_q [$]; // queue to track expected data

    // Task: reset both domains
    task automatic reset_all();
        wr_clk = 0;
        rd_clk = 0;
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = '0;
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
        // Clear expected queue
        expected_data_q.delete();
    endtask

    // Task: write one word
    // Drives wr_en and wr_data before posedge wr_clk, then waits for
    // the write to be accepted (full=0) and deasserts wr_en after
    // one wr_clk cycle.
    task automatic write_word(input logic [W-1:0] data);
        // Wait until not full
        do begin
            @(posedge wr_clk);
        end while (full !== 1'b0);
        // Drive write data and enable before next posedge
        wr_en = 1;
        wr_data = data;
        @(posedge wr_clk);
        wr_en = 0;
        // Update expected model after write is sampled
        expected_data_q.push_back(data);
    endtask

    // Task: read one word and check
    // Drives rd_en before posedge rd_clk when not empty, samples rd_data
    // on the same posedge (since RD_FAST=1 gives combinational data),
    // then deasserts rd_en.
    task automatic read_and_check();
        logic [W-1:0] expected;
        // Wait until not empty
        do begin
            @(posedge rd_clk);
        end while (empty !== 1'b0);
        // Drive read enable before next posedge
        rd_en = 1;
        @(posedge rd_clk);
        // Sample rd_data on this posedge (combinational path with RD_FAST=1)
        if (expected_data_q.size() == 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read when expected queue empty"); end
        end
        expected = expected_data_q.pop_front();
        if (rd_data !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch. Expected %0d, got %0d", expected, rd_data); end
        end
        rd_en = 0;
    endtask

    // Task: check empty flag
    task automatic check_empty();
        @(posedge rd_clk);
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Empty flag not asserted when FIFO should be empty"); end
        end
    endtask

    // Task: check full flag
    task automatic check_full();
        @(posedge wr_clk);
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Full flag not asserted when FIFO should be full"); end
        end
    endtask

    // Task: check not full
    task automatic check_not_full();
        @(posedge wr_clk);
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Full flag asserted when FIFO should not be full"); end
        end
    endtask

    // Task: check not empty
    task automatic check_not_empty();
        @(posedge rd_clk);
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Empty flag asserted when FIFO should not be empty"); end
        end
    endtask

    // Task: fill FIFO completely (DP writes)
    task automatic fill_fifo();
        for (int i = 0; i < DP; i++) begin
            write_word(i);
        end
    endtask

    // Task: drain FIFO completely (DP reads)
    task automatic drain_fifo();
        for (int i = 0; i < DP; i++) begin
            read_and_check();
        end
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_POINTER_WRAPAROUND tests...");

        // Initialize
        reset_all();

        // Check initial empty
        check_empty();

        // ------------------------------------------------------------
        // Scenario: write_count_normal
        // Write DP words, read DP words, no wraparound
        // ------------------------------------------------------------
        $display("Test: write_count_normal");
        fill_fifo();
        check_full();
        drain_fifo();
        check_empty();

        // ------------------------------------------------------------
        // Scenario: read_count_normal
        // Write DP words, read some, write more, read all
        // ------------------------------------------------------------
        $display("Test: read_count_normal");
        // Write 2 words
        write_word(8'hAA);
        write_word(8'hBB);
        // Read 1 word
        read_and_check(); // 0xAA
        // Write 2 more words
        write_word(8'hCC);
        write_word(8'hDD);
        // Now FIFO has 3 words: BB, CC, DD
        // Read all 3
        read_and_check(); // 0xBB
        read_and_check(); // 0xCC
        read_and_check(); // 0xDD
        check_empty();

        // ------------------------------------------------------------
        // Scenario: write_count_wrapped
        // Write DP words, read some, write more causing write pointer wraparound
        // ------------------------------------------------------------
        $display("Test: write_count_wrapped");
        // Fill FIFO
        fill_fifo(); // writes 0,1,2,3
        check_full();
        // Read 2 words
        read_and_check(); // 0
        read_and_check(); // 1
        // Now write 2 more words, this should cause write pointer to wrap
        write_word(8'h10);
        write_word(8'h11);
        // FIFO should be full again
        check_full();
        // Read remaining 4 words
        read_and_check(); // 2
        read_and_check(); // 3
        read_and_check(); // 0x10
        read_and_check(); // 0x11
        check_empty();

        // ------------------------------------------------------------
        // Scenario: read_count_wrapped
        // Write DP words, read all, write more, read causing read pointer wraparound
        // ------------------------------------------------------------
        $display("Test: read_count_wrapped");
        // Fill FIFO
        fill_fifo(); // writes 0,1,2,3
        check_full();
        // Read all 4
        drain_fifo();
        check_empty();
        // Write 2 words
        write_word(8'h20);
        write_word(8'h21);
        // Read 1 word
        read_and_check(); // 0x20
        // Write 2 more words
        write_word(8'h22);
        write_word(8'h23);
        // Now FIFO has 3 words: 0x21, 0x22, 0x23
        // Read all 3
        read_and_check(); // 0x21
        read_and_check(); // 0x22
        read_and_check(); // 0x23
        check_empty();

        // ------------------------------------------------------------
        // Additional corner: multiple wraparounds
        // ------------------------------------------------------------
        $display("Test: multiple wraparounds");
        // Write 3, read 2, write 3, read 4, etc.
        write_word(8'h30);
        write_word(8'h31);
        write_word(8'h32);
        read_and_check(); // 0x30
        read_and_check(); // 0x31
        write_word(8'h33);
        write_word(8'h34);
        write_word(8'h35);
        // FIFO: 0x32, 0x33, 0x34, 0x35 (full)
        check_full();
        read_and_check(); // 0x32
        read_and_check(); // 0x33
        read_and_check(); // 0x34
        read_and_check(); // 0x35
        check_empty();

        // ------------------------------------------------------------
        // Check almost full and almost empty behavior during wraparound
        // ------------------------------------------------------------
        $display("Test: afull/aempty during wraparound");
        // Fill FIFO
        fill_fifo(); // 0,1,2,3
        check_full();
        // Read 1 word
        read_and_check(); // 0
        // Now FIFO has 3 words, should be almost full (afull) if threshold is DP-1
        @(posedge wr_clk);
        if (afull !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] afull not asserted when FIFO has 3/4 entries"); end
        end
        // Read 2 more words
        read_and_check(); // 1
        read_and_check(); // 2
        // Now FIFO has 1 word, should be almost empty (aempty)
        @(posedge rd_clk);
        if (aempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] aempty not asserted when FIFO has 1/4 entries"); end
        end
        // Read last word
        read_and_check(); // 3
        check_empty();

        // ------------------------------------------------------------
        // Test full/empty flag consistency after wraparound
        // ------------------------------------------------------------
        $display("Test: full/empty consistency after wraparound");
        // Write 2, read 2, write 2, read 2 (wraparound both pointers)
        write_word(8'h40);
        write_word(8'h41);
        read_and_check(); // 0x40
        read_and_check(); // 0x41
        check_empty();
        write_word(8'h42);
        write_word(8'h43);
        read_and_check(); // 0x42
        read_and_check(); // 0x43
        check_empty();

        // All tests passed
        $display("PASS: [REQ_POINTER_WRAPAROUND]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module async_fifo_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_WRITE u_REQ_WRITE();
    tb_REQ_READ u_REQ_READ();
    tb_REQ_FULL_FLAGS u_REQ_FULL_FLAGS();
    tb_REQ_EMPTY_FLAGS u_REQ_EMPTY_FLAGS();
    tb_REQ_CLOCK_DOMAIN_SYNC u_REQ_CLOCK_DOMAIN_SYNC();
    tb_REQ_POINTER_WRAPAROUND u_REQ_POINTER_WRAPAROUND();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_WRITE.__req_done && u_REQ_READ.__req_done && u_REQ_FULL_FLAGS.__req_done && u_REQ_EMPTY_FLAGS.__req_done && u_REQ_CLOCK_DOMAIN_SYNC.__req_done && u_REQ_POINTER_WRAPAROUND.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
