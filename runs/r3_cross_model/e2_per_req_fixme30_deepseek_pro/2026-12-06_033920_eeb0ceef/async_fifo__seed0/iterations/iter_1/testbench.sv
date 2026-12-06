`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
// Testbench for async_fifo: REQ_RESET verification
// Verifies active-low reset behavior for write and read domains

module tb_REQ_RESET;
    reg __req_done = 1'b0;

    // DUT parameters (matching defaults from specification)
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

    // DUT signals
    logic                    wr_clk;
    logic                    wr_reset_n;
    logic                    wr_en;
    logic [W-1:0]            wr_data;
    logic                    full;
    logic                    afull;
    logic                    rd_clk;
    logic                    rd_reset_n;
    logic                    rd_en;
    logic                    empty;
    logic                    aempty;
    logic [W-1:0]            rd_data;

    // Clock generation
    // Write clock: 100MHz (10ns period)
    always #5 wr_clk = ~wr_clk;
    // Read clock: 75MHz (13.33ns period) - different frequency for async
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

    // Task: Apply write reset
    task automatic apply_write_reset();
        @(negedge wr_clk);
        wr_reset_n = 1'b0;
        wr_en = 1'b0;
        wr_data = '0;
        @(negedge wr_clk);
        @(negedge wr_clk);
        @(negedge wr_clk);
    endtask

    // Task: Release write reset
    task automatic release_write_reset();
        @(negedge wr_clk);
        wr_reset_n = 1'b1;
        @(negedge wr_clk);
        @(negedge wr_clk);
    endtask

    // Task: Apply read reset
    task automatic apply_read_reset();
        @(negedge rd_clk);
        rd_reset_n = 1'b0;
        rd_en = 1'b0;
        @(negedge rd_clk);
        @(negedge rd_clk);
        @(negedge rd_clk);
    endtask

    // Task: Release read reset
    task automatic release_read_reset();
        @(negedge rd_clk);
        rd_reset_n = 1'b1;
        @(negedge rd_clk);
        @(negedge rd_clk);
    endtask

    // Task: Apply both resets simultaneously
    task automatic apply_both_resets();
        fork
            begin
                @(negedge wr_clk);
                wr_reset_n = 1'b0;
                wr_en = 1'b0;
                wr_data = '0;
                repeat (3) @(negedge wr_clk);
            end
            begin
                @(negedge rd_clk);
                rd_reset_n = 1'b0;
                rd_en = 1'b0;
                repeat (3) @(negedge rd_clk);
            end
        join
    endtask

    // Task: Release both resets
    task automatic release_both_resets();
        fork
            begin
                @(negedge wr_clk);
                wr_reset_n = 1'b1;
                repeat (2) @(negedge wr_clk);
            end
            begin
                @(negedge rd_clk);
                rd_reset_n = 1'b1;
                repeat (2) @(negedge rd_clk);
            end
        join
    endtask

    // Task: Wait for N write clock cycles
    task automatic wait_wr_cycles(int n);
        repeat (n) @(negedge wr_clk);
    endtask

    // Task: Wait for N read clock cycles
    task automatic wait_rd_cycles(int n);
        repeat (n) @(negedge rd_clk);
    endtask

    // Task: Write one word to FIFO
    task automatic write_word(input logic [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1'b1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 1'b0;
        wr_data = '0;
    endtask

    // Task: Read one word from FIFO, return data
    task automatic read_word(output logic [W-1:0] data);
        @(negedge rd_clk);
        rd_en = 1'b1;
        @(negedge rd_clk);
        data = rd_data;
        rd_en = 1'b0;
    endtask

    // Task: Check write domain reset state
    task automatic check_write_reset_state();
        // After write reset, full should be 0, afull should be 0
        // (FIFO is empty after reset, not full)
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Write reset: full should be 0, got %b", full); end
        end
        if (afull !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Write reset: afull should be 0, got %b", afull); end
        end
    endtask

    // Task: Check read domain reset state
    task automatic check_read_reset_state();
        // After read reset, empty should be 1, aempty should be 1
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Read reset: empty should be 1, got %b", empty); end
        end
        if (aempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Read reset: aempty should be 1, got %b", aempty); end
        end
    endtask

    // Task: Check both domains after both resets released
    task automatic check_both_released_state();
        // After both resets released, FIFO should be empty
        // empty = 1, aempty = 1, full = 0, afull = 0
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Both released: empty should be 1, got %b", empty); end
        end
        if (aempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Both released: aempty should be 1, got %b", aempty); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Both released: full should be 0, got %b", full); end
        end
        if (afull !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Both released: afull should be 0, got %b", afull); end
        end
    endtask

    // Task: Verify FIFO functional after reset (write then read)
    task automatic verify_post_reset_functionality();
        logic [W-1:0] test_data;
        logic [W-1:0] read_back;
        
        test_data = 8'hA5;
        
        // Write one word
        write_word(test_data);
        
        // Wait for synchronization
        wait_rd_cycles(5);
        
        // Check empty deasserted after write
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Post-reset: empty should be 0 after write, got %b", empty); end
        end
        
        // Read the word back
        read_word(read_back);
        
        // Check data matches
        if (read_back !== test_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Post-reset: read data mismatch. Expected %h, got %h", test_data, read_back); end
        end
        
        // Check empty reasserted after read
        wait_rd_cycles(2);
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Post-reset: empty should be 1 after read, got %b", empty); end
        end
    endtask

    // ============================================
    // Main test sequence
    // ============================================
    initial begin
        // Initialize clocks
        wr_clk = 1'b0;
        rd_clk = 1'b0;
        
        // Initialize control signals to inactive
        wr_reset_n = 1'b1;
        wr_en = 1'b0;
        wr_data = '0;
        rd_reset_n = 1'b1;
        rd_en = 1'b0;
        
        // Apply global reset first to initialize all internal state
        // Both domains must be reset before any outputs are valid
        apply_both_resets();
        release_both_resets();
        
        // Wait for synchronization after global reset
        wait_wr_cycles(5);
        wait_rd_cycles(5);
        
        $display("========================================");
        $display("TEST: REQ_RESET - Reset Verification");
        $display("========================================");
        
        // --------------------------------------------------
        // Scenario 1: Write reset only (read domain already initialized)
        // --------------------------------------------------
        $display("--- Scenario 1: Write reset only ---");
        
        // Apply write reset while read domain remains active
        apply_write_reset();
        
        // Check write domain reset state
        check_write_reset_state();
        
        // Release write reset
        release_write_reset();
        
        // Wait for synchronization
        wait_wr_cycles(5);
        wait_rd_cycles(5);
        
        // Check both domains after write reset release
        check_both_released_state();
        
        $display("  Write reset scenario PASSED");
        
        // --------------------------------------------------
        // Scenario 2: Read reset only (write domain already initialized)
        // --------------------------------------------------
        $display("--- Scenario 2: Read reset only ---");
        
        // Apply read reset while write domain remains active
        apply_read_reset();
        
        // Check read domain reset state
        check_read_reset_state();
        
        // Release read reset
        release_read_reset();
        
        // Wait for synchronization
        wait_wr_cycles(5);
        wait_rd_cycles(5);
        
        // Check both domains after read reset release
        check_both_released_state();
        
        $display("  Read reset scenario PASSED");
        
        // --------------------------------------------------
        // Scenario 3: Both resets simultaneously
        // --------------------------------------------------
        $display("--- Scenario 3: Both resets simultaneously ---");
        
        // Apply both resets at the same time
        apply_both_resets();
        
        // Check write domain reset state
        check_write_reset_state();
        
        // Check read domain reset state
        check_read_reset_state();
        
        // Release both resets
        release_both_resets();
        
        // Wait for synchronization
        wait_wr_cycles(5);
        wait_rd_cycles(5);
        
        // Check both domains after both resets released
        check_both_released_state();
        
        $display("  Both resets scenario PASSED");
        
        // --------------------------------------------------
        // Scenario 4: Write reset while FIFO has data
        // --------------------------------------------------
        $display("--- Scenario 4: Write reset while FIFO has data ---");
        
        // First, write some data to fill FIFO partially
        write_word(8'h11);
        write_word(8'h22);
        
        // Wait for synchronization
        wait_rd_cycles(5);
        
        // Verify FIFO is not empty
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Pre-reset: empty should be 0 after writes, got %b", empty); end
        end
        
        // Apply write reset
        apply_write_reset();
        
        // Check write domain reset state
        check_write_reset_state();
        
        // Release write reset
        release_write_reset();
        
        // Wait for synchronization
        wait_wr_cycles(5);
        wait_rd_cycles(5);
        
        // After write reset, the write pointer is reset to 0
        // The read pointer still points to where it was
        // This may cause the FIFO to appear empty (if read pointer caught up)
        // or have some data (if read pointer hasn't caught up)
        // The key check: full and afull should be 0 after write reset
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Write reset with data: full should be 0, got %b", full); end
        end
        if (afull !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Write reset with data: afull should be 0, got %b", afull); end
        end
        
        $display("  Write reset with data scenario PASSED");
        
        // --------------------------------------------------
        // Scenario 5: Read reset while FIFO has data
        // --------------------------------------------------
        $display("--- Scenario 5: Read reset while FIFO has data ---");
        
        // Reset everything first to start clean
        apply_both_resets();
        release_both_resets();
        wait_wr_cycles(5);
        wait_rd_cycles(5);
        
        // Write some data
        write_word(8'h33);
        write_word(8'h44);
        
        // Wait for synchronization
        wait_rd_cycles(5);
        
        // Verify FIFO is not empty
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Pre-read-reset: empty should be 0 after writes, got %b", empty); end
        end
        
        // Apply read reset
        apply_read_reset();
        
        // Check read domain reset state
        check_read_reset_state();
        
        // Release read reset
        release_read_reset();
        
        // Wait for synchronization
        wait_wr_cycles(5);
        wait_rd_cycles(5);
        
        // After read reset, the read pointer is reset to 0
        // The write pointer still points to where it was
        // The FIFO should appear not empty (since write pointer > read pointer)
        // empty should be 0, aempty should be 0
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Read reset with data: empty should be 0, got %b", empty); end
        end
        if (aempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Read reset with data: aempty should be 0, got %b", aempty); end
        end
        
        $display("  Read reset with data scenario PASSED");
        
        // --------------------------------------------------
        // Scenario 6: Verify functionality after reset sequence
        // --------------------------------------------------
        $display("--- Scenario 6: Post-reset functionality check ---");
        
        // Apply both resets to start clean
        apply_both_resets();
        release_both_resets();
        wait_wr_cycles(5);
        wait_rd_cycles(5);
        
        // Verify post-reset functionality
        verify_post_reset_functionality();
        
        $display("  Post-reset functionality check PASSED");
        
        // --------------------------------------------------
        // Scenario 7: Multiple reset assertions
        // --------------------------------------------------
        $display("--- Scenario 7: Multiple reset assertions ---");
        
        // Assert and release write reset multiple times
        for (int i = 0; i < 3; i++) begin
            apply_write_reset();
            check_write_reset_state();
            release_write_reset();
            wait_wr_cycles(3);
        end
        
        // Assert and release read reset multiple times
        for (int i = 0; i < 3; i++) begin
            apply_read_reset();
            check_read_reset_state();
            release_read_reset();
            wait_rd_cycles(3);
        end
        
        // Final state check
        wait_wr_cycles(5);
        wait_rd_cycles(5);
        check_both_released_state();
        
        $display("  Multiple reset assertions scenario PASSED");
        
        // --------------------------------------------------
        // All tests passed
        // --------------------------------------------------
        $display("========================================");
        $display("PASS: [REQ_RESET]");
        $display("========================================");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Simulation timeout - tests did not complete"); end
    end

endmodule

// ===== Requirement Group: REQ_WRITE =====
// Testbench for REQ_WRITE: Verify write operations in async_fifo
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
    reg [AW-1:0]    expected_wr_ptr;
    reg [AW-1:0]    expected_rd_ptr;
    reg             expected_full;
    reg             expected_empty;

    // Clock generation
    localparam WR_CLK_PERIOD = 10;
    localparam RD_CLK_PERIOD = 13;  // Different period for async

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
    initial wr_clk = 0;
    always #(WR_CLK_PERIOD/2) wr_clk = ~wr_clk;

    initial rd_clk = 0;
    always #(RD_CLK_PERIOD/2) rd_clk = ~rd_clk;

    // Task: Initialize expected state
    task init_expected_state();
        integer i;
        begin
            expected_wr_ptr = 0;
            expected_rd_ptr = 0;
            expected_full = 0;
            expected_empty = 1;
            for (i = 0; i < DP; i = i + 1) begin
                expected_mem[i] = 0;
            end
        end
    endtask

    // Task: Apply write reset
    task apply_wr_reset();
        begin
            wr_reset_n = 0;
            wr_en = 0;
            wr_data = 0;
            @(posedge wr_clk);
            @(negedge wr_clk);
            wr_reset_n = 1;
            @(posedge wr_clk);
            @(negedge wr_clk);
            init_expected_state();
        end
    endtask

    // Task: Apply read reset
    task apply_rd_reset();
        begin
            rd_reset_n = 0;
            rd_en = 0;
            @(posedge rd_clk);
            @(negedge rd_clk);
            rd_reset_n = 1;
            @(posedge rd_clk);
            @(negedge rd_clk);
        end
    endtask

    // Task: Apply full reset (both domains)
    task apply_full_reset();
        begin
            wr_clk = 0;
            rd_clk = 0;
            wr_reset_n = 0;
            rd_reset_n = 0;
            wr_en = 0;
            rd_en = 0;
            wr_data = 0;
            repeat(5) @(posedge wr_clk);
            repeat(5) @(posedge rd_clk);
            wr_reset_n = 1;
            rd_reset_n = 1;
            repeat(2) @(posedge wr_clk);
            repeat(2) @(posedge rd_clk);
            init_expected_state();
        end
    endtask

    // Task: Perform a write operation and update expected state
    // Only writes if DUT full signal is low at the sampling edge
    task do_write(input [W-1:0] data);
        reg dut_full_at_edge;
        begin
            // Drive write signals before clock edge
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(posedge wr_clk);
            // Sample DUT full at the posedge where write would occur
            dut_full_at_edge = full;
            @(negedge wr_clk);
            wr_en = 0;
            // Update expected state only if DUT was not full
            if (!dut_full_at_edge) begin
                expected_mem[expected_wr_ptr] = data;
                expected_wr_ptr = expected_wr_ptr + 1;
                if (expected_wr_ptr == DP)
                    expected_wr_ptr = 0;
                // Update full/empty flags
                if (expected_wr_ptr == expected_rd_ptr)
                    expected_full = 1;
                expected_empty = 0;
            end
        end
    endtask

    // Task: Perform a read operation and update expected state
    task do_read();
        reg [W-1:0] read_val;
        reg dut_empty_at_edge;
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            dut_empty_at_edge = empty;
            @(negedge rd_clk);
            rd_en = 0;
            if (!dut_empty_at_edge) begin
                read_val = expected_mem[expected_rd_ptr];
                expected_rd_ptr = expected_rd_ptr + 1;
                if (expected_rd_ptr == DP)
                    expected_rd_ptr = 0;
                expected_full = 0;
                if (expected_rd_ptr == expected_wr_ptr)
                    expected_empty = 1;
            end
        end
    endtask

    // Task: Wait for synchronization to settle
    task wait_sync();
        begin
            repeat(10) @(posedge wr_clk);
            repeat(10) @(posedge rd_clk);
        end
    endtask

    // Task: Check that FIFO is empty after reset
    task check_empty_after_reset();
        begin
            wait_sync();
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should be empty after reset, empty=%b", empty); end
            end
            if (full !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be full after reset, full=%b", full); end
            end
        end
    endtask

    // Task: Read and verify data from FIFO
    task read_and_verify(input [W-1:0] expected_data);
        reg [W-1:0] actual_data;
        reg dut_empty_at_edge;
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            actual_data = rd_data;
            dut_empty_at_edge = empty;
            @(negedge rd_clk);
            rd_en = 0;
            if (dut_empty_at_edge) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Attempted read from empty FIFO"); end
            end
            if (actual_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Read data mismatch. Expected=0x%0h, Got=0x%0h",
                       expected_data, actual_data); end
            end
            // Update expected state
            expected_rd_ptr = expected_rd_ptr + 1;
            if (expected_rd_ptr == DP)
                expected_rd_ptr = 0;
            expected_full = 0;
            if (expected_rd_ptr == expected_wr_ptr)
                expected_empty = 1;
        end
    endtask

    // ============================================
    // Test: write_zero
    // Description: Write zero value to FIFO and verify
    // ============================================
    task test_write_zero();
        begin
            $display("Running test_write_zero...");
            apply_full_reset();
            check_empty_after_reset();

            // Write zero
            do_write(8'h00);
            wait_sync();

            // Verify by reading back
            read_and_verify(8'h00);

            $display("PASS: test_write_zero");
        end
    endtask

    // ============================================
    // Test: write_nonzero
    // Description: Write non-zero values to FIFO
    // ============================================
    task test_write_nonzero();
        integer i;
        reg [W-1:0] test_data;
        begin
            $display("Running test_write_nonzero...");
            apply_full_reset();
            check_empty_after_reset();

            // Write several non-zero values
            for (i = 0; i < DP; i = i + 1) begin
                test_data = 8'hA5 + i;
                do_write(test_data);
            end
            wait_sync();

            // Read back and verify all values
            for (i = 0; i < DP; i = i + 1) begin
                test_data = 8'hA5 + i;
                read_and_verify(test_data);
            end

            // Verify FIFO is empty after reading all
            wait_sync();
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should be empty after reading all entries, empty=%b", empty); end
            end

            $display("PASS: test_write_nonzero");
        end
    endtask

    // ============================================
    // Test: write_disabled
    // Description: Verify that disabled writes do not
    //              store data or advance write pointer
    // ============================================
    task test_write_disabled();
        reg [W-1:0] first_data;
        reg [W-1:0] second_data;
        begin
            $display("Running test_write_disabled...");
            apply_full_reset();
            check_empty_after_reset();

            // Write first value
            first_data = 8'h3C;
            do_write(first_data);
            wait_sync();

            // Attempt disabled write (wr_en=0)
            @(negedge wr_clk);
            wr_en = 0;
            wr_data = 8'hFF;  // This should NOT be written
            @(posedge wr_clk);
            @(negedge wr_clk);
            wait_sync();

            // Write second value (should go to next location)
            second_data = 8'h5A;
            do_write(second_data);
            wait_sync();

            // Read back: first value should be first_data, not the disabled write data
            read_and_verify(first_data);
            read_and_verify(second_data);

            // Verify FIFO is empty
            wait_sync();
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should be empty after reading all entries, empty=%b", empty); end
            end

            $display("PASS: test_write_disabled");
        end
    endtask

    // ============================================
    // Test: write_last_address
    // Description: Write to the last address of FIFO
    //              and verify wrap-around behavior
    // ============================================
    task test_write_last_address();
        integer i;
        reg [W-1:0] test_data;
        begin
            $display("Running test_write_last_address...");
            apply_full_reset();
            check_empty_after_reset();

            // Fill FIFO completely
            for (i = 0; i < DP; i = i + 1) begin
                test_data = 8'h10 + i;
                do_write(test_data);
            end
            wait_sync();

            // Verify FIFO is full
            if (full !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should be full after writing DP entries, full=%b", full); end
            end

            // Read one entry to make room
            read_and_verify(8'h10);
            wait_sync();

            // Write to the last address (which should be the one just freed)
            test_data = 8'hFF;
            do_write(test_data);
            wait_sync();

            // Read back remaining entries
            // Expected order: 8'h11, 8'h12, 8'h13, 8'hFF
            read_and_verify(8'h11);
            read_and_verify(8'h12);
            read_and_verify(8'h13);
            read_and_verify(8'hFF);

            // Verify FIFO is empty
            wait_sync();
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should be empty after reading all entries, empty=%b", empty); end
            end

            $display("PASS: test_write_last_address");
        end
    endtask

    // ============================================
    // Additional test: Write to full FIFO
    // Description: Verify that writing to a full FIFO
    //              does not corrupt data
    // ============================================
    task test_write_to_full();
        integer i;
        reg [W-1:0] test_data;
        reg dut_full_before_write;
        begin
            $display("Running test_write_to_full...");
            apply_full_reset();
            check_empty_after_reset();

            // Fill FIFO completely
            for (i = 0; i < DP; i = i + 1) begin
                test_data = 8'h20 + i;
                do_write(test_data);
            end
            wait_sync();

            // Verify FIFO is full
            if (full !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should be full, full=%b", full); end
            end

            // Sample DUT full before attempting illegal write
            @(negedge wr_clk);
            dut_full_before_write = full;
            wr_en = 1;
            wr_data = 8'hFF;  // This should NOT be written
            @(posedge wr_clk);
            @(negedge wr_clk);
            wr_en = 0;
            wait_sync();

            // Verify that DUT was full before the write attempt
            if (dut_full_before_write !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] DUT full signal was not asserted before write to full FIFO"); end
            end

            // Read back all entries - should be original data, not 0xFF
            for (i = 0; i < DP; i = i + 1) begin
                test_data = 8'h20 + i;
                read_and_verify(test_data);
            end

            // Verify FIFO is empty
            wait_sync();
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should be empty after reading all entries, empty=%b", empty); end
            end

            $display("PASS: test_write_to_full");
        end
    endtask

    // ============================================
    // Additional test: Write pointer wrap-around
    // Description: Verify write pointer wraps correctly
    // ============================================
    task test_write_pointer_wrap();
        integer i;
        reg [W-1:0] test_data;
        begin
            $display("Running test_write_pointer_wrap...");
            apply_full_reset();
            check_empty_after_reset();

            // Write and read multiple times to exercise wrap-around
            for (i = 0; i < DP * 3; i = i + 1) begin
                test_data = 8'h30 + (i % 256);
                do_write(test_data);
                wait_sync();
                read_and_verify(test_data);
                wait_sync();
            end

            // Verify FIFO is empty
            wait_sync();
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should be empty, empty=%b", empty); end
            end

            $display("PASS: test_write_pointer_wrap");
        end
    endtask

    // ============================================
    // Main test sequence
    // ============================================
    initial begin
        $display("========================================");
        $display("Starting REQ_WRITE tests for async_fifo");
        $display("========================================");

        // Run all tests
        test_write_zero();
        test_write_nonzero();
        test_write_disabled();
        test_write_last_address();
        test_write_to_full();
        test_write_pointer_wrap();

        $display("========================================");
        $display("PASS: [REQ_WRITE]");
        $display("ALL TESTS PASSED");
        $display("========================================");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Simulation timeout - tests did not complete"); end
    end

endmodule

// ===== Requirement Group: REQ_FULL_FLAGS =====
// Testbench for async_fifo: REQ_FULL_FLAGS verification
// Covers full_asserted, full_deasserted, almost_full, not_almost_full

module tb_REQ_FULL_FLAGS;
    reg __req_done = 1'b0;

    // DUT parameters (matching default values from specification)
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = 2;  // DP=4 => AW=2

    // Derived constants
    localparam FULL_THRESHOLD = FULL_DP;       // 4 entries for full
    localparam AFULL_THRESHOLD = FULL_DP - 1;  // 3 entries for almost full

    // Clock periods
    localparam WR_CLK_PERIOD = 10;
    localparam RD_CLK_PERIOD = 15;

    // DUT signals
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

    // Testbench state
    integer wr_count;       // Number of words written
    integer rd_count;       // Number of words read
    integer fifo_occupancy; // Expected occupancy
    logic [W-1:0] expected_data [$]; // Expected data queue

    // Instantiate DUT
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

    // Task: Apply write reset
    task automatic wr_reset();
        wr_reset_n = 0;
        wr_en = 0;
        wr_data = 0;
        @(posedge wr_clk);
        @(posedge wr_clk);
        wr_reset_n = 1;
        @(posedge wr_clk);
    endtask

    // Task: Apply read reset
    task automatic rd_reset();
        rd_reset_n = 0;
        rd_en = 0;
        @(posedge rd_clk);
        @(posedge rd_clk);
        rd_reset_n = 1;
        @(posedge rd_clk);
    endtask

    // Task: Perform a write operation (only when not full)
    task automatic do_write(input logic [W-1:0] data);
        // Wait until full is deasserted before writing
        while (full !== 1'b0) begin
            @(posedge wr_clk);
        end
        @(posedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(posedge wr_clk);
        wr_en = 0;
        wr_count++;
        fifo_occupancy++;
        expected_data.push_back(data);
    endtask

    // Task: Perform a read operation (only when not empty)
    task automatic do_read();
        logic [W-1:0] expected_val;
        // Wait until empty is deasserted before reading
        while (empty !== 1'b0) begin
            @(posedge rd_clk);
        end
        @(posedge rd_clk);
        rd_en = 1;
        @(posedge rd_clk);
        rd_en = 0;
        rd_count++;
        fifo_occupancy--;
        expected_val = expected_data.pop_front();
        // Check read data after a small delay for output to settle
        #(RD_CLK_PERIOD/4);
        if (rd_data !== expected_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] Read data mismatch. Expected %0d, got %0d",
                   expected_val, rd_data); end
        end
    endtask

    // Task: Wait for synchronization (allow flags to propagate across domains)
    task automatic wait_sync();
        // Wait enough cycles for Gray code sync (2-stage synchronizer + logic)
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
    endtask

    // Task: Check full flag is asserted
    task automatic check_full_asserted();
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] Full flag not asserted when FIFO should be full. Occupancy=%0d",
                   fifo_occupancy); end
        end
    endtask

    // Task: Check full flag is deasserted
    task automatic check_full_deasserted();
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] Full flag not deasserted when FIFO should not be full. Occupancy=%0d",
                   fifo_occupancy); end
        end
    endtask

    // Task: Check almost full flag is asserted
    task automatic check_afull_asserted();
        if (afull !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] Almost full flag not asserted when occupancy >= threshold. Occupancy=%0d",
                   fifo_occupancy); end
        end
    endtask

    // Task: Check almost full flag is deasserted
    task automatic check_afull_deasserted();
        if (afull !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] Almost full flag not deasserted when occupancy < threshold. Occupancy=%0d",
                   fifo_occupancy); end
        end
    endtask

    // Main test sequence
    initial begin
        integer i;
        logic [W-1:0] test_data;

        // Initialize counters and queues
        wr_count = 0;
        rd_count = 0;
        fifo_occupancy = 0;
        expected_data = {};

        // Apply resets
        wr_reset();
        rd_reset();

        // Wait for synchronization after reset
        wait_sync();

        // Verify initial state: not full, not almost full
        check_full_deasserted();
        check_afull_deasserted();

        // ============================================
        // Test 1: Fill FIFO to almost full threshold
        // ============================================
        $display("Test 1: Fill to almost full threshold (occupancy = %0d)", AFULL_THRESHOLD);

        for (i = 0; i < AFULL_THRESHOLD; i++) begin
            test_data = i + 1;
            do_write(test_data);
        end

        // Wait for flags to update across domains
        wait_sync();

        // Check: almost full should be asserted, full should not
        check_afull_asserted();
        check_full_deasserted();

        // ============================================
        // Test 2: Fill FIFO to full
        // ============================================
        $display("Test 2: Fill to full (occupancy = %0d)", FULL_THRESHOLD);

        // Write one more to reach full (do_write waits for full=0 before writing)
        test_data = 8'hAA;
        do_write(test_data);

        // Wait for flags to update
        wait_sync();

        // Check: full should be asserted, almost full should remain asserted
        check_full_asserted();
        check_afull_asserted();

        // ============================================
        // Test 3: Attempt write when full (should be blocked)
        // ============================================
        $display("Test 3: Attempt write when full");

        // Verify full is asserted before attempting blocked write
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] Full flag not asserted before blocked write test. Occupancy=%0d",
                   fifo_occupancy); end
        end

        // Try to write while full - DUT should ignore this
        @(posedge wr_clk);
        wr_en = 1;
        wr_data = 8'hFF;
        @(posedge wr_clk);
        wr_en = 0;

        // Occupancy should not change (write blocked)
        // Full flag should remain asserted
        wait_sync();
        check_full_asserted();

        // ============================================
        // Test 4: Read one word to deassert full
        // ============================================
        $display("Test 4: Read one word to deassert full");

        do_read();

        // Wait for flags to update
        wait_sync();

        // Check: full should be deasserted, almost full should remain asserted
        check_full_deasserted();
        check_afull_asserted();

        // ============================================
        // Test 5: Read until almost full deasserts
        // ============================================
        $display("Test 5: Read until almost full deasserts");

        // Current occupancy is AFULL_THRESHOLD (3)
        // Read one more to go below threshold
        do_read();

        // Wait for flags to update
        wait_sync();

        // Check: almost full should be deasserted, full should remain deasserted
        check_afull_deasserted();
        check_full_deasserted();

        // ============================================
        // Test 6: Fill to full again, then read all
        // ============================================
        $display("Test 6: Fill to full again, then read all");

        // Fill to full
        for (i = 0; i < FULL_THRESHOLD - fifo_occupancy; i++) begin
            test_data = 8'h10 + i;
            do_write(test_data);
        end

        wait_sync();
        check_full_asserted();
        check_afull_asserted();

        // Read all entries
        while (fifo_occupancy > 0) begin
            do_read();
        end

        wait_sync();
        check_full_deasserted();
        check_afull_deasserted();

        // ============================================
        // Test 7: Rapid write/read to exercise flags
        // ============================================
        $display("Test 7: Rapid write/read sequence");

        // Write 2 entries
        for (i = 0; i < 2; i++) begin
            test_data = 8'h20 + i;
            do_write(test_data);
        end
        wait_sync();
        check_full_deasserted();
        check_afull_deasserted();

        // Write 1 more to reach almost full
        test_data = 8'h23;
        do_write(test_data);
        wait_sync();
        check_afull_asserted();
        check_full_deasserted();

        // Read 1 to go below almost full
        do_read();
        wait_sync();
        check_afull_deasserted();

        // Write 1 to reach almost full again
        test_data = 8'h24;
        do_write(test_data);
        wait_sync();
        check_afull_asserted();

        // Write 1 to reach full
        test_data = 8'h25;
        do_write(test_data);
        wait_sync();
        check_full_asserted();
        check_afull_asserted();

        // Read 2 to go below almost full
        do_read();
        do_read();
        wait_sync();
        check_full_deasserted();
        check_afull_deasserted();

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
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
    always #5 wr_clk = ~wr_clk;  // 100 MHz write clock
    always #7 rd_clk = ~rd_clk;  // ~71.4 MHz read clock

    // Expected state tracking
    logic [W-1:0] expected_data [0:DP-1];  // Array to track expected data
    int wr_idx;   // Write index into expected_data
    int rd_idx;   // Read index into expected_data
    int fifo_count;  // Expected number of elements in FIFO

    // Task to reset both domains
    task automatic reset_all;
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        fifo_count = 0;
        wr_idx = 0;
        rd_idx = 0;
        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat (2) @(posedge wr_clk);
        repeat (2) @(posedge rd_clk);
    endtask

    // Task to write one word
    task automatic write_word(input logic [W-1:0] data);
        @(posedge wr_clk);
        wr_en <= 1;
        wr_data <= data;
        @(posedge wr_clk);
        wr_en <= 0;
        expected_data[wr_idx] = data;
        wr_idx = (wr_idx + 1) % DP;
        fifo_count++;
    endtask

    // Task to read one word
    task automatic read_word;
        @(posedge rd_clk);
        rd_en <= 1;
        @(posedge rd_clk);
        rd_en <= 0;
        if (fifo_count > 0) begin
            rd_idx = (rd_idx + 1) % DP;
            fifo_count--;
        end
    endtask

    // Task to check empty flag
    task automatic check_empty(logic expected);
        // Wait for synchronization to settle (2-stage synchronizer + margin)
        repeat (4) @(posedge rd_clk);
        if (empty !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty flag mismatch. Expected %b, got %b", expected, empty); end
        end
    endtask

    // Task to check aempty flag
    task automatic check_aempty(logic expected);
        // Wait for synchronization to settle
        repeat (4) @(posedge rd_clk);
        if (aempty !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty flag mismatch. Expected %b, got %b", expected, aempty); end
        end
    endtask

    // Task to check both empty and aempty flags
    task automatic check_empty_flags(logic expected_empty, logic expected_aempty);
        check_empty(expected_empty);
        check_aempty(expected_aempty);
    endtask

    // Task to verify read data
    task automatic check_read_data(input logic [W-1:0] expected);
        @(posedge rd_clk);
        if (rd_data !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] Read data mismatch. Expected %h, got %h", expected, rd_data); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize clocks
        wr_clk = 0;
        rd_clk = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        fifo_count = 0;
        wr_idx = 0;
        rd_idx = 0;

        // Reset the DUT
        reset_all();

        // ============================================
        // Test 1: empty_asserted - After reset, FIFO should be empty
        // ============================================
        $display("Test 1: empty_asserted - Checking empty after reset");
        check_empty_flags(1'b1, 1'b1);  // empty=1, aempty=1

        // ============================================
        // Test 2: empty_deasserted - Write one word, empty should deassert
        // ============================================
        $display("Test 2: empty_deasserted - Write one word, check empty deasserts");
        write_word(8'hA5);
        check_empty_flags(1'b0, 1'b1);  // empty=0, aempty=1 (1 element, almost empty)

        // ============================================
        // Test 3: almost_empty - Write second word, aempty should deassert
        // ============================================
        $display("Test 3: almost_empty - Write second word, check aempty deasserts");
        write_word(8'h5A);
        check_empty_flags(1'b0, 1'b0);  // empty=0, aempty=0 (2 elements, not almost empty)

        // ============================================
        // Test 4: not_almost_empty - Fill FIFO completely, verify flags
        // ============================================
        $display("Test 4: not_almost_empty - Fill FIFO, verify flags remain deasserted");
        write_word(8'h11);
        write_word(8'h22);
        // FIFO is now full (4 elements)
        check_empty_flags(1'b0, 1'b0);  // empty=0, aempty=0

        // ============================================
        // Test 5: Read until almost empty again
        // ============================================
        $display("Test 5: Read until almost empty");
        read_word();  // 3 elements left
        check_empty_flags(1'b0, 1'b0);  // empty=0, aempty=0
        check_read_data(8'hA5);

        read_word();  // 2 elements left
        check_empty_flags(1'b0, 1'b0);  // empty=0, aempty=0
        check_read_data(8'h5A);

        read_word();  // 1 element left
        check_empty_flags(1'b0, 1'b1);  // empty=0, aempty=1 (almost empty)
        check_read_data(8'h11);

        // ============================================
        // Test 6: Read last word, empty should assert
        // ============================================
        $display("Test 6: Read last word, check empty asserts");
        read_word();  // 0 elements left
        check_empty_flags(1'b1, 1'b1);  // empty=1, aempty=1
        check_read_data(8'h22);

        // ============================================
        // Test 7: Write-read-write sequence to verify flag transitions
        // ============================================
        $display("Test 7: Write-read-write sequence");
        write_word(8'h33);  // 1 element
        check_empty_flags(1'b0, 1'b1);  // empty=0, aempty=1

        write_word(8'h44);  // 2 elements
        check_empty_flags(1'b0, 1'b0);  // empty=0, aempty=0

        read_word();  // 1 element
        check_empty_flags(1'b0, 1'b1);  // empty=0, aempty=1
        check_read_data(8'h33);

        write_word(8'h55);  // 2 elements
        check_empty_flags(1'b0, 1'b0);  // empty=0, aempty=0

        read_word();  // 1 element
        check_empty_flags(1'b0, 1'b1);  // empty=0, aempty=1
        check_read_data(8'h44);

        read_word();  // 0 elements
        check_empty_flags(1'b1, 1'b1);  // empty=1, aempty=1
        check_read_data(8'h55);

        // ============================================
        // Test 8: Verify empty flag prevents read (read while empty)
        // ============================================
        $display("Test 8: Read while empty - verify empty stays asserted");
        // Attempt a read while empty (rd_en asserted but FIFO empty)
        @(posedge rd_clk);
        rd_en <= 1;
        @(posedge rd_clk);
        rd_en <= 0;
        // Empty should remain asserted
        check_empty_flags(1'b1, 1'b1);

        // ============================================
        // Test 9: Rapid write/read toggling near empty boundary
        // ============================================
        $display("Test 9: Rapid toggling near empty boundary");
        write_word(8'h66);  // 1 element
        check_empty_flags(1'b0, 1'b1);

        read_word();  // 0 elements
        check_empty_flags(1'b1, 1'b1);
        check_read_data(8'h66);

        write_word(8'h77);  // 1 element
        check_empty_flags(1'b0, 1'b1);

        write_word(8'h88);  // 2 elements
        check_empty_flags(1'b0, 1'b0);

        read_word();  // 1 element
        check_empty_flags(1'b0, 1'b1);
        check_read_data(8'h77);

        read_word();  // 0 elements
        check_empty_flags(1'b1, 1'b1);
        check_read_data(8'h88);

        // ============================================
        // Test 10: Reset during operation, verify empty flags after reset
        // ============================================
        $display("Test 10: Reset during operation");
        write_word(8'h99);
        write_word(8'hAA);
        check_empty_flags(1'b0, 1'b0);  // 2 elements

        // Apply reset
        reset_all();
        check_empty_flags(1'b1, 1'b1);  // Should be empty after reset

        // All tests passed
        $display("PASS: [REQ_EMPTY_FLAGS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_CLOCK_DOMAIN_SYNC =====
// Testbench for async_fifo: REQ_CLOCK_DOMAIN_SYNC
// Verifies Gray-coded pointer synchronization across clock domains
// and conversion back to binary.

module tb_REQ_CLOCK_DOMAIN_SYNC;
    reg __req_done = 1'b0;

    // DUT parameters (matching default values from specification)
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

    // Clock periods
    localparam WR_CLK_PERIOD = 10;
    localparam RD_CLK_PERIOD = 13; // Different period to exercise async behavior

    // DUT signals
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

    // Instantiate DUT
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

    // Expected state tracking
    logic [W-1:0] expected_fifo [0:DP-1];
    logic [AW:0] expected_wr_ptr; // binary write pointer (extended for count)
    logic [AW:0] expected_rd_ptr; // binary read pointer (extended for count)

    // Helper function: binary to Gray code
    function automatic logic [AW:0] bin2gray(input logic [AW:0] bin);
        return bin ^ (bin >> 1);
    endfunction

    // Helper function: Gray to binary
    function automatic logic [AW:0] gray2bin(input logic [AW:0] gray);
        logic [AW:0] bin;
        integer i;
        bin[AW] = gray[AW];
        for (i = AW-1; i >= 0; i--) begin
            bin[i] = bin[i+1] ^ gray[i];
        end
        return bin;
    endfunction

    // Task: apply write reset
    task automatic apply_wr_reset();
        @(negedge wr_clk);
        wr_reset_n = 0;
        wr_en = 0;
        wr_data = '0;
        @(negedge wr_clk);
        wr_reset_n = 1;
        @(negedge wr_clk);
    endtask

    // Task: apply read reset
    task automatic apply_rd_reset();
        @(negedge rd_clk);
        rd_reset_n = 0;
        rd_en = 0;
        @(negedge rd_clk);
        rd_reset_n = 1;
        @(negedge rd_clk);
    endtask

    // Task: perform a write operation
    // Drives wr_en and wr_data on negedge, deasserts on next negedge
    task automatic do_write(input logic [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
        // Update expected state: write to current pointer location, then increment
        expected_fifo[expected_wr_ptr[AW-1:0]] = data;
        expected_wr_ptr = expected_wr_ptr + 1;
    endtask

    // Task: perform a read operation
    // Asserts rd_en on negedge, samples rd_data on the following negedge
    // (while rd_en is still high), then deasserts rd_en on the next negedge.
    task automatic do_read(output logic [W-1:0] data);
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        // Sample data while rd_en is asserted, before deasserting
        data = rd_data;
        @(negedge rd_clk);
        rd_en = 0;
        // Update expected state: increment read pointer
        expected_rd_ptr = expected_rd_ptr + 1;
    endtask

    // Task: wait for a number of write clock cycles
    task automatic wait_wr_cycles(input int n);
        repeat (n) @(negedge wr_clk);
    endtask

    // Task: wait for a number of read clock cycles
    task automatic wait_rd_cycles(input int n);
        repeat (n) @(negedge rd_clk);
    endtask

    // Task: check that DUT outputs match expected state after synchronization
    task automatic check_synchronization();
        logic [AW:0] expected_gray_wr_ptr;
        logic [AW:0] expected_gray_rd_ptr;
        logic [AW:0] sync_wr_ptr_bin;
        logic [AW:0] sync_rd_ptr_bin;
        logic [AW:0] dut_wr_cnt;
        logic [AW:0] dut_rd_cnt;
        logic [AW:0] wr_cnt_expected;
        logic [AW:0] rd_cnt_expected;

        // Allow time for synchronization to propagate
        // Wait enough cycles in both domains for double-flop sync
        wait_wr_cycles(4);
        wait_rd_cycles(4);

        // Read internal DUT signals via hierarchical paths
        expected_gray_wr_ptr = bin2gray(expected_wr_ptr);
        expected_gray_rd_ptr = bin2gray(expected_rd_ptr);

        // Check write-side synchronized read pointer
        sync_rd_ptr_bin = gray2bin(dut.sync_rd_ptr_1);
        if (sync_rd_ptr_bin !== expected_rd_ptr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Write-side synchronized read pointer mismatch. Expected %0d, got %0d",
                   expected_rd_ptr, sync_rd_ptr_bin); end
        end

        // Check read-side synchronized write pointer
        sync_wr_ptr_bin = gray2bin(dut.sync_wr_ptr_1);
        if (sync_wr_ptr_bin !== expected_wr_ptr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read-side synchronized write pointer mismatch. Expected %0d, got %0d",
                   expected_wr_ptr, sync_wr_ptr_bin); end
        end

        // Check Gray code conversion on write side
        if (dut.grey_wr_ptr !== expected_gray_wr_ptr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Write Gray pointer mismatch. Expected %b, got %b",
                   expected_gray_wr_ptr, dut.grey_wr_ptr); end
        end

        // Check Gray code conversion on read side
        if (dut.grey_rd_ptr !== expected_gray_rd_ptr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read Gray pointer mismatch. Expected %b, got %b",
                   expected_gray_rd_ptr, dut.grey_rd_ptr); end
        end

        // Check write count calculation
        dut_wr_cnt = dut.wr_cnt;
        wr_cnt_expected = expected_wr_ptr - sync_rd_ptr_bin;
        if (dut_wr_cnt !== wr_cnt_expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Write count mismatch. Expected %0d, got %0d",
                   wr_cnt_expected, dut_wr_cnt); end
        end

        // Check read count calculation
        dut_rd_cnt = dut.rd_cnt;
        rd_cnt_expected = sync_wr_ptr_bin - expected_rd_ptr;
        if (dut_rd_cnt !== rd_cnt_expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read count mismatch. Expected %0d, got %0d",
                   rd_cnt_expected, dut_rd_cnt); end
        end
    endtask

    // Main test sequence
    initial begin
        logic [W-1:0] read_data;
        integer i;

        // Initialize expected state
        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        for (i = 0; i < DP; i++) begin
            expected_fifo[i] = '0;
        end

        // Initialize DUT inputs
        wr_en = 0;
        wr_data = '0;
        rd_en = 0;

        // Apply resets
        fork
            apply_wr_reset();
            apply_rd_reset();
        join

        // Verify reset state: pointers should be 0
        if (dut.wr_ptr !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Write pointer not zero after reset. Got %0d", dut.wr_ptr); end
        end
        if (dut.rd_ptr !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read pointer not zero after reset. Got %0d", dut.rd_ptr); end
        end
        if (dut.grey_wr_ptr !== bin2gray('0)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Write Gray pointer not zero after reset."); end
        end
        if (dut.grey_rd_ptr !== bin2gray('0)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read Gray pointer not zero after reset."); end
        end

        $display("Reset state verified.");

        // Scenario 1: read_pointer_pending
        // Write data, then read it back, verifying pointer synchronization
        $display("Test: read_pointer_pending");
        for (i = 0; i < DP; i++) begin
            do_write(i + 1); // Write values 1,2,3,4
        end

        // Check synchronization after writes
        check_synchronization();

        // Read back all data
        for (i = 0; i < DP; i++) begin
            do_read(read_data);
            if (read_data !== expected_fifo[i]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch at index %0d. Expected %0d, got %0d",
                       i, expected_fifo[i], read_data); end
            end
        end

        // Check synchronization after reads
        check_synchronization();

        $display("read_pointer_pending scenario passed.");

        // Scenario 2: read_pointer_aligned
        // Write and read simultaneously to keep pointers aligned
        $display("Test: read_pointer_aligned");
        // Reset again to start fresh
        fork
            apply_wr_reset();
            apply_rd_reset();
        join

        // Re-initialize expected state
        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        for (i = 0; i < DP; i++) begin
            expected_fifo[i] = '0;
        end

        // Write one element, then read it back immediately
        do_write(8'hAA);
        // Wait for write to propagate
        wait_rd_cycles(3);
        do_read(read_data);
        if (read_data !== 8'hAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Aligned read data mismatch. Expected 0xAA, got 0x%0h", read_data); end
        end

        // Check synchronization when pointers are aligned (both at 1)
        check_synchronization();

        // Write and read multiple times to keep pointers moving together
        for (i = 0; i < DP*2; i++) begin
            do_write(i[W-1:0]);
            wait_rd_cycles(2);
            do_read(read_data);
            if (read_data !== i[W-1:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Aligned streaming data mismatch. Expected %0d, got %0d",
                       i, read_data); end
            end
        end

        check_synchronization();
        $display("read_pointer_aligned scenario passed.");

        // Scenario 3: write_pointer_pending
        // Write data, let read pointer catch up partially, verify sync
        $display("Test: write_pointer_pending");
        fork
            apply_wr_reset();
            apply_rd_reset();
        join

        // Re-initialize expected state
        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        for (i = 0; i < DP; i++) begin
            expected_fifo[i] = '0;
        end

        // Write multiple elements
        for (i = 0; i < DP; i++) begin
            do_write(i + 10);
        end

        // Read only half
        for (i = 0; i < DP/2; i++) begin
            do_read(read_data);
            if (read_data !== expected_fifo[i]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Partial read data mismatch. Expected %0d, got %0d",
                       expected_fifo[i], read_data); end
            end
        end

        // Check synchronization with write pointer ahead of read pointer
        check_synchronization();

        // Read remaining
        for (i = DP/2; i < DP; i++) begin
            do_read(read_data);
            if (read_data !== expected_fifo[i]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Remaining read data mismatch. Expected %0d, got %0d",
                       expected_fifo[i], read_data); end
            end
        end

        check_synchronization();
        $display("write_pointer_pending scenario passed.");

        // Scenario 4: Full FIFO synchronization
        $display("Test: Full FIFO pointer synchronization");
        fork
            apply_wr_reset();
            apply_rd_reset();
        join

        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        for (i = 0; i < DP; i++) begin
            expected_fifo[i] = '0;
        end

        // Fill FIFO completely
        for (i = 0; i < DP; i++) begin
            do_write(i + 100);
        end

        // Verify full condition and pointer sync
        wait_wr_cycles(3);
        if (!full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be full but full signal is not asserted."); end
        end
        check_synchronization();

        // Read one element
        do_read(read_data);
        if (read_data !== expected_fifo[0]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Full FIFO read data mismatch."); end
        end

        // Check that full deasserts
        wait_wr_cycles(3);
        if (full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be full after read."); end
        end
        check_synchronization();

        $display("Full FIFO synchronization passed.");

        // Scenario 5: Empty FIFO synchronization
        $display("Test: Empty FIFO pointer synchronization");
        fork
            apply_wr_reset();
            apply_rd_reset();
        join

        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        for (i = 0; i < DP; i++) begin
            expected_fifo[i] = '0;
        end

        // Verify empty condition
        wait_rd_cycles(3);
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be empty after reset."); end
        end
        check_synchronization();

        // Write one element
        do_write(8'h5A);
        wait_rd_cycles(3);
        if (empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be empty after write."); end
        end
        check_synchronization();

        // Read it back
        do_read(read_data);
        if (read_data !== 8'h5A) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Empty FIFO read data mismatch."); end
        end
        wait_rd_cycles(3);
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be empty after reading last element."); end
        end
        check_synchronization();

        $display("Empty FIFO synchronization passed.");

        // Scenario 6: Wrap-around pointer synchronization
        $display("Test: Wrap-around pointer synchronization");
        fork
            apply_wr_reset();
            apply_rd_reset();
        join

        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        for (i = 0; i < DP; i++) begin
            expected_fifo[i] = '0;
        end

        // Write and read enough to cause pointer wrap-around
        // DP=4, so after 4 writes pointer wraps
        for (i = 0; i < DP*3; i++) begin
            do_write(i + 200);
            wait_rd_cycles(2);
            do_read(read_data);
            if (read_data !== (i + 200)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Wrap-around data mismatch at iteration %0d. Expected %0d, got %0d",
                       i, i+200, read_data); end
            end
            // Check sync periodically
            if ((i % DP) == (DP-1)) begin
                check_synchronization();
            end
        end

        check_synchronization();
        $display("Wrap-around synchronization passed.");

        // Scenario 7: Almost full and almost empty synchronization
        $display("Test: Almost full/empty with pointer synchronization");
        fork
            apply_wr_reset();
            apply_rd_reset();
        join

        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        for (i = 0; i < DP; i++) begin
            expected_fifo[i] = '0;
        end

        // Write DP-1 elements (should trigger afull)
        for (i = 0; i < DP-1; i++) begin
            do_write(i + 50);
        end
        wait_wr_cycles(3);
        if (!afull) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] afull should be asserted when FIFO is almost full."); end
        end
        check_synchronization();

        // Write one more to make it full
        do_write(8'hFF);
        wait_wr_cycles(3);
        if (!full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be full."); end
        end
        check_synchronization();

        // Read one element (should trigger aempty if threshold is 1)
        do_read(read_data);
        wait_rd_cycles(3);
        check_synchronization();

        // Read remaining until almost empty
        for (i = 0; i < DP-2; i++) begin
            do_read(read_data);
        end
        wait_rd_cycles(3);
        if (!aempty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] aempty should be asserted when FIFO is almost empty."); end
        end
        check_synchronization();

        // Read last element
        do_read(read_data);
        wait_rd_cycles(3);
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be empty."); end
        end
        check_synchronization();

        $display("Almost full/empty synchronization passed.");

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Testbench timeout - simulation did not complete."); end
    end

endmodule

// ===== Requirement Group: REQ_POINTER_WRAPAROUND =====
// Testbench for REQ_POINTER_WRAPAROUND
// Verifies binary-to-Gray conversion and occupancy calculation across wraparound
module tb_REQ_POINTER_WRAPAROUND;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = 2;  // DP=4 => AW=2

    // Derived thresholds for almost-full and almost-empty
    // afull asserts when occupancy >= FULL_DP - 1 but not yet full
    // aempty asserts when occupancy <= EMPTY_DP + 1 but not yet empty
    localparam AFULL_THRESHOLD = FULL_DP - 1;
    localparam AEMPTY_THRESHOLD = EMPTY_DP + 1;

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
    // Read clock: period 14ns (asymmetric to exercise CDC)
    always #7 rd_clk = ~rd_clk;

    // Expected data model
    logic [W-1:0] expected_data_q [$];  // queue to track expected data
    int wr_count_exp;  // expected number of elements written
    int rd_count_exp;  // expected number of elements read

    // Task: apply write reset
    task automatic wr_reset();
        wr_reset_n = 1'b0;
        wr_en = 1'b0;
        wr_data = '0;
        @(posedge wr_clk);
        @(posedge wr_clk);
        wr_reset_n = 1'b1;
        @(posedge wr_clk);
    endtask

    // Task: apply read reset
    task automatic rd_reset();
        rd_reset_n = 1'b0;
        rd_en = 1'b0;
        @(posedge rd_clk);
        @(posedge rd_clk);
        rd_reset_n = 1'b1;
        @(posedge rd_clk);
    endtask

    // Task: perform a single write
    task automatic do_write(input logic [W-1:0] data);
        @(posedge wr_clk);
        wr_en = 1'b1;
        wr_data = data;
        @(posedge wr_clk);
        wr_en = 1'b0;
        // Update expected model
        expected_data_q.push_back(data);
        wr_count_exp++;
    endtask

    // Task: perform a single read and check data
    task automatic do_read_check();
        logic [W-1:0] expected_val;
        @(posedge rd_clk);
        rd_en = 1'b1;
        @(posedge rd_clk);
        rd_en = 1'b0;
        // Wait for read data to settle (registered or combinational)
        repeat (2) @(posedge rd_clk);
        // Check data
        if (expected_data_q.size() == 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read when expected queue empty"); end
        end
        expected_val = expected_data_q.pop_front();
        if (rd_data !== expected_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch. Expected %0h, got %0h",
                   expected_val, rd_data); end
        end
        rd_count_exp++;
    endtask

    // Task: wait for write-side occupancy to stabilize
    task automatic wait_wr_stable();
        repeat (5) @(posedge wr_clk);
    endtask

    // Task: wait for read-side occupancy to stabilize
    task automatic wait_rd_stable();
        repeat (5) @(posedge rd_clk);
    endtask

    // Function: check full/empty/afull/aempty against expected occupancy
    function automatic void check_status(
        input int occupancy,
        input logic full_val,
        input logic empty_val,
        input logic afull_val,
        input logic aempty_val,
        input string domain
    );
        // Full check: occupancy == DP
        if (occupancy == DP) begin
            if (full_val !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %s: expected full=1 when occupancy=%0d, got full=%0b",
                       domain, occupancy, full_val); end
            end
        end else begin
            if (full_val !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %s: expected full=0 when occupancy=%0d, got full=%0b",
                       domain, occupancy, full_val); end
            end
        end

        // Empty check: occupancy == 0
        if (occupancy == 0) begin
            if (empty_val !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %s: expected empty=1 when occupancy=%0d, got empty=%0b",
                       domain, occupancy, empty_val); end
            end
        end else begin
            if (empty_val !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %s: expected empty=0 when occupancy=%0d, got empty=%0b",
                       domain, occupancy, empty_val); end
            end
        end

        // Almost full: occupancy >= AFULL_THRESHOLD but not yet full
        // afull warns before full; may or may not assert when exactly full
        if (occupancy >= AFULL_THRESHOLD && occupancy < DP) begin
            if (afull_val !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %s: expected afull=1 when occupancy=%0d (threshold=%0d), got afull=%0b",
                       domain, occupancy, AFULL_THRESHOLD, afull_val); end
            end
        end else if (occupancy < AFULL_THRESHOLD) begin
            if (afull_val !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %s: expected afull=0 when occupancy=%0d (threshold=%0d), got afull=%0b",
                       domain, occupancy, AFULL_THRESHOLD, afull_val); end
            end
        end
        // When occupancy == DP (full), afull behavior is implementation-defined;
        // we do not check afull at exact full to avoid false failures.

        // Almost empty: occupancy <= AEMPTY_THRESHOLD but not yet empty
        // aempty warns before empty; may or may not assert when exactly empty
        if (occupancy <= AEMPTY_THRESHOLD && occupancy > 0) begin
            if (aempty_val !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %s: expected aempty=1 when occupancy=%0d (threshold=%0d), got aempty=%0b",
                       domain, occupancy, AEMPTY_THRESHOLD, aempty_val); end
            end
        end else if (occupancy > AEMPTY_THRESHOLD) begin
            if (aempty_val !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %s: expected aempty=0 when occupancy=%0d (threshold=%0d), got aempty=%0b",
                       domain, occupancy, AEMPTY_THRESHOLD, aempty_val); end
            end
        end
        // When occupancy == 0 (empty), aempty behavior is implementation-defined;
        // we do not check aempty at exact empty to avoid false failures.
    endfunction

    // Main test sequence
    initial begin
        // Initialize clocks
        wr_clk = 1'b0;
        rd_clk = 1'b0;

        // Initialize expected model
        expected_data_q = {};
        wr_count_exp = 0;
        rd_count_exp = 0;

        // Apply resets
        wr_reset();
        rd_reset();

        // After reset, check empty
        wait_wr_stable();
        wait_rd_stable();
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] After reset, expected empty=1, got empty=%0b", empty); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] After reset, expected full=0, got full=%0b", full); end
        end

        // ============================================
        // SCENARIO: write_count_normal
        // Write DP elements (0 to DP-1) without wraparound
        // ============================================
        $display("Starting write_count_normal test...");
        for (int i = 0; i < DP; i++) begin
            do_write(i);
            wait_wr_stable();
            // Check occupancy on write side
            check_status(wr_count_exp - rd_count_exp, full, empty, afull, aempty, "wr_domain");
        end
        // After DP writes, should be full
        wait_wr_stable();
        wait_rd_stable();
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] write_count_normal: expected full=1 after %0d writes, got full=%0b", DP, full); end
        end
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] write_count_normal: expected empty=0 after %0d writes, got empty=%0b", DP, empty); end
        end
        $display("write_count_normal PASSED");

        // ============================================
        // SCENARIO: read_count_normal
        // Read all DP elements without wraparound
        // ============================================
        $display("Starting read_count_normal test...");
        for (int i = 0; i < DP; i++) begin
            do_read_check();
            wait_rd_stable();
            // Check occupancy on read side
            check_status(wr_count_exp - rd_count_exp, full, empty, afull, aempty, "rd_domain");
        end
        // After DP reads, should be empty
        wait_wr_stable();
        wait_rd_stable();
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] read_count_normal: expected empty=1 after %0d reads, got empty=%0b", DP, empty); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] read_count_normal: expected full=0 after %0d reads, got full=%0b", DP, full); end
        end
        $display("read_count_normal PASSED");

        // ============================================
        // SCENARIO: write_count_wrapped
        // Write more than DP elements to cause pointer wraparound
        // First fill FIFO, then read some, then write more
        // ============================================
        $display("Starting write_count_wrapped test...");

        // Fill FIFO again (DP writes)
        for (int i = 0; i < DP; i++) begin
            do_write(i + DP);  // use different data values
            wait_wr_stable();
        end
        // Should be full
        wait_wr_stable();
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] write_count_wrapped: expected full=1 after fill, got full=%0b", full); end
        end

        // Read 2 elements to make room
        do_read_check();
        wait_rd_stable();
        do_read_check();
        wait_rd_stable();

        // Now write 2 more elements (this will cause write pointer to wrap around)
        for (int i = 0; i < 2; i++) begin
            do_write(i + 2*DP);
            wait_wr_stable();
            check_status(wr_count_exp - rd_count_exp, full, empty, afull, aempty, "wr_domain");
        end

        // Should be full again
        wait_wr_stable();
        wait_rd_stable();
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] write_count_wrapped: expected full=1 after wrap writes, got full=%0b", full); end
        end
        $display("write_count_wrapped PASSED");

        // ============================================
        // SCENARIO: read_count_wrapped
        // Read all elements to cause read pointer wraparound
        // ============================================
        $display("Starting read_count_wrapped test...");

        // Read all DP elements (causes read pointer to wrap)
        for (int i = 0; i < DP; i++) begin
            do_read_check();
            wait_rd_stable();
            check_status(wr_count_exp - rd_count_exp, full, empty, afull, aempty, "rd_domain");
        end

        // Should be empty
        wait_wr_stable();
        wait_rd_stable();
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] read_count_wrapped: expected empty=1 after all reads, got empty=%0b", empty); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] read_count_wrapped: expected full=0 after all reads, got full=%0b", full); end
        end

        // Verify expected queue is empty
        if (expected_data_q.size() != 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Expected data queue not empty after all reads"); end
        end
        $display("read_count_wrapped PASSED");

        // ============================================
        // Additional corner case: multiple wraparounds
        // Write and read through multiple full cycles
        // ============================================
        $display("Starting multiple_wraparound test...");

        // Perform 3 full fill-and-empty cycles
        for (int cycle = 0; cycle < 3; cycle++) begin
            // Fill FIFO
            for (int i = 0; i < DP; i++) begin
                do_write(cycle * DP + i + 100);  // unique data per cycle
                wait_wr_stable();
            end
            // Check full
            wait_wr_stable();
            wait_rd_stable();
            if (full !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] multiple_wraparound cycle %0d: expected full=1 after fill", cycle); end
            end

            // Empty FIFO
            for (int i = 0; i < DP; i++) begin
                do_read_check();
                wait_rd_stable();
            end
            // Check empty
            wait_wr_stable();
            wait_rd_stable();
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] multiple_wraparound cycle %0d: expected empty=1 after drain", cycle); end
            end
        end
        $display("multiple_wraparound PASSED");

        // ============================================
        // Corner case: almost full and almost empty during wraparound
        // ============================================
        $display("Starting afull_aempty_wraparound test...");

        // Fill to DP-1 (should assert afull since occupancy >= AFULL_THRESHOLD and < DP)
        for (int i = 0; i < DP-1; i++) begin
            do_write(i + 200);
            wait_wr_stable();
        end
        wait_wr_stable();
        wait_rd_stable();
        if (afull !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] afull_aempty: expected afull=1 at occupancy %0d, got afull=%0b", DP-1, afull); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] afull_aempty: expected full=0 at occupancy %0d, got full=%0b", DP-1, full); end
        end

        // Write one more to become full
        do_write(DP-1 + 200);
        wait_wr_stable();
        wait_rd_stable();
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] afull_aempty: expected full=1 at occupancy %0d, got full=%0b", DP, full); end
        end

        // Read until occupancy = 1 (should assert aempty since occupancy <= AEMPTY_THRESHOLD and > 0)
        for (int i = 0; i < DP-1; i++) begin
            do_read_check();
            wait_rd_stable();
        end
        wait_wr_stable();
        wait_rd_stable();
        if (aempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] afull_aempty: expected aempty=1 at occupancy 1, got aempty=%0b", aempty); end
        end
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] afull_aempty: expected empty=0 at occupancy 1, got empty=%0b", empty); end
        end

        // Read last element
        do_read_check();
        wait_rd_stable();
        wait_wr_stable();
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] afull_aempty: expected empty=1 at occupancy 0, got empty=%0b", empty); end
        end
        $display("afull_aempty_wraparound PASSED");

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_POINTER_WRAPAROUND]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_INDEPENDENT_OPERATION =====
// Testbench for REQ_INDEPENDENT_OPERATION
// Verifies independent read/write operations across clock domains
// while respecting full and empty conditions.

module tb_REQ_INDEPENDENT_OPERATION;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = 2;  // DP=4 => AW=2

    // Testbench constants
    localparam WR_CLK_PERIOD = 10;
    localparam RD_CLK_PERIOD = 15;
    localparam NUM_TESTS = 100;
    // afull: asserted when count == DP-1 (one slot remaining, nearing full)
    // aempty: asserted when count == 1 (one entry remaining, nearing empty)
    localparam AFULL_THRESHOLD = DP - 1;
    localparam AEMPTY_THRESHOLD = 1;

    // DUT signals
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

    // Expected state tracking
    logic [W-1:0] expected_fifo [0:DP-1];
    logic [AW:0] expected_wr_ptr;  // extra bit for full/empty detection
    logic [AW:0] expected_rd_ptr;
    logic [W-1:0] expected_rd_data;
    integer expected_count;
    integer i;

    // Clock generation
    initial wr_clk = 0;
    always #(WR_CLK_PERIOD/2) wr_clk = ~wr_clk;

    initial rd_clk = 0;
    always #(RD_CLK_PERIOD/2) rd_clk = ~rd_clk;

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

    // Task: Apply write reset
    task automatic apply_wr_reset();
        @(negedge wr_clk);
        wr_reset_n = 0;
        wr_en = 0;
        wr_data = 0;
        @(negedge wr_clk);
        wr_reset_n = 1;
        @(negedge wr_clk);
    endtask

    // Task: Apply read reset
    task automatic apply_rd_reset();
        @(negedge rd_clk);
        rd_reset_n = 0;
        rd_en = 0;
        @(negedge rd_clk);
        rd_reset_n = 1;
        @(negedge rd_clk);
    endtask

    // Task: Reset both domains
    task automatic apply_reset();
        fork
            apply_wr_reset();
            apply_rd_reset();
        join
        // Initialize expected state
        expected_wr_ptr = 0;
        expected_rd_ptr = 0;
        expected_count = 0;
        for (i = 0; i < DP; i++) begin
            expected_fifo[i] = 0;
        end
    endtask

    // Task: Perform a write operation and update expected state
    task automatic do_write(input logic [W-1:0] data);
        integer wr_idx;
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
        // Update expected state
        wr_idx = expected_wr_ptr[AW-1:0];
        expected_fifo[wr_idx] = data;
        expected_wr_ptr = expected_wr_ptr + 1;
        expected_count = expected_count + 1;
    endtask

    // Task: Perform a read operation and check data
    task automatic do_read_and_check();
        integer rd_idx;
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        // Check read data after a small delay for output to settle
        #(RD_CLK_PERIOD/4);
        rd_idx = expected_rd_ptr[AW-1:0];
        expected_rd_data = expected_fifo[rd_idx];
        if (rd_data !== expected_rd_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read data mismatch. Expected: %0d, Got: %0d at rd_ptr=%0d",
                   expected_rd_data, rd_data, rd_idx); end
        end
        expected_rd_ptr = expected_rd_ptr + 1;
        expected_count = expected_count - 1;
    endtask

    // Task: Check full/empty/afull/aempty signals
    // afull: asserted only when count == DP-1 (nearing full, not when full)
    // aempty: asserted only when count == 1 (nearing empty, not when empty)
    task automatic check_status();
        logic exp_full, exp_empty, exp_afull, exp_aempty;
        exp_full = (expected_count == DP);
        exp_empty = (expected_count == 0);
        exp_afull = (expected_count == AFULL_THRESHOLD);
        exp_aempty = (expected_count == AEMPTY_THRESHOLD);

        // Allow time for status signals to propagate
        #(WR_CLK_PERIOD/2);
        if (full !== exp_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Full signal mismatch. Expected: %0b, Got: %0b, count=%0d",
                   exp_full, full, expected_count); end
        end
        if (empty !== exp_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Empty signal mismatch. Expected: %0b, Got: %0b, count=%0d",
                   exp_empty, empty, expected_count); end
        end
        if (afull !== exp_afull) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Afull signal mismatch. Expected: %0b, Got: %0b, count=%0d",
                   exp_afull, afull, expected_count); end
        end
        if (aempty !== exp_aempty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Aempty signal mismatch. Expected: %0b, Got: %0b, count=%0d",
                   exp_aempty, aempty, expected_count); end
        end
    endtask

    // Task: Wait for status signals to stabilize after operations
    task automatic wait_for_status_stable();
        // Wait enough time for cross-domain synchronization
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
    endtask

    // Test scenario: write_only
    task automatic test_write_only();
        integer j;
        $display("Starting write_only test...");
        apply_reset();
        check_status();

        // Write until full
        for (j = 0; j < DP; j++) begin
            do_write(j + 1);
            wait_for_status_stable();
            check_status();
        end

        // Verify full is asserted
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] write_only: FIFO should be full after %0d writes", DP); end
        end

        // Attempt another write when full - should be prevented by DUT
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 8'hFF;
        @(negedge wr_clk);
        wr_en = 0;
        wait_for_status_stable();
        // Count should remain at DP
        if (expected_count != DP) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] write_only: Write should be ignored when full"); end
        end
        check_status();

        $display("write_only test PASSED");
    endtask

    // Test scenario: read_only
    task automatic test_read_only();
        integer j;
        $display("Starting read_only test...");
        apply_reset();
        check_status();

        // Verify empty initially
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read_only: FIFO should be empty after reset"); end
        end

        // Attempt read when empty - should be prevented by DUT
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        wait_for_status_stable();
        if (expected_count != 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read_only: Read should be ignored when empty"); end
        end
        check_status();

        // Write some data first
        for (j = 0; j < DP; j++) begin
            do_write(j + 10);
        end
        wait_for_status_stable();
        check_status();

        // Now read all data
        for (j = 0; j < DP; j++) begin
            do_read_and_check();
            wait_for_status_stable();
            check_status();
        end

        // Verify empty after reading all
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read_only: FIFO should be empty after reading all entries"); end
        end

        $display("read_only test PASSED");
    endtask

    // Test scenario: both_enabled
    task automatic test_both_enabled();
        integer j;
        integer write_count, read_count;
        $display("Starting both_enabled test...");
        apply_reset();
        check_status();

        write_count = 0;
        read_count = 0;

        // Interleave writes and reads
        for (j = 0; j < NUM_TESTS; j++) begin
            // Randomly decide to write or read based on FIFO state
            if (expected_count < DP && (expected_count == 0 || j % 3 != 0)) begin
                // Write
                do_write(j + 100);
                write_count++;
            end else if (expected_count > 0) begin
                // Read
                do_read_and_check();
                read_count++;
            end
            wait_for_status_stable();
            check_status();
        end

        // Drain remaining entries
        while (expected_count > 0) begin
            do_read_and_check();
            read_count++;
            wait_for_status_stable();
            check_status();
        end

        $display("both_enabled test PASSED (writes=%0d, reads=%0d)", write_count, read_count);
    endtask

    // Test scenario: both_disabled
    task automatic test_both_disabled();
        integer j;
        $display("Starting both_disabled test...");
        apply_reset();
        check_status();

        // Write some data
        for (j = 0; j < 2; j++) begin
            do_write(j + 200);
        end
        wait_for_status_stable();
        check_status();

        // Disable both wr_en and rd_en for several cycles
        wr_en = 0;
        rd_en = 0;
        repeat(10) @(posedge wr_clk);
        repeat(10) @(posedge rd_clk);
        wait_for_status_stable();

        // Verify state unchanged
        if (expected_count != 2) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_disabled: FIFO count changed when both disabled"); end
        end
        check_status();

        // Read out remaining data
        for (j = 0; j < 2; j++) begin
            do_read_and_check();
            wait_for_status_stable();
            check_status();
        end

        // Disable both again when empty
        wr_en = 0;
        rd_en = 0;
        repeat(10) @(posedge wr_clk);
        repeat(10) @(posedge rd_clk);
        wait_for_status_stable();

        if (expected_count != 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_disabled: FIFO count changed when both disabled (empty)"); end
        end
        check_status();

        $display("both_disabled test PASSED");
    endtask

    // Test scenario: independent clock domain operation
    task automatic test_independent_clocks();
        integer j;
        $display("Starting independent_clocks test...");
        apply_reset();
        check_status();

        // Write at write clock rate, read at read clock rate simultaneously
        fork
            begin
                // Write process
                for (j = 0; j < DP; j++) begin
                    @(negedge wr_clk);
                    if (!full) begin
                        wr_en = 1;
                        wr_data = j + 50;
                        @(negedge wr_clk);
                        wr_en = 0;
                        // Update expected state
                        expected_fifo[expected_wr_ptr[AW-1:0]] = j + 50;
                        expected_wr_ptr = expected_wr_ptr + 1;
                        expected_count = expected_count + 1;
                    end
                end
            end
            begin
                // Read process - start after some writes
                repeat(3) @(posedge rd_clk);
                for (j = 0; j < DP; j++) begin
                    @(negedge rd_clk);
                    if (!empty) begin
                        rd_en = 1;
                        @(negedge rd_clk);
                        rd_en = 0;
                        #(RD_CLK_PERIOD/4);
                        // Check read data
                        expected_rd_data = expected_fifo[expected_rd_ptr[AW-1:0]];
                        if (rd_data !== expected_rd_data) begin
                            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] independent_clocks: Read data mismatch. Expected: %0d, Got: %0d",
                                   expected_rd_data, rd_data); end
                        end
                        expected_rd_ptr = expected_rd_ptr + 1;
                        expected_count = expected_count - 1;
                    end
                end
            end
        join

        wait_for_status_stable();
        check_status();

        $display("independent_clocks test PASSED");
    endtask

    // Test scenario: almost full and almost empty thresholds
    task automatic test_afull_aempty();
        integer j;
        $display("Starting afull_aempty test...");
        apply_reset();
        check_status();

        // After reset, count=0: aempty should be 0 (not nearing empty, actually empty)
        if (aempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: aempty should be deasserted when empty (count=0)"); end
        end
        if (afull !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: afull should be deasserted when empty (count=0)"); end
        end

        // Write one entry - count=1: aempty should assert (nearing empty)
        do_write(8'hAA);
        wait_for_status_stable();
        if (aempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: aempty should be asserted with 1 entry (count=1)"); end
        end
        if (afull !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: afull should be deasserted with 1 entry"); end
        end

        // Write second entry - count=2: aempty should deassert, afull still deasserted
        do_write(8'hBB);
        wait_for_status_stable();
        if (aempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: aempty should be deasserted with 2 entries (count=2)"); end
        end
        if (afull !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: afull should be deasserted with 2 entries"); end
        end

        // Write third entry - count=3 (DP-1): afull should assert (nearing full)
        do_write(8'hCC);
        wait_for_status_stable();
        if (afull !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: afull should be asserted with 3 entries (count=DP-1)"); end
        end
        if (aempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: aempty should be deasserted with 3 entries"); end
        end

        // Write fourth entry - count=4 (DP): full asserted, afull should deassert (not nearing, actually full)
        do_write(8'hDD);
        wait_for_status_stable();
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: full should be asserted when count=DP"); end
        end
        if (afull !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: afull should be deasserted when full (count=DP)"); end
        end

        // Read one entry - count=3: full deasserted, afull should assert (nearing full again)
        do_read_and_check();
        wait_for_status_stable();
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: full should be deasserted after read (count=3)"); end
        end
        if (afull !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: afull should be asserted with 3 entries after read"); end
        end

        // Read second entry - count=2: afull should deassert
        do_read_and_check();
        wait_for_status_stable();
        if (afull !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: afull should be deasserted with 2 entries"); end
        end

        // Read third entry - count=1: aempty should assert (nearing empty)
        do_read_and_check();
        wait_for_status_stable();
        if (aempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: aempty should be asserted with 1 entry (count=1)"); end
        end

        // Read fourth entry - count=0: empty asserted, aempty should deassert
        do_read_and_check();
        wait_for_status_stable();
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: empty should be asserted when count=0"); end
        end
        if (aempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: aempty should be deasserted when empty (count=0)"); end
        end

        $display("afull_aempty test PASSED");
    endtask

    // Test scenario: reset behavior during operation
    task automatic test_reset_during_operation();
        integer j;
        $display("Starting reset_during_operation test...");
        apply_reset();
        check_status();

        // Write some data
        for (j = 0; j < 3; j++) begin
            do_write(j + 70);
        end
        wait_for_status_stable();

        // Apply reset to write domain only
        @(negedge wr_clk);
        wr_reset_n = 0;
        @(negedge wr_clk);
        wr_reset_n = 1;
        @(negedge wr_clk);

        // After write reset, re-initialize expected state and continue
        apply_reset();
        check_status();

        // Write and read to verify normal operation after reset
        for (j = 0; j < 2; j++) begin
            do_write(j + 80);
        end
        wait_for_status_stable();
        for (j = 0; j < 2; j++) begin
            do_read_and_check();
        end
        wait_for_status_stable();
        check_status();

        $display("reset_during_operation test PASSED");
    endtask

    // Main test sequence
    initial begin
        $display("==============================================");
        $display("Starting REQ_INDEPENDENT_OPERATION testbench");
        $display("==============================================");

        // Initialize signals
        wr_clk = 0;
        rd_clk = 0;
        wr_reset_n = 1;
        rd_reset_n = 1;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;

        // Run all test scenarios
        test_write_only();
        test_read_only();
        test_both_enabled();
        test_both_disabled();
        test_independent_clocks();
        test_afull_aempty();
        test_reset_during_operation();

        $display("==============================================");
        $display("PASS: [REQ_INDEPENDENT_OPERATION]");
        $display("ALL TESTS PASSED");
        $display("==============================================");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Simulation timeout - tests did not complete"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module async_fifo_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_WRITE u_REQ_WRITE();
    tb_REQ_FULL_FLAGS u_REQ_FULL_FLAGS();
    tb_REQ_EMPTY_FLAGS u_REQ_EMPTY_FLAGS();
    tb_REQ_CLOCK_DOMAIN_SYNC u_REQ_CLOCK_DOMAIN_SYNC();
    tb_REQ_POINTER_WRAPAROUND u_REQ_POINTER_WRAPAROUND();
    tb_REQ_INDEPENDENT_OPERATION u_REQ_INDEPENDENT_OPERATION();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_WRITE.__req_done && u_REQ_FULL_FLAGS.__req_done && u_REQ_EMPTY_FLAGS.__req_done && u_REQ_CLOCK_DOMAIN_SYNC.__req_done && u_REQ_POINTER_WRAPAROUND.__req_done && u_REQ_INDEPENDENT_OPERATION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
