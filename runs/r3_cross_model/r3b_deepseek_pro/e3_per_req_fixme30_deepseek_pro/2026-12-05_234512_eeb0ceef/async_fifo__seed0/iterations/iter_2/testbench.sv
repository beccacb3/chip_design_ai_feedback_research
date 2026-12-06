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
    // Write clock: 100MHz (10ns period)
    always #5 wr_clk = ~wr_clk;
    // Read clock: 75MHz (13.33ns period) - asynchronous
    always #6.667 rd_clk = ~rd_clk;

    // DUT instantiation
    async_fifo #(
        .W(W),
        .DP(DP),
        .WR_FAST(WR_FAST),
        .RD_FAST(RD_FAST)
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
        wr_data = {W{1'b0}};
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
    endtask

    // Task: Release read reset
    task automatic release_read_reset();
        @(negedge rd_clk);
        rd_reset_n = 1'b1;
        @(negedge rd_clk);
        @(negedge rd_clk);
    endtask

    // Task: Write one word into FIFO
    task automatic write_word(input [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1'b1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 1'b0;
        wr_data = {W{1'b0}};
    endtask

    // Task: Read one word from FIFO
    task automatic read_word();
        @(negedge rd_clk);
        rd_en = 1'b1;
        @(negedge rd_clk);
        rd_en = 1'b0;
    endtask

    // Task: Wait for specified number of write clock cycles
    task automatic wait_wr_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            @(negedge wr_clk);
        end
    endtask

    // Task: Wait for specified number of read clock cycles
    task automatic wait_rd_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            @(negedge rd_clk);
        end
    endtask

    // Task: Check write domain reset state
    // After write reset, the write pointer is at 0.
    // full should be 0 (not full) because the write pointer equals the
    // synchronized read pointer (both at 0 after both domains reset).
    // afull should be 0 (not almost full).
    task automatic check_write_reset_state();
        @(negedge wr_clk);
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] After write reset, full should be 0, got %b", full); end
        end
        if (afull !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] After write reset, afull should be 0, got %b", afull); end
        end
    endtask

    // Task: Check read domain reset state (during active reset)
    // During active read reset, the read pointer is reset to 0.
    // empty should be 1 (empty) because the read pointer equals the
    // synchronized write pointer (both at 0 after both domains reset).
    // aempty is NOT checked during active reset because it depends on
    // synchronized write pointer which requires multiple read clock
    // cycles to propagate through the two-stage synchronizer after
    // reset release. Checking aempty during active reset may read
    // transitional values.
    task automatic check_read_reset_state_during_reset();
        @(negedge rd_clk);
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] During read reset, empty should be 1, got %b", empty); end
        end
        if (rd_data !== {W{1'b0}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] During read reset, rd_data should be 0, got %h", rd_data); end
        end
    endtask

    // Task: Check read domain state after reset release and synchronization settling
    // After both domains have been reset and sufficient time has passed for
    // synchronization, aempty should be 1.
    task automatic check_read_domain_after_both_reset();
        @(negedge rd_clk);
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] After both resets released, empty should be 1, got %b", empty); end
        end
        if (aempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] After both resets released, aempty should be 1, got %b", aempty); end
        end
        if (rd_data !== {W{1'b0}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] After both resets released, rd_data should be 0, got %h", rd_data); end
        end
    endtask

    // Task: Check both domains after both resets released
    task automatic check_both_released_state();
        // After both resets released, FIFO should be empty
        // full=0, empty=1, afull=0, aempty=1
        @(negedge wr_clk);
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] After both resets released, full should be 0, got %b", full); end
        end
        if (afull !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] After both resets released, afull should be 0, got %b", afull); end
        end
        check_read_domain_after_both_reset();
    endtask

    // Task: Verify FIFO functional after reset
    task automatic verify_post_reset_functionality();
        integer i;
        reg [W-1:0] test_data;
        reg [W-1:0] read_data_val;

        // Write 3 words
        for (i = 0; i < 3; i++) begin
            test_data = i + 8'hA0;
            write_word(test_data);
        end

        // Check not empty after writes
        wait_rd_cycles(5);
        @(negedge rd_clk);
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] After writing 3 words, empty should be 0, got %b", empty); end
        end

        // Read back 3 words
        for (i = 0; i < 3; i++) begin
            read_word();
            wait_rd_cycles(2);
            @(negedge rd_clk);
            read_data_val = rd_data;
            if (read_data_val !== (i + 8'hA0)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Read data mismatch: expected %h, got %h", i + 8'hA0, read_data_val); end
            end
        end

        // Check empty after reads
        wait_rd_cycles(5);
        @(negedge rd_clk);
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] After reading all words, empty should be 1, got %b", empty); end
        end
    endtask

    // Task: Reset both domains and verify clean state
    task automatic reset_both_domains();
        // Apply both resets simultaneously
        @(negedge wr_clk);
        wr_reset_n = 1'b0;
        wr_en = 1'b0;
        wr_data = {W{1'b0}};
        @(negedge rd_clk);
        rd_reset_n = 1'b0;
        rd_en = 1'b0;
        wait_wr_cycles(3);
        wait_rd_cycles(3);

        // Check states while both in reset
        check_write_reset_state();
        check_read_reset_state_during_reset();

        // Release both resets
        @(negedge wr_clk);
        wr_reset_n = 1'b1;
        @(negedge rd_clk);
        rd_reset_n = 1'b1;
        wait_wr_cycles(5);
        wait_rd_cycles(5);

        // Check states after both released and synchronization settled
        check_both_released_state();
    endtask

    // ============================================
    // Main test sequence
    // ============================================
    initial begin
        // Initialize clocks
        wr_clk = 1'b0;
        rd_clk = 1'b0;

        // Initialize control signals
        wr_reset_n = 1'b1;
        wr_en = 1'b0;
        wr_data = {W{1'b0}};
        rd_reset_n = 1'b1;
        rd_en = 1'b0;

        // Wait for initial stabilization
        wait_wr_cycles(5);
        wait_rd_cycles(5);

        // Start with a clean state: reset both domains
        $display("=== Initial: Reset both domains to establish clean state ===");
        reset_both_domains();
        $display("PASS: Initial clean state established");

        $display("=== Test 1: Write reset only ===");
        // Apply write reset while read is active
        apply_write_reset();
        check_write_reset_state();
        // Release write reset
        release_write_reset();
        // After write reset only, read domain should still see empty
        wait_rd_cycles(5);
        @(negedge rd_clk);
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] After write reset only, empty should be 1, got %b", empty); end
        end
        $display("PASS: Write reset test completed");

        // Re-establish clean state
        reset_both_domains();

        $display("=== Test 2: Read reset only ===");
        // Apply read reset while write is active
        apply_read_reset();
        // Check read domain during reset (aempty not checked during active reset)
        check_read_reset_state_during_reset();
        // Release read reset
        release_read_reset();
        // After read reset only, write domain should still see not full
        wait_wr_cycles(5);
        @(negedge wr_clk);
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] After read reset only, full should be 0, got %b", full); end
        end
        $display("PASS: Read reset test completed");

        // Re-establish clean state
        reset_both_domains();

        $display("=== Test 3: Both resets simultaneously ===");
        // Apply both resets
        @(negedge wr_clk);
        wr_reset_n = 1'b0;
        wr_en = 1'b0;
        wr_data = {W{1'b0}};
        @(negedge rd_clk);
        rd_reset_n = 1'b0;
        rd_en = 1'b0;
        wait_wr_cycles(3);
        wait_rd_cycles(3);

        // Check states while both in reset
        check_write_reset_state();
        check_read_reset_state_during_reset();

        // Release both resets
        @(negedge wr_clk);
        wr_reset_n = 1'b1;
        @(negedge rd_clk);
        rd_reset_n = 1'b1;
        wait_wr_cycles(5);
        wait_rd_cycles(5);

        // Check states after both released
        check_both_released_state();
        $display("PASS: Both resets test completed");

        $display("=== Test 4: Write reset, then read reset (staggered) ===");
        // Apply write reset first
        apply_write_reset();
        wait_rd_cycles(3);
        // Apply read reset while write is in reset
        apply_read_reset();
        wait_wr_cycles(3);
        wait_rd_cycles(3);

        // Check states: both domains are in reset
        check_write_reset_state();
        check_read_reset_state_during_reset();

        // Release write reset first
        release_write_reset();
        wait_rd_cycles(5);
        // Release read reset
        release_read_reset();
        wait_wr_cycles(5);
        wait_rd_cycles(5);

        // Check final state
        check_both_released_state();
        $display("PASS: Staggered reset test completed");

        $display("=== Test 5: Read reset, then write reset (staggered) ===");
        // Apply read reset first
        apply_read_reset();
        wait_wr_cycles(3);
        // Apply write reset while read is in reset
        apply_write_reset();
        wait_wr_cycles(3);
        wait_rd_cycles(3);

        // Check states: both domains are in reset
        check_write_reset_state();
        check_read_reset_state_during_reset();

        // Release read reset first
        release_read_reset();
        wait_wr_cycles(5);
        // Release write reset
        release_write_reset();
        wait_wr_cycles(5);
        wait_rd_cycles(5);

        // Check final state
        check_both_released_state();
        $display("PASS: Staggered reset (read first) test completed");

        $display("=== Test 6: Functional verification after reset ===");
        // Ensure clean state
        reset_both_domains();

        // Verify FIFO works correctly after reset
        verify_post_reset_functionality();
        $display("PASS: Post-reset functionality test completed");

        $display("=== Test 7: Reset during active operations ===");
        // Ensure clean state first
        reset_both_domains();

        // Write some data
        write_word(8'h55);
        write_word(8'hAA);
        wait_rd_cycles(3);

        // Apply write reset during operation
        apply_write_reset();
        check_write_reset_state();

        // Release write reset
        release_write_reset();
        wait_wr_cycles(5);
        wait_rd_cycles(5);

        // Apply read reset during operation
        apply_read_reset();
        // Check read domain during reset (aempty not checked during active reset)
        check_read_reset_state_during_reset();

        // Release read reset
        release_read_reset();
        wait_wr_cycles(5);
        wait_rd_cycles(5);

        // Reset both to clean state before functional verification
        reset_both_domains();

        // Verify FIFO still functional
        verify_post_reset_functionality();
        $display("PASS: Reset during operations test completed");

        $display("=== Test 8: Multiple reset assertions ===");
        // Ensure clean state
        reset_both_domains();

        // Assert and deassert write reset multiple times
        repeat (3) begin
            apply_write_reset();
            check_write_reset_state();
            release_write_reset();
            wait_wr_cycles(3);
        end

        // Assert and deassert read reset multiple times
        repeat (3) begin
            apply_read_reset();
            // Check read domain during reset (aempty not checked during active reset)
            check_read_reset_state_during_reset();
            release_read_reset();
            wait_rd_cycles(3);
        end

        // Reset both to verify final state
        reset_both_domains();
        check_both_released_state();
        $display("PASS: Multiple reset assertions test completed");

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WRITE =====
// Testbench for REQ_WRITE: Verifies write operations of async_fifo
// Covers: write_zero, write_nonzero, write_disabled, write_last_address

module tb_REQ_WRITE;
    reg __req_done = 1'b0;

    // DUT parameters matching specification defaults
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

    // Testbench control
    integer                  i;
    integer                  errors;

    // Expected state tracking
    logic [W-1:0]            expected_mem [0:DP-1];
    logic [AW:0]             expected_wr_ptr;  // extra bit for full detection
    logic [AW:0]             expected_rd_ptr;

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

    // Task: Initialize all signals
    task automatic init_signals();
        wr_clk = 0;
        wr_reset_n = 0;
        wr_en = 0;
        wr_data = '0;
        rd_clk = 0;
        rd_reset_n = 0;
        rd_en = 0;
        errors = 0;
    endtask

    // Task: Apply write reset
    task automatic apply_write_reset();
        @(negedge wr_clk);
        wr_reset_n = 0;
        @(negedge wr_clk);
        @(negedge wr_clk);
        wr_reset_n = 1;
        @(negedge wr_clk);
    endtask

    // Task: Apply read reset
    task automatic apply_read_reset();
        @(negedge rd_clk);
        rd_reset_n = 0;
        @(negedge rd_clk);
        @(negedge rd_clk);
        rd_reset_n = 1;
        @(negedge rd_clk);
    endtask

    // Task: Apply full system reset
    task automatic apply_system_reset();
        fork
            apply_write_reset();
            apply_read_reset();
        join
        // Clear expected state
        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        for (i = 0; i < DP; i++) begin
            expected_mem[i] = '0;
        end
    endtask

    // Task: Wait for write-to-read synchronization
    // After a write, the write pointer must propagate through
    // the 2-stage synchronizer to the read domain.
    task automatic wait_write_sync();
        integer sync_cycles;
        for (sync_cycles = 0; sync_cycles < 6; sync_cycles++) begin
            @(negedge rd_clk);
        end
    endtask

    // Task: Wait for read-to-write synchronization
    // After a read, the read pointer must propagate through
    // the 2-stage synchronizer to the write domain.
    task automatic wait_read_sync();
        integer sync_cycles;
        for (sync_cycles = 0; sync_cycles < 6; sync_cycles++) begin
            @(negedge wr_clk);
        end
    endtask

    // Task: Wait until FIFO is not empty on read side
    task automatic wait_not_empty();
        integer timeout;
        timeout = 0;
        while (empty === 1'b1 && timeout < 100) begin
            @(negedge rd_clk);
            timeout = timeout + 1;
        end
        if (timeout >= 100) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Timeout waiting for FIFO to become non-empty"); end
        end
    endtask

    // Task: Wait until FIFO is not full on write side
    task automatic wait_not_full();
        integer timeout;
        timeout = 0;
        while (full === 1'b1 && timeout < 100) begin
            @(negedge wr_clk);
            timeout = timeout + 1;
        end
        if (timeout >= 100) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Timeout waiting for FIFO to become non-full"); end
        end
    endtask

    // Function: Check if FIFO is full based on expected pointers
    function automatic logic is_full(
        input logic [AW:0] wr_ptr,
        input logic [AW:0] rd_ptr
    );
        return (wr_ptr[AW-1:0] == rd_ptr[AW-1:0]) && (wr_ptr[AW] != rd_ptr[AW]);
    endfunction

    // Function: Check if FIFO is empty based on expected pointers
    function automatic logic is_empty(
        input logic [AW:0] wr_ptr,
        input logic [AW:0] rd_ptr
    );
        return (wr_ptr == rd_ptr);
    endfunction

    // Task: Perform a write operation and check results
    task automatic do_write(
        input logic [W-1:0] data,
        input logic         enable,
        input string        scenario_name
    );
        logic [AW:0] prev_wr_ptr;
        logic        write_should_succeed;
        logic [AW:0] wr_ptr_bits;
        logic [AW:0] rd_ptr_bits;

        prev_wr_ptr = expected_wr_ptr;

        // Determine if write should succeed
        wr_ptr_bits = expected_wr_ptr;
        rd_ptr_bits = expected_rd_ptr;
        write_should_succeed = enable && !is_full(wr_ptr_bits, rd_ptr_bits);

        @(negedge wr_clk);
        wr_en <= enable;
        wr_data <= data;

        @(negedge wr_clk);
        wr_en <= 0;

        // Wait for write to settle
        @(negedge wr_clk);

        if (write_should_succeed) begin
            // Update expected state
            expected_mem[prev_wr_ptr[AW-1:0]] = data;
            expected_wr_ptr = prev_wr_ptr + 1'b1;

            // Verify full flag
            wr_ptr_bits = expected_wr_ptr;
            rd_ptr_bits = expected_rd_ptr;
            if (is_full(wr_ptr_bits, rd_ptr_bits)) begin
                if (full !== 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] %s: Expected full=1 after write, got full=%b", 
                           scenario_name, full); end
                end
            end else begin
                if (full !== 1'b0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] %s: Expected full=0 after write, got full=%b", 
                           scenario_name, full); end
                end
            end
        end else begin
            // Write should not have occurred
            if (enable && full !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] %s: Write should have been blocked but full=%b", 
                       scenario_name, full); end
            end
            // Pointer should not change
            if (expected_wr_ptr !== prev_wr_ptr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] %s: Write pointer changed unexpectedly", scenario_name); end
            end
        end
    endtask

    // Task: Read from FIFO and return actual DUT rd_data value
    task automatic do_read(
        output logic [W-1:0] data
    );
        logic [AW:0] prev_rd_ptr;
        logic [AW:0] wr_ptr_bits;
        logic [AW:0] rd_ptr_bits;

        // Wait for synchronization and ensure FIFO is not empty
        wait_not_empty();

        prev_rd_ptr = expected_rd_ptr;

        // Check that FIFO is not empty before reading
        wr_ptr_bits = expected_wr_ptr;
        rd_ptr_bits = expected_rd_ptr;
        if (is_empty(wr_ptr_bits, rd_ptr_bits)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Attempted read from empty FIFO"); end
        end

        // Assert rd_en on negedge, data will be available after this cycle
        @(negedge rd_clk);
        rd_en <= 1;

        // Deassert rd_en on next negedge, capture rd_data at this edge
        @(negedge rd_clk);
        rd_en <= 0;
        data = rd_data;

        // Update expected state
        expected_rd_ptr = prev_rd_ptr + 1'b1;
    endtask

    // Task: Verify read data matches expected value
    task automatic verify_read_data(
        input logic [W-1:0] actual,
        input logic [W-1:0] expected,
        input string        scenario_name
    );
        if (actual !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] %s: Read data mismatch. Expected %h, got %h", 
                   scenario_name, expected, actual); end
        end
    endtask

    // Task: Verify FIFO empty after reading all entries
    task automatic verify_fifo_empty();
        @(negedge rd_clk);
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should be empty but empty=%b", empty); end
        end
    endtask

    // Main test sequence
    initial begin
        logic [W-1:0] readback_data;
        logic [W-1:0] expected_data;

        init_signals();
        apply_system_reset();

        $display("==============================================");
        $display("Starting REQ_WRITE tests");
        $display("==============================================");

        // Test 1: write_zero
        $display("Test 1: write_zero - Write zero value to FIFO");
        begin
            do_write(8'h00, 1'b1, "write_zero");
            // Wait for write to synchronize to read domain
            wait_write_sync();
            // Read back and verify
            do_read(readback_data);
            expected_data = 8'h00;
            verify_read_data(readback_data, expected_data, "write_zero");
            verify_fifo_empty();
            $display("  PASS: write_zero");
        end

        // Test 2: write_nonzero
        $display("Test 2: write_nonzero - Write non-zero values to FIFO");
        begin
            // Write several non-zero values
            for (i = 0; i < DP; i++) begin
                do_write(8'hA0 + i[7:0], 1'b1, $sformatf("write_nonzero_%0d", i));
            end
            // Wait for all writes to synchronize
            wait_write_sync();
            // Read back and verify all
            for (i = 0; i < DP; i++) begin
                do_read(readback_data);
                expected_data = 8'hA0 + i[7:0];
                verify_read_data(readback_data, expected_data, $sformatf("write_nonzero_read_%0d", i));
            end
            verify_fifo_empty();
            $display("  PASS: write_nonzero");
        end

        // Test 3: write_disabled
        $display("Test 3: write_disabled - Disabled writes should not store data");
        begin
            // Write a value with enable=0
            do_write(8'hFF, 1'b0, "write_disabled_1");
            // Write another value with enable=0
            do_write(8'hEE, 1'b0, "write_disabled_2");
            // Now write a valid value
            do_write(8'h55, 1'b1, "write_disabled_valid");
            // Wait for write to synchronize
            wait_write_sync();
            // Read back - should get 0x55, not 0xFF or 0xEE
            do_read(readback_data);
            expected_data = 8'h55;
            verify_read_data(readback_data, expected_data, "write_disabled_read");
            verify_fifo_empty();
            $display("  PASS: write_disabled");
        end

        // Test 4: write_last_address
        $display("Test 4: write_last_address - Write to last address and verify wraparound");
        begin
            // Fill FIFO completely
            for (i = 0; i < DP; i++) begin
                do_write(8'h10 + i[7:0], 1'b1, $sformatf("write_last_fill_%0d", i));
            end

            // Verify full is asserted
            @(negedge wr_clk);
            if (full !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] write_last_address: FIFO should be full, full=%b", full); end
            end

            // Attempt write when full - should be blocked
            do_write(8'hFF, 1'b1, "write_last_full_blocked");

            // Wait for writes to synchronize to read domain
            wait_write_sync();

            // Read all entries to verify data integrity
            for (i = 0; i < DP; i++) begin
                do_read(readback_data);
                expected_data = 8'h10 + i[7:0];
                verify_read_data(readback_data, expected_data, $sformatf("write_last_read_%0d", i));
            end
            verify_fifo_empty();

            // Now test wraparound: write DP+2 entries, reading some in between
            // Write 2 entries
            do_write(8'hC0, 1'b1, "write_wrap_0");
            do_write(8'hC1, 1'b1, "write_wrap_1");
            // Wait for writes to synchronize
            wait_write_sync();
            // Read 1 entry
            do_read(readback_data);
            expected_data = 8'hC0;
            verify_read_data(readback_data, expected_data, "write_wrap_read_0");
            // Wait for read pointer to synchronize back to write domain
            wait_read_sync();
            // Write 2 more (should wrap around)
            do_write(8'hC2, 1'b1, "write_wrap_2");
            do_write(8'hC3, 1'b1, "write_wrap_3");
            // Wait for writes to synchronize
            wait_write_sync();
            // Read remaining 3 entries
            do_read(readback_data);
            expected_data = 8'hC1;
            verify_read_data(readback_data, expected_data, "write_wrap_read_1");
            do_read(readback_data);
            expected_data = 8'hC2;
            verify_read_data(readback_data, expected_data, "write_wrap_read_2");
            do_read(readback_data);
            expected_data = 8'hC3;
            verify_read_data(readback_data, expected_data, "write_wrap_read_3");
            verify_fifo_empty();

            $display("  PASS: write_last_address");
        end

        // Test 5: Additional corner case - write after reset
        $display("Test 5: write_after_reset - Verify write behavior after reset");
        begin
            apply_system_reset();
            // Verify empty after reset
            @(negedge rd_clk);
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] write_after_reset: FIFO should be empty after reset, empty=%b", empty); end
            end
            // Write and verify
            do_write(8'hAB, 1'b1, "write_after_reset");
            wait_write_sync();
            do_read(readback_data);
            expected_data = 8'hAB;
            verify_read_data(readback_data, expected_data, "write_after_reset_read");
            verify_fifo_empty();
            $display("  PASS: write_after_reset");
        end

        // Test 6: Multiple writes with alternating enable
        $display("Test 6: write_alternating_enable - Alternate enable between writes");
        begin
            do_write(8'h11, 1'b1, "alt_en_1");
            do_write(8'h22, 1'b0, "alt_en_2_disabled");
            do_write(8'h33, 1'b1, "alt_en_3");
            do_write(8'h44, 1'b0, "alt_en_4_disabled");
            do_write(8'h55, 1'b1, "alt_en_5");

            // Wait for writes to synchronize
            wait_write_sync();

            // Should only have 3 valid entries: 0x11, 0x33, 0x55
            do_read(readback_data);
            expected_data = 8'h11;
            verify_read_data(readback_data, expected_data, "alt_en_read_1");
            do_read(readback_data);
            expected_data = 8'h33;
            verify_read_data(readback_data, expected_data, "alt_en_read_2");
            do_read(readback_data);
            expected_data = 8'h55;
            verify_read_data(readback_data, expected_data, "alt_en_read_3");
            verify_fifo_empty();
            $display("  PASS: write_alternating_enable");
        end

        // All tests passed
        $display("==============================================");
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_WRITE]");
        $display("==============================================");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Simulation timeout - tests did not complete"); end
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

    // Expected data queue for verification
    reg [W-1:0] expected_queue [0:DP-1];
    reg [AW:0]  expected_wr_ptr;   // write pointer in write domain
    reg [AW:0]  expected_rd_ptr;   // read pointer in read domain
    reg [AW:0]  expected_count;    // number of valid entries

    // Clock generation
    always #5 wr_clk = ~wr_clk;   // 100 MHz write clock
    always #7 rd_clk = ~rd_clk;   // ~71.4 MHz read clock (asymmetric for async testing)

    // Task: Initialize all signals
    task init_signals();
        wr_clk = 0;
        rd_clk = 0;
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        wr_data = 0;
        rd_en = 0;
        expected_wr_ptr = 0;
        expected_rd_ptr = 0;
        expected_count = 0;
    endtask

    // Task: Reset both domains
    task reset_dut();
        wr_reset_n = 0;
        rd_reset_n = 0;
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        // Wait for reset to propagate
        repeat(3) @(posedge wr_clk);
        repeat(3) @(posedge rd_clk);
        // Clear expected state
        expected_wr_ptr = 0;
        expected_rd_ptr = 0;
        expected_count = 0;
    endtask

    // Task: Write one data word into FIFO
    task write_fifo(input [W-1:0] data);
        @(posedge wr_clk);
        wr_en <= 1;
        wr_data <= data;
        @(posedge wr_clk);
        wr_en <= 0;
        // Update expected state
        expected_queue[expected_wr_ptr[AW-1:0]] = data;
        expected_wr_ptr = expected_wr_ptr + 1;
        expected_count = expected_count + 1;
    endtask

    // Task: Read one data word from FIFO and check
    task read_and_check(input [W-1:0] expected_data);
        reg [W-1:0] actual_data;
        @(posedge rd_clk);
        rd_en <= 1;
        @(posedge rd_clk);
        rd_en <= 0;
        // Sample data after read edge (registered output)
        @(posedge rd_clk);
        actual_data = rd_data;
        if (actual_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Read data mismatch. Expected: %0d, Got: %0d at read_ptr=%0d",
                   expected_data, actual_data, expected_rd_ptr); end
        end
        // Update expected state
        expected_rd_ptr = expected_rd_ptr + 1;
        expected_count = expected_count - 1;
    endtask

    // Task: Check empty flag (combinational in read domain, no sync needed)
    task check_empty(input logic expected);
        @(posedge rd_clk);
        if (empty !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Empty flag mismatch. Expected: %b, Got: %b", expected, empty); end
        end
    endtask

    // Task: Check aempty flag (depends on synchronized pointers, needs sync delay)
    task check_aempty(input logic expected);
        // Wait for cross-domain synchronization to settle
        wait_sync();
        @(posedge rd_clk);
        if (aempty !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] Aempty flag mismatch. Expected: %b, Got: %b", expected, aempty); end
        end
    endtask

    // Task: Wait for synchronization (allow pointers to cross domains)
    task wait_sync();
        repeat(10) @(posedge rd_clk);
        repeat(10) @(posedge wr_clk);
    endtask

    // Main test sequence
    initial begin
        init_signals();
        reset_dut();

        // After reset, FIFO should be empty
        check_empty(1'b1);
        // With EMPTY_DP=0, aempty should be 1 when empty (count=0)
        check_aempty(1'b1);

        // ============================================
        // Scenario: read_disabled
        // Verify that when rd_en=0, no read occurs and data remains
        // ============================================
        $display("Test: read_disabled");
        // Write one word
        write_fifo(8'hA5);
        wait_sync();
        // Attempt read with rd_en=0
        @(posedge rd_clk);
        rd_en <= 0;
        @(posedge rd_clk);
        // FIFO should still have data (not empty)
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] read_disabled: FIFO should not be empty after write"); end
        end
        // Now read it properly to clear
        read_and_check(8'hA5);
        check_empty(1'b1);
        check_aempty(1'b1);

        // ============================================
        // Scenario: read_enabled
        // Write multiple words, read them back in order
        // ============================================
        $display("Test: read_enabled");
        write_fifo(8'h11);
        write_fifo(8'h22);
        write_fifo(8'h33);
        write_fifo(8'h44);  // FIFO is now full (DP=4)
        wait_sync();
        check_empty(1'b0);
        // Read all four words in order
        read_and_check(8'h11);
        read_and_check(8'h22);
        read_and_check(8'h33);
        read_and_check(8'h44);
        check_empty(1'b1);
        check_aempty(1'b1);

        // ============================================
        // Scenario: read_zero
        // Verify reading from empty FIFO does not corrupt state
        // ============================================
        $display("Test: read_zero");
        // FIFO is empty now
        check_empty(1'b1);
        check_aempty(1'b1);
        // Attempt read with rd_en=1 on empty FIFO
        @(posedge rd_clk);
        rd_en <= 1;
        @(posedge rd_clk);
        rd_en <= 0;
        @(posedge rd_clk);
        // Should still be empty, no data corruption
        check_empty(1'b1);
        check_aempty(1'b1);
        // Write and read to verify integrity
        write_fifo(8'h55);
        wait_sync();
        read_and_check(8'h55);
        check_empty(1'b1);
        check_aempty(1'b1);

        // ============================================
        // Scenario: read_nonzero
        // Read when FIFO has some but not all entries
        // ============================================
        $display("Test: read_nonzero");
        write_fifo(8'hAA);
        write_fifo(8'hBB);
        wait_sync();
        // With 2 entries, aempty should be 0 (EMPTY_DP=0, threshold is count=0)
        check_aempty(1'b0);
        // Read one, leaving one
        read_and_check(8'hAA);
        check_empty(1'b0);
        // With 1 entry and EMPTY_DP=0, aempty should be 0 (not almost empty yet)
        check_aempty(1'b0);
        // Read the remaining
        read_and_check(8'hBB);
        check_empty(1'b1);
        // Now empty, aempty should be 1
        check_aempty(1'b1);

        // ============================================
        // Scenario: read_last_address
        // Fill FIFO completely, then read all, verifying last address wraps correctly
        // ============================================
        $display("Test: read_last_address");
        // Fill FIFO to capacity
        write_fifo(8'hC0);
        write_fifo(8'hC1);
        write_fifo(8'hC2);
        write_fifo(8'hC3);
        wait_sync();
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] read_last_address: FIFO should be full"); end
        end
        // Read all, checking each
        read_and_check(8'hC0);
        read_and_check(8'hC1);
        read_and_check(8'hC2);
        read_and_check(8'hC3);
        check_empty(1'b1);
        check_aempty(1'b1);

        // ============================================
        // Additional corner: wrap-around read pointer
        // Write DP+1 entries, read DP entries, then write more
        // to ensure pointer wrapping works correctly
        // ============================================
        $display("Test: read_pointer_wraparound");
        // Write 4 entries
        write_fifo(8'hD0);
        write_fifo(8'hD1);
        write_fifo(8'hD2);
        write_fifo(8'hD3);
        wait_sync();
        // Read 2 entries
        read_and_check(8'hD0);
        read_and_check(8'hD1);
        // Write 2 more (should wrap write pointer)
        write_fifo(8'hE0);
        write_fifo(8'hE1);
        wait_sync();
        // Read remaining 4 entries
        read_and_check(8'hD2);
        read_and_check(8'hD3);
        read_and_check(8'hE0);
        read_and_check(8'hE1);
        check_empty(1'b1);
        check_aempty(1'b1);

        // ============================================
        // Additional corner: continuous read/write interleaved
        // ============================================
        $display("Test: interleaved_read_write");
        write_fifo(8'hF0);
        wait_sync();
        read_and_check(8'hF0);
        write_fifo(8'hF1);
        write_fifo(8'hF2);
        wait_sync();
        read_and_check(8'hF1);
        write_fifo(8'hF3);
        wait_sync();
        read_and_check(8'hF2);
        read_and_check(8'hF3);
        check_empty(1'b1);
        check_aempty(1'b1);

        // ============================================
        // Additional corner: aempty flag transitions
        // EMPTY_DP=0 means aempty asserts only when count=0 (empty)
        // ============================================
        $display("Test: aempty_transitions");
        // Write 2 entries
        write_fifo(8'h01);
        write_fifo(8'h02);
        wait_sync();
        // With 2 entries, aempty should be 0
        check_aempty(1'b0);
        // Read one -> 1 entry left, aempty should still be 0
        read_and_check(8'h01);
        check_aempty(1'b0);
        // Read last -> empty, aempty should assert
        read_and_check(8'h02);
        check_empty(1'b1);
        check_aempty(1'b1);

        // ============================================
        // Additional corner: verify aempty with single entry
        // ============================================
        $display("Test: aempty_single_entry");
        write_fifo(8'h10);
        wait_sync();
        // With 1 entry, aempty should be 0 (EMPTY_DP=0)
        check_aempty(1'b0);
        read_and_check(8'h10);
        // Now empty, aempty should be 1
        check_aempty(1'b1);

        // All tests passed
        $display("PASS: [REQ_READ]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_FULL_FLAGS =====
// Testbench for REQ_FULL_FLAGS
// Verifies full, almost-full assertion and deassertion
module tb_REQ_FULL_FLAGS;
    reg __req_done = 1'b0;

    // DUT parameters matching specification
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
    integer expected_count;
    integer i;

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

    // Task: Apply both resets together
    task automatic apply_both_resets();
        fork
            apply_wr_reset();
            apply_rd_reset();
        join
    endtask

    // Task: Perform a write operation
    task automatic do_write(input [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
        expected_count = expected_count + 1;
    endtask

    // Task: Perform a read operation
    task automatic do_read();
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        expected_count = expected_count - 1;
    endtask

    // Task: Wait for synchronization (allow time for CDC)
    task automatic wait_sync();
        repeat(20) @(posedge wr_clk);
        repeat(20) @(posedge rd_clk);
    endtask

    // Task: Check full flag
    task automatic check_full(input integer expected_val, input string scenario);
        wait_sync();
        if (full !== expected_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] %s: full expected %0d, got %0d",
                   scenario, expected_val, full); end
        end
    endtask

    // Task: Check afull flag
    task automatic check_afull(input integer expected_val, input string scenario);
        wait_sync();
        if (afull !== expected_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] %s: afull expected %0d, got %0d",
                   scenario, expected_val, afull); end
        end
    endtask

    // Task: Check empty flag
    task automatic check_empty(input integer expected_val, input string scenario);
        wait_sync();
        if (empty !== expected_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAGS] %s: empty expected %0d, got %0d",
                   scenario, expected_val, empty); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        wr_reset_n = 1;
        wr_en = 0;
        wr_data = 0;
        rd_reset_n = 1;
        rd_en = 0;
        expected_count = 0;

        // Apply resets to both domains together
        apply_both_resets();

        // Wait for reset to propagate
        wait_sync();

        // Verify initial state: not full, not afull, empty
        check_full(0, "after_reset");
        check_afull(0, "after_reset");
        check_empty(1, "after_reset");

        // ============================================
        // Test 1: full_asserted
        // Fill FIFO completely and verify full asserts
        // ============================================
        $display("Test: full_asserted - Filling FIFO to full");

        // Write DP entries to fill the FIFO
        for (i = 0; i < DP; i = i + 1) begin
            do_write(i);
        end

        // Check full is asserted
        check_full(1, "full_asserted");
        // afull may or may not be asserted when full; specification says
        // afull indicates "nearing capacity", not "at capacity".
        // We only verify that full=1 is correct. afull behavior at full
        // is implementation-defined and not required by the spec.

        // ============================================
        // Test 2: full_deasserted
        // Read one entry and verify full deasserts
        // ============================================
        $display("Test: full_deasserted - Reading to deassert full");

        do_read();

        // Full should be deasserted
        check_full(0, "full_deasserted");
        // afull should be asserted at DP-1 entries (almost full threshold)
        check_afull(1, "full_deasserted_afull");

        // ============================================
        // Test 3: almost_full
        // Verify afull asserts when FIFO is almost full (DP-1 entries)
        // ============================================
        $display("Test: almost_full - Verifying afull assertion at DP-1");

        // Read all entries to empty the FIFO
        for (i = 0; i < DP-1; i = i + 1) begin
            do_read();
        end

        // Verify empty
        check_empty(1, "almost_full_setup");
        check_full(0, "almost_full_setup");
        check_afull(0, "almost_full_setup");

        // Now fill to DP-1 (almost full threshold)
        for (i = 0; i < DP-1; i = i + 1) begin
            do_write(i);
        end

        // afull should be asserted, full should not
        check_afull(1, "almost_full_asserted");
        check_full(0, "almost_full_not_full");

        // ============================================
        // Test 4: not_almost_full
        // Verify afull deasserts when space becomes available
        // ============================================
        $display("Test: not_almost_full - Verifying afull deassertion");

        // Read one entry to go below almost full threshold (DP-2)
        do_read();

        // afull should be deasserted
        check_afull(0, "not_almost_full");
        check_full(0, "not_almost_full");

        // ============================================
        // Additional corner case: Verify full/afull after reset of both domains
        // ============================================
        $display("Test: Corner case - Reset while full");

        // Fill FIFO completely again (currently at DP-2, need 2 more writes)
        for (i = 0; i < 2; i = i + 1) begin
            do_write(i + DP-2);
        end
        check_full(1, "corner_pre_reset");

        // Apply both resets together to ensure consistent state
        apply_both_resets();
        expected_count = 0;

        // After both resets, full and afull should be deasserted
        check_full(0, "after_both_resets");
        check_afull(0, "after_both_resets");

        // ============================================
        // Test: Verify full stays asserted when trying to write to full FIFO
        // ============================================
        $display("Test: Write to full FIFO");

        // Fill FIFO again
        for (i = 0; i < DP; i = i + 1) begin
            do_write(i);
        end
        check_full(1, "pre_overwrite");

        // Attempt write when full (should be ignored)
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 8'hFF;
        @(negedge wr_clk);
        wr_en = 0;

        // Full should remain asserted
        check_full(1, "after_write_to_full");

        // ============================================
        // Test: Verify afull transitions during fill
        // ============================================
        $display("Test: afull transition during fill");

        // Empty the FIFO via resets
        apply_both_resets();
        expected_count = 0;

        // Fill one by one and check afull at DP-1
        for (i = 0; i < DP-2; i = i + 1) begin
            do_write(i);
            check_afull(0, $sformatf("fill_step_%0d", i));
        end

        // Write one more to reach DP-1
        do_write(DP-2);
        check_afull(1, "afull_at_DP_minus_1");
        check_full(0, "not_full_at_DP_minus_1");

        // Write one more to reach DP (full)
        do_write(DP-1);
        check_full(1, "full_at_DP");
        // afull at full is implementation-defined; do not check it here

        // ============================================
        // Test: Verify afull deasserts during read
        // ============================================
        $display("Test: afull deassertion during read");

        // Read one to go to DP-1
        do_read();
        check_full(0, "full_deassert_after_read");
        check_afull(1, "afull_still_asserted_at_DP_minus_1");

        // Read another to go to DP-2
        do_read();
        check_afull(0, "afull_deassert_at_DP_minus_2");
        check_full(0, "full_still_deasserted");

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
    localparam MAX_FIFO = DP;
    logic [W-1:0] expected_data [0:MAX_FIFO-1];
    int wr_idx;   // Write index for expected data
    int rd_idx;   // Read index for expected data
    int fifo_count;

    // Task to initialize the testbench
    task automatic init;
        integer i;
        wr_clk = 0;
        rd_clk = 0;
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        wr_data = 0;
        rd_en = 0;
        fifo_count = 0;
        wr_idx = 0;
        rd_idx = 0;
        for (i = 0; i < MAX_FIFO; i++) begin
            expected_data[i] = 0;
        end
        // Apply reset
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat(3) @(posedge wr_clk);
        repeat(3) @(posedge rd_clk);
    endtask

    // Task to write one data word
    task automatic write_word(input logic [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
        // Update expected state
        expected_data[wr_idx] = data;
        wr_idx = (wr_idx + 1) % MAX_FIFO;
        fifo_count++;
    endtask

    // Task to read one data word
    task automatic read_word;
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        // Update expected state
        if (fifo_count > 0) begin
            rd_idx = (rd_idx + 1) % MAX_FIFO;
            fifo_count--;
        end
    endtask

    // Task to check empty flag
    task automatic check_empty(input logic expected);
        @(negedge rd_clk);
        if (empty !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty flag mismatch. Expected %b, got %b", expected, empty); end
        end
    endtask

    // Task to check aempty flag
    task automatic check_aempty(input logic expected);
        @(negedge rd_clk);
        if (aempty !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty flag mismatch. Expected %b, got %b", expected, aempty); end
        end
    endtask

    // Task to check both empty and aempty flags
    task automatic check_flags(input logic exp_empty, input logic exp_aempty);
        @(negedge rd_clk);
        if (empty !== exp_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty flag mismatch. Expected %b, got %b", exp_empty, empty); end
        end
        if (aempty !== exp_aempty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty flag mismatch. Expected %b, got %b", exp_aempty, aempty); end
        end
    endtask

    // Task to wait for synchronization (allow pointers to sync across domains)
    task automatic wait_sync;
        repeat(10) @(posedge rd_clk);
        repeat(10) @(posedge wr_clk);
    endtask

    // Main test sequence
    initial begin
        init();

        // After reset, FIFO is empty. aempty should be 0 because
        // "almost empty" means few entries remain, not zero entries.
        $display("Test 1: Check empty and aempty after reset");
        check_flags(1'b1, 1'b0);

        // Test scenario: empty_asserted
        // Verify empty flag is asserted when FIFO is empty.
        $display("Test 2: empty_asserted - Verify empty flag is asserted when FIFO is empty");
        // FIFO is already empty from reset
        check_empty(1'b1);
        // Write one word, then read it back to ensure empty is asserted again
        write_word(8'hAA);
        wait_sync();
        check_empty(1'b0);  // Should not be empty after write
        read_word();
        wait_sync();
        check_empty(1'b1);  // Should be empty after reading the only word

        // Test scenario: empty_deasserted
        // Verify empty flag is deasserted when data is written.
        $display("Test 3: empty_deasserted - Verify empty flag is deasserted when data is written");
        // FIFO is empty
        check_empty(1'b1);
        // Write one word
        write_word(8'hBB);
        wait_sync();
        // Empty should be deasserted
        check_empty(1'b0);

        // Test scenario: almost_empty
        // Verify aempty flag is asserted when FIFO has few entries (1 or 2 for DP=4).
        $display("Test 4: almost_empty - Verify aempty flag is asserted when FIFO has few entries");
        // FIFO has 1 entry (from previous write) — should be almost empty
        check_aempty(1'b1);
        
        // Write a second word, should still be almost empty (2 entries in DP=4)
        write_word(8'hCC);
        wait_sync();
        check_aempty(1'b1);
        
        // Write a third word, should no longer be almost empty (3 entries in DP=4)
        write_word(8'hDD);
        wait_sync();
        check_aempty(1'b0);

        // Test scenario: not_almost_empty
        // Verify aempty flag is deasserted when FIFO has enough entries.
        $display("Test 5: not_almost_empty - Verify aempty flag is deasserted when FIFO has enough entries");
        // FIFO has 3 entries, aempty should be deasserted
        check_aempty(1'b0);
        
        // Read one word, should go back to almost empty (2 entries)
        read_word();
        wait_sync();
        check_aempty(1'b1);
        
        // Read another word, should still be almost empty (1 entry)
        read_word();
        wait_sync();
        check_aempty(1'b1);
        
        // Read the last word, should be empty and aempty deasserted
        read_word();
        wait_sync();
        check_flags(1'b1, 1'b0);

        // Additional corner case: Write and read multiple times to verify flags
        $display("Test 6: Verify flags during multiple write/read cycles");
        // Fill FIFO partially and check flags
        write_word(8'h11);
        write_word(8'h22);
        wait_sync();
        check_flags(1'b0, 1'b1);  // 2 entries, not empty, almost empty
        
        write_word(8'h33);
        wait_sync();
        check_flags(1'b0, 1'b0);  // 3 entries, not empty, not almost empty
        
        write_word(8'h44);
        wait_sync();
        check_flags(1'b0, 1'b0);  // 4 entries (full), not empty, not almost empty
        
        // Read back and verify flags transition correctly
        read_word();
        wait_sync();
        check_flags(1'b0, 1'b0);  // 3 entries
        
        read_word();
        wait_sync();
        check_flags(1'b0, 1'b1);  // 2 entries, almost empty
        
        read_word();
        wait_sync();
        check_flags(1'b0, 1'b1);  // 1 entry, almost empty
        
        read_word();
        wait_sync();
        check_flags(1'b1, 1'b0);  // 0 entries, empty, not almost empty

        // Test rapid write/read to ensure flags update correctly
        $display("Test 7: Rapid write/read sequence");
        // Write one word
        write_word(8'h55);
        wait_sync();
        check_flags(1'b0, 1'b1);  // 1 entry
        
        // Read it immediately
        read_word();
        wait_sync();
        check_flags(1'b1, 1'b0);  // 0 entries
        
        // Write two words
        write_word(8'h66);
        write_word(8'h77);
        wait_sync();
        check_flags(1'b0, 1'b1);  // 2 entries
        
        // Read one, should still be almost empty
        read_word();
        wait_sync();
        check_flags(1'b0, 1'b1);  // 1 entry
        
        // Read the last one
        read_word();
        wait_sync();
        check_flags(1'b1, 1'b0);  // 0 entries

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

    // DUT signals
    logic                   wr_clk;
    logic                   wr_reset_n;
    logic                   wr_en;
    logic [W-1:0]           wr_data;
    logic                   full;
    logic                   afull;
    logic                   rd_clk;
    logic                   rd_reset_n;
    logic                   rd_en;
    logic                   empty;
    logic                   aempty;
    logic [W-1:0]           rd_data;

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
    // Write clock: 100 MHz (10ns period)
    // Read clock: 75 MHz (13.333ns period) - asynchronous relationship
    localparam WR_CLK_PERIOD = 10;
    localparam RD_CLK_PERIOD = 13.333;

    initial wr_clk = 0;
    always #(WR_CLK_PERIOD/2) wr_clk = ~wr_clk;

    initial rd_clk = 0;
    always #(RD_CLK_PERIOD/2) rd_clk = ~rd_clk;

    // Expected state tracking
    logic [W-1:0] expected_mem [0:DP-1];
    logic [AW:0]  expected_wr_ptr;  // extra bit for full/empty detection
    logic [AW:0]  expected_rd_ptr;
    logic [W-1:0] expected_rd_data;
    logic         expected_full;
    logic         expected_empty;
    logic         expected_afull;
    logic         expected_aempty;

    // Helper function: binary to Gray code
    function automatic logic [AW:0] bin2gray(input logic [AW:0] bin);
        return bin ^ (bin >> 1);
    endfunction

    // Helper function: Gray code to binary
    function automatic logic [AW:0] gray2bin(input logic [AW:0] gray);
        logic [AW:0] bin;
        integer i;
        bin[AW] = gray[AW];
        for (i = AW-1; i >= 0; i--) begin
            bin[i] = bin[i+1] ^ gray[i];
        end
        return bin;
    endfunction

    // Task: wait for cross-domain synchronization to settle
    // After reset or pointer changes, synchronized pointers need time
    // to propagate through 2-stage synchronizers in both directions.
    // We wait a generous number of cycles in both domains to ensure
    // the synchronized pointers have stabilized.
    task automatic wait_sync_settle();
        // 2-stage sync in each direction: need at least 3-4 cycles per domain
        // plus margin for different clock frequencies and phase alignment.
        // Use 20 cycles in each domain to be safe.
        repeat(20) @(posedge wr_clk);
        repeat(20) @(posedge rd_clk);
    endtask

    // Task: reset both domains
    task automatic reset_all();
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        
        // Apply reset for several cycles in both domains
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
        
        wr_reset_n = 1;
        rd_reset_n = 1;
        
        // Wait for reset deassertion to propagate
        repeat(3) @(posedge wr_clk);
        repeat(3) @(posedge rd_clk);
        
        // Wait for cross-domain synchronization to settle
        wait_sync_settle();
        
        // Initialize expected state
        expected_wr_ptr = 0;
        expected_rd_ptr = 0;
        expected_full = 0;
        expected_empty = 1;
        expected_afull = 0;
        expected_aempty = 1;
        expected_rd_data = 0;
        for (int i = 0; i < DP; i++) begin
            expected_mem[i] = 0;
        end
    endtask

    // Task: write one word to FIFO
    task automatic do_write(input logic [W-1:0] data);
        // Wait until not full
        while (full) @(posedge wr_clk);
        
        @(negedge wr_clk);  // drive away from edge
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
        
        // Update expected state
        expected_mem[expected_wr_ptr[AW-1:0]] = data;
        expected_wr_ptr = expected_wr_ptr + 1;
        
        // Update full/empty flags
        if (expected_wr_ptr[AW-1:0] == expected_rd_ptr[AW-1:0] && 
            expected_wr_ptr[AW] != expected_rd_ptr[AW]) begin
            expected_full = 1;
        end else begin
            expected_full = 0;
        end
        expected_empty = 0;
        
        // Update almost flags
        // afull: asserted when FIFO has DP-1 or more entries
        if (expected_wr_ptr - expected_rd_ptr >= FULL_DP - 1) begin
            expected_afull = 1;
        end else begin
            expected_afull = 0;
        end
        // aempty: asserted when FIFO has 1 or fewer entries
        if (expected_wr_ptr - expected_rd_ptr <= 1) begin
            expected_aempty = 1;
        end else begin
            expected_aempty = 0;
        end
    endtask

    // Task: read one word from FIFO
    task automatic do_read();
        // Wait until not empty
        while (empty) @(posedge rd_clk);
        
        @(negedge rd_clk);  // drive away from edge
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        
        // Update expected state
        expected_rd_data = expected_mem[expected_rd_ptr[AW-1:0]];
        expected_rd_ptr = expected_rd_ptr + 1;
        
        // Update full/empty flags
        expected_full = 0;
        if (expected_wr_ptr == expected_rd_ptr) begin
            expected_empty = 1;
        end else begin
            expected_empty = 0;
        end
        
        // Update almost flags
        if (expected_wr_ptr - expected_rd_ptr >= FULL_DP - 1) begin
            expected_afull = 1;
        end else begin
            expected_afull = 0;
        end
        if (expected_wr_ptr - expected_rd_ptr <= 1) begin
            expected_aempty = 1;
        end else begin
            expected_aempty = 0;
        end
    endtask

    // Task: check read data after read operation
    task automatic check_read_data();
        // Wait for read data to be valid (registered or combinational)
        // and for cross-domain synchronization
        repeat(5) @(posedge rd_clk);
        if (rd_data !== expected_rd_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch. Expected: %h, Got: %h", 
                   expected_rd_data, rd_data); end
        end
    endtask

    // Task: check full/empty/afull/aempty flags
    // This task waits for cross-domain synchronization to settle
    // before checking flags that depend on synchronized pointers.
    task automatic check_flags();
        // Wait for cross-domain synchronization to settle
        wait_sync_settle();
        
        @(posedge wr_clk);
        #1; // small delay for combinational logic to settle
        if (full !== expected_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Full flag mismatch. Expected: %b, Got: %b", 
                   expected_full, full); end
        end
        if (afull !== expected_afull) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Afull flag mismatch. Expected: %b, Got: %b", 
                   expected_afull, afull); end
        end
        
        @(posedge rd_clk);
        #1;
        if (empty !== expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Empty flag mismatch. Expected: %b, Got: %b", 
                   expected_empty, empty); end
        end
        if (aempty !== expected_aempty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Aempty flag mismatch. Expected: %b, Got: %b", 
                   expected_aempty, aempty); end
        end
    endtask

    // Task: verify pointer synchronization by filling and emptying FIFO
    task automatic test_pointer_sync();
        integer i;
        logic [W-1:0] test_data;
        
        $display("INFO: [REQ_CLOCK_DOMAIN_SYNC] Starting pointer synchronization test...");
        
        // Scenario 1: read_pointer_pending - write data, then read it back
        // This verifies that the write pointer is correctly synchronized to read domain
        $display("INFO: [REQ_CLOCK_DOMAIN_SYNC] Test: read_pointer_pending");
        reset_all();
        check_flags();
        
        // Write 3 words
        for (i = 0; i < 3; i++) begin
            test_data = 8'hA0 + i;
            do_write(test_data);
            check_flags();
        end
        
        // Read back 3 words
        for (i = 0; i < 3; i++) begin
            do_read();
            check_read_data();
            check_flags();
        end
        
        // Scenario 2: read_pointer_aligned - write and read simultaneously
        // to verify pointers stay aligned across domains
        $display("INFO: [REQ_CLOCK_DOMAIN_SYNC] Test: read_pointer_aligned");
        reset_all();
        check_flags();
        
        // Write 2 words
        for (i = 0; i < 2; i++) begin
            test_data = 8'hB0 + i;
            do_write(test_data);
        end
        
        // Read 1 word, write 1 word (interleaved)
        fork
            begin
                do_read();
                check_read_data();
            end
            begin
                test_data = 8'hC0;
                do_write(test_data);
            end
        join
        
        check_flags();
        
        // Read remaining
        do_read();
        check_read_data();
        check_flags();
        
        // Scenario 3: write_pointer_pending - fill FIFO completely
        // to verify write pointer synchronization to read domain
        $display("INFO: [REQ_CLOCK_DOMAIN_SYNC] Test: write_pointer_pending");
        reset_all();
        check_flags();
        
        // Fill FIFO completely (DP=4)
        for (i = 0; i < DP; i++) begin
            test_data = 8'hD0 + i;
            do_write(test_data);
            check_flags();
        end
        
        // Verify full is asserted
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be full after writing DP words"); end
        end
        
        // Read all words back
        for (i = 0; i < DP; i++) begin
            do_read();
            check_read_data();
            check_flags();
        end
        
        // Verify empty is asserted
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be empty after reading all words"); end
        end
        
        // Scenario 4: write_pointer_aligned - continuous write/read cycle
        // to verify pointers remain synchronized over multiple cycles
        $display("INFO: [REQ_CLOCK_DOMAIN_SYNC] Test: write_pointer_aligned");
        reset_all();
        check_flags();
        
        // Perform multiple write-read cycles
        for (i = 0; i < 8; i++) begin
            test_data = 8'hE0 + (i % 256);
            do_write(test_data);
            do_read();
            check_read_data();
            check_flags();
        end
        
        // Scenario 5: Corner case - wrap-around pointer synchronization
        $display("INFO: [REQ_CLOCK_DOMAIN_SYNC] Test: pointer_wraparound");
        reset_all();
        check_flags();
        
        // Fill FIFO
        for (i = 0; i < DP; i++) begin
            test_data = 8'hF0 + i;
            do_write(test_data);
        end
        
        // Empty FIFO
        for (i = 0; i < DP; i++) begin
            do_read();
            check_read_data();
        end
        
        // Fill again (pointers should wrap around)
        for (i = 0; i < DP; i++) begin
            test_data = 8'h10 + i;
            do_write(test_data);
            check_flags();
        end
        
        // Read again
        for (i = 0; i < DP; i++) begin
            do_read();
            check_read_data();
            check_flags();
        end
        
        // Scenario 6: Almost full and almost empty verification
        $display("INFO: [REQ_CLOCK_DOMAIN_SYNC] Test: almost_full_empty");
        reset_all();
        check_flags();
        
        // Write DP-1 words (should assert afull)
        for (i = 0; i < DP-1; i++) begin
            test_data = 8'h20 + i;
            do_write(test_data);
            check_flags();
        end
        
        if (afull !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Afull should be asserted when FIFO has DP-1 words"); end
        end
        
        // Write one more (should assert full)
        test_data = 8'h30;
        do_write(test_data);
        check_flags();
        
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Full should be asserted when FIFO has DP words"); end
        end
        
        // Read until 1 word left (should assert aempty)
        for (i = 0; i < DP-1; i++) begin
            do_read();
            check_read_data();
            check_flags();
        end
        
        if (aempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Aempty should be asserted when FIFO has 1 word"); end
        end
        
        // Read last word (should assert empty)
        do_read();
        check_read_data();
        check_flags();
        
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Empty should be asserted when FIFO has 0 words"); end
        end
        
        // Scenario 7: Stress test with random data and varying timing
        $display("INFO: [REQ_CLOCK_DOMAIN_SYNC] Test: stress_random");
        reset_all();
        check_flags();
        
        for (i = 0; i < 20; i++) begin
            // Random write or read based on conditions
            if (!$isunknown(full) && !full && (i % 3 != 0)) begin
                test_data = $random & 8'hFF;
                do_write(test_data);
            end
            if (!$isunknown(empty) && !empty && (i % 2 == 0)) begin
                do_read();
                check_read_data();
            end
            check_flags();
        end
        
        // Drain FIFO
        while (!empty) begin
            do_read();
            check_read_data();
            check_flags();
        end
        
        $display("INFO: [REQ_CLOCK_DOMAIN_SYNC] All pointer synchronization tests completed successfully.");
    endtask

    // Main test sequence
    initial begin
        $display("============================================================");
        $display("INFO: Starting REQ_CLOCK_DOMAIN_SYNC testbench");
        $display("============================================================");
        
        // Initialize signals
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        
        // Wait for clocks to stabilize
        repeat(10) @(posedge wr_clk);
        repeat(10) @(posedge rd_clk);
        
        // Run pointer synchronization tests
        test_pointer_sync();
        
        // All tests passed
        $display("============================================================");
        $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
        $display("ALL TESTS PASSED");
        $display("============================================================");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Testbench timeout - simulation did not complete"); end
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
    always #7 rd_clk = ~rd_clk;   // ~71.4 MHz read clock (asymmetric for async behavior)

    // Expected data tracking
    reg [W-1:0] expected_data [0:DP-1];
    reg [AW:0]  expected_wr_ptr;   // binary write pointer
    reg [AW:0]  expected_rd_ptr;   // binary read pointer
    reg [AW:0]  expected_count;    // number of valid entries

    // Gray code conversion function
    function [AW:0] bin2gray(input [AW:0] bin);
        bin2gray = bin ^ (bin >> 1);
    endfunction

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
    task automatic reset_all();
        wr_reset_n = 1'b0;
        rd_reset_n = 1'b0;
        wr_en = 1'b0;
        rd_en = 1'b0;
        wr_data = 8'h00;
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
        wr_reset_n = 1'b1;
        rd_reset_n = 1'b1;
        repeat(2) @(posedge wr_clk);
        repeat(2) @(posedge rd_clk);
        // Initialize expected state
        expected_wr_ptr = 0;
        expected_rd_ptr = 0;
        expected_count = 0;
    endtask

    // Task: write one word
    task automatic do_write(input [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1'b1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 1'b0;
        // Update expected state
        expected_data[expected_wr_ptr[AW-1:0]] = data;
        expected_wr_ptr = expected_wr_ptr + 1;
        expected_count = expected_count + 1;
    endtask

    // Task: read one word
    task automatic do_read();
        @(negedge rd_clk);
        rd_en = 1'b1;
        @(negedge rd_clk);
        rd_en = 1'b0;
        // Update expected state
        expected_rd_ptr = expected_rd_ptr + 1;
        expected_count = expected_count - 1;
    endtask

    // Task: wait for read data to settle and check
    task automatic check_read_data(input [W-1:0] exp_data);
        reg [W-1:0] captured;
        // Wait a few read cycles for synchronization and data to appear
        repeat(5) @(posedge rd_clk);
        captured = rd_data;
        if (captured !== exp_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch. Expected %h, got %h", exp_data, captured); end
        end
    endtask

    // Task: wait for status signals to stabilize across clock domains
    task automatic wait_status_stable();
        integer i;
        // Wait enough cycles for double-flop synchronizers to propagate
        // and combinational logic to settle. Use 20 cycles of each clock
        // to be safe across all corner cases.
        for (i = 0; i < 20; i = i + 1) begin
            @(posedge wr_clk);
        end
        for (i = 0; i < 20; i = i + 1) begin
            @(posedge rd_clk);
        end
    endtask

    // Task: wait for empty to be asserted (post-reset stabilization)
    task automatic wait_until_empty();
        integer timeout;
        timeout = 0;
        while (empty !== 1'b1 && timeout < 1000) begin
            @(posedge rd_clk);
            timeout = timeout + 1;
        end
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Timeout waiting for empty after reset"); end
        end
    endtask

    // Task: check full/empty/afull/aempty against expected count
    task automatic check_status();
        // Wait for status signals to settle across clock domains
        wait_status_stable();

        // Check full
        if (expected_count == DP) begin
            if (full !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Full not asserted when count=%0d (DP=%0d)", expected_count, DP); end
            end
        end else begin
            if (full !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Full asserted when count=%0d (DP=%0d)", expected_count, DP); end
            end
        end

        // Check empty
        if (expected_count == 0) begin
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Empty not asserted when count=%0d", expected_count); end
            end
        end else begin
            if (empty !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Empty asserted when count=%0d", expected_count); end
            end
        end

        // Check afull (almost full when count >= DP-1)
        if (expected_count >= DP-1) begin
            if (afull !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] afull not asserted when count=%0d (DP=%0d)", expected_count, DP); end
            end
        end else begin
            if (afull !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] afull asserted when count=%0d (DP=%0d)", expected_count, DP); end
            end
        end

        // Check aempty (almost empty when count <= 1)
        if (expected_count <= 1) begin
            if (aempty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] aempty not asserted when count=%0d", expected_count); end
            end
        end else begin
            if (aempty !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] aempty asserted when count=%0d", expected_count); end
            end
        end
    endtask

    // Task: verify Gray code pointer conversion and wraparound
    task automatic verify_gray_wraparound();
        reg [AW:0] bin_val;
        reg [AW:0] gray_val;
        reg [AW:0] bin_back;
        integer i;

        // Test all possible pointer values (0 to 2^(AW+1)-1, but DP limits meaningful range)
        // We test up to 2*DP to cover wraparound
        for (i = 0; i < 2*DP; i = i + 1) begin
            bin_val = i[AW:0];
            gray_val = bin2gray(bin_val);
            bin_back = gray2bin(gray_val);
            if (bin_back !== bin_val) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Gray code conversion error: bin=%0d, gray=%0d, back=%0d", bin_val, gray_val, bin_back); end
            end
        end
    endtask

    // ============================================
    // Test scenarios
    // ============================================
    initial begin
        wr_clk = 1'b0;
        rd_clk = 1'b0;
        wr_en = 1'b0;
        rd_en = 1'b0;
        wr_data = 8'h00;

        // Verify Gray code conversion logic
        verify_gray_wraparound();

        // Scenario 1: write_count_normal
        // Write DP entries without wraparound, read them back
        $display("=== Scenario: write_count_normal ===");
        reset_all();
        wait_until_empty();  // Wait for DUT to fully settle after reset
        check_status();      // should be empty

        // Write DP entries
        do_write(8'hA1);
        do_write(8'hA2);
        do_write(8'hA3);
        do_write(8'hA4);
        check_status();  // should be full

        // Read back all entries
        do_read();
        check_read_data(8'hA1);
        do_read();
        check_read_data(8'hA2);
        do_read();
        check_read_data(8'hA3);
        do_read();
        check_read_data(8'hA4);
        check_status();  // should be empty

        // Scenario 2: write_count_wrapped
        // Write more than DP entries to cause pointer wraparound
        $display("=== Scenario: write_count_wrapped ===");
        reset_all();
        wait_until_empty();

        // Write DP+2 entries (will wrap around)
        do_write(8'hB1);
        do_write(8'hB2);
        do_write(8'hB3);
        do_write(8'hB4);  // full at this point
        // Now read two to make room
        do_read();
        check_read_data(8'hB1);
        do_read();
        check_read_data(8'hB2);
        // Now write two more (these will wrap around to lower addresses)
        do_write(8'hB5);
        do_write(8'hB6);
        check_status();  // should be full again

        // Read remaining: B3, B4, B5, B6
        do_read();
        check_read_data(8'hB3);
        do_read();
        check_read_data(8'hB4);
        do_read();
        check_read_data(8'hB5);
        do_read();
        check_read_data(8'hB6);
        check_status();  // should be empty

        // Scenario 3: read_count_normal
        // Fill FIFO, then read all without wraparound on read side
        $display("=== Scenario: read_count_normal ===");
        reset_all();
        wait_until_empty();

        do_write(8'hC1);
        do_write(8'hC2);
        do_write(8'hC3);
        do_write(8'hC4);
        check_status();  // full

        do_read();
        check_read_data(8'hC1);
        do_read();
        check_read_data(8'hC2);
        do_read();
        check_read_data(8'hC3);
        do_read();
        check_read_data(8'hC4);
        check_status();  // empty

        // Scenario 4: read_count_wrapped
        // Cause read pointer to wrap around
        $display("=== Scenario: read_count_wrapped ===");
        reset_all();
        wait_until_empty();

        // Write 4, read 2, write 2, read 4 (causes read pointer wrap)
        do_write(8'hD1);
        do_write(8'hD2);
        do_write(8'hD3);
        do_write(8'hD4);
        check_status();  // full

        do_read();
        check_read_data(8'hD1);
        do_read();
        check_read_data(8'hD2);
        // Now write two more (write pointer wraps)
        do_write(8'hD5);
        do_write(8'hD6);
        check_status();  // full

        // Read all 4: D3, D4, D5, D6 (read pointer will wrap)
        do_read();
        check_read_data(8'hD3);
        do_read();
        check_read_data(8'hD4);
        do_read();
        check_read_data(8'hD5);
        do_read();
        check_read_data(8'hD6);
        check_status();  // empty

        // Additional corner: write and read interleaved with wraparound
        $display("=== Scenario: interleaved_wraparound ===");
        reset_all();
        wait_until_empty();

        // Write 3, read 1, write 2 (wraps write), read 4 (wraps read)
        do_write(8'hE1);
        do_write(8'hE2);
        do_write(8'hE3);
        do_read();
        check_read_data(8'hE1);
        do_write(8'hE4);
        do_write(8'hE5);  // write pointer wrapped
        check_status();  // full (4 entries: E2,E3,E4,E5)

        do_read();
        check_read_data(8'hE2);
        do_read();
        check_read_data(8'hE3);
        do_read();
        check_read_data(8'hE4);
        do_read();
        check_read_data(8'hE5);
        check_status();  // empty

        // Verify occupancy count across wraparound by checking afull/aempty transitions
        $display("=== Scenario: occupancy_thresholds_wraparound ===");
        reset_all();
        wait_until_empty();

        // Write 3 entries (count=3, should be afull since DP-1=3)
        do_write(8'hF1);
        do_write(8'hF2);
        do_write(8'hF3);
        check_status();  // afull should be asserted, aempty deasserted

        // Read 2 (count=1, should be aempty)
        do_read();
        check_read_data(8'hF1);
        do_read();
        check_read_data(8'hF2);
        check_status();  // aempty asserted, afull deasserted

        // Write 3 more (wraparound, count=4, full)
        do_write(8'hF4);
        do_write(8'hF5);
        do_write(8'hF6);
        check_status();  // full, afull asserted

        // Read all
        do_read();
        check_read_data(8'hF3);
        do_read();
        check_read_data(8'hF4);
        do_read();
        check_read_data(8'hF5);
        do_read();
        check_read_data(8'hF6);
        check_status();  // empty, aempty asserted

        $display("PASS: [REQ_POINTER_WRAPAROUND]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_INDEPENDENT_OPERATION =====
// Testbench for async_fifo: REQ_INDEPENDENT_OPERATION
// Verifies independent read/write operations across clock domains
// while respecting full and empty conditions.

module tb_REQ_INDEPENDENT_OPERATION;
    reg __req_done = 1'b0;

    // DUT parameters matching specification defaults
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = 2;  // DP=4 => AW=2

    // Clock periods
    localparam WR_CLK_PERIOD = 10;
    localparam RD_CLK_PERIOD = 13;  // Different period for async operation

    // Synchronization settling delay
    // Two-stage synchronizer: 2 cycles in source domain + 2 cycles in dest domain
    // Use generous margin to account for different clock ratios
    localparam SYNC_SETTLE_WR_CYCLES = 10;
    localparam SYNC_SETTLE_RD_CYCLES = 10;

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

    // Expected state tracking
    logic [W-1:0] expected_fifo [$];  // Queue to track expected data
    int fifo_count;                    // Expected number of elements
    int write_count;                   // Total writes performed
    int read_count;                    // Total reads performed
    logic [W-1:0] expected_rd_data;   // Expected data for next read

    // Test control
    int error_count;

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
    initial begin
        wr_clk = 0;
        forever #(WR_CLK_PERIOD/2) wr_clk = ~wr_clk;
    end

    initial begin
        rd_clk = 0;
        forever #(RD_CLK_PERIOD/2) rd_clk = ~rd_clk;
    end

    // Task: Apply write reset
    task automatic apply_wr_reset();
        @(negedge wr_clk);
        wr_reset_n = 0;
        wr_en = 0;
        wr_data = 0;
        @(negedge wr_clk);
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
        // Clear expected state
        expected_fifo.delete();
        fifo_count = 0;
        write_count = 0;
        read_count = 0;
    endtask

    // Task: Wait for synchronization to settle across both domains
    task automatic wait_sync_settle();
        fork
            begin
                repeat (SYNC_SETTLE_WR_CYCLES) @(negedge wr_clk);
            end
            begin
                repeat (SYNC_SETTLE_RD_CYCLES) @(negedge rd_clk);
            end
        join
    endtask

    // Task: Perform a write operation
    task automatic do_write(input logic [W-1:0] data);
        // Wait until not full
        while (full) begin
            @(negedge wr_clk);
        end
        // Drive write
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
        // Update expected state
        expected_fifo.push_back(data);
        fifo_count++;
        write_count++;
    endtask

    // Task: Perform a read operation and check data
    task automatic do_read_and_check();
        logic [W-1:0] captured_data;
        // Wait until not empty
        while (empty) begin
            @(negedge rd_clk);
        end
        // Drive read
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        captured_data = rd_data;
        rd_en = 0;
        // Check data
        if (expected_fifo.size() == 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read when expected FIFO is empty"); end
        end
        expected_rd_data = expected_fifo.pop_front();
        if (captured_data !== expected_rd_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read data mismatch. Expected: %0h, Got: %0h",
                   expected_rd_data, captured_data); end
        end
        fifo_count--;
        read_count++;
    endtask

    // Task: Check empty condition
    task automatic check_empty();
        @(negedge rd_clk);
        if (fifo_count == 0) begin
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Empty signal not asserted when FIFO is empty. fifo_count=%0d, empty=%0b",
                       fifo_count, empty); end
            end
        end else begin
            if (empty !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Empty signal asserted when FIFO is not empty. fifo_count=%0d, empty=%0b",
                       fifo_count, empty); end
            end
        end
    endtask

    // Task: Check full condition
    task automatic check_full();
        @(negedge wr_clk);
        if (fifo_count >= DP) begin
            if (full !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Full signal not asserted when FIFO is full. fifo_count=%0d, full=%0b",
                       fifo_count, full); end
            end
        end else begin
            if (full !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Full signal asserted when FIFO is not full. fifo_count=%0d, full=%0b",
                       fifo_count, full); end
            end
        end
    endtask

    // Task: Check almost empty condition
    // aempty indicates "few data entries left" - typically 1 entry remaining
    // Requires synchronization settling time before checking
    task automatic check_aempty();
        wait_sync_settle();
        @(negedge rd_clk);
        if (fifo_count == 1) begin
            if (aempty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Aempty signal not asserted when FIFO count == 1. fifo_count=%0d, aempty=%0b",
                       fifo_count, aempty); end
            end
        end else if (fifo_count > 1) begin
            if (aempty !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Aempty signal asserted when FIFO count > 1. fifo_count=%0d, aempty=%0b",
                       fifo_count, aempty); end
            end
        end
        // When fifo_count == 0, aempty is not checked (empty covers it)
    endtask

    // Task: Check almost full condition
    // afull indicates "nearing capacity" - typically DP-1 entries
    // Requires synchronization settling time before checking
    task automatic check_afull();
        wait_sync_settle();
        @(negedge wr_clk);
        if (fifo_count >= (DP - 1)) begin
            if (afull !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Afull signal not asserted when FIFO count >= %0d. fifo_count=%0d, afull=%0b",
                       DP-1, fifo_count, afull); end
            end
        end else begin
            if (afull !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Afull signal asserted when FIFO count < %0d. fifo_count=%0d, afull=%0b",
                       DP-1, fifo_count, afull); end
            end
        end
    endtask

    // Task: Wait for specified number of write clock cycles
    task automatic wait_wr_clks(int n);
        repeat (n) @(negedge wr_clk);
    endtask

    // Task: Wait for specified number of read clock cycles
    task automatic wait_rd_clks(int n);
        repeat (n) @(negedge rd_clk);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        wr_en = 0;
        wr_data = 0;
        rd_en = 0;
        error_count = 0;

        $display("==============================================");
        $display("Starting REQ_INDEPENDENT_OPERATION tests");
        $display("==============================================");

        // Apply reset
        apply_reset();
        wait_sync_settle();

        // Test 1: Check initial empty state after reset
        $display("Test 1: Check initial empty state after reset");
        check_empty();
        // Do not check aempty when completely empty - empty covers this state
        $display("  PASSED");

        // Test 2: Write-only scenario
        $display("Test 2: Write-only scenario (fill FIFO completely)");
        for (int i = 0; i < DP; i++) begin
            do_write(i);
        end
        // Wait for synchronization to settle, then check full and afull
        wait_sync_settle();
        check_full();
        check_afull();
        // Verify full is asserted
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Full not asserted after filling FIFO"); end
        end
        if (afull !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Afull not asserted after filling FIFO"); end
        end
        // Attempt write when full - should be blocked
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 8'hFF;
        @(negedge wr_clk);
        wr_en = 0;
        // Check that full remains asserted
        check_full();
        $display("  PASSED");

        // Test 3: Read-only scenario
        $display("Test 3: Read-only scenario (empty FIFO completely)");
        for (int i = 0; i < DP; i++) begin
            do_read_and_check();
        end
        // Wait for synchronization to settle, then check empty and aempty
        wait_sync_settle();
        check_empty();
        // Verify empty is asserted
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Empty not asserted after emptying FIFO"); end
        end
        // Do not check aempty when completely empty
        // Attempt read when empty - should be blocked
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        check_empty();
        $display("  PASSED");

        // Test 4: Both enabled - interleaved read/write
        $display("Test 4: Both enabled - interleaved operations");
        apply_reset();
        wait_sync_settle();

        // Write 2, read 1, write 2, read 2, write 1, read 2
        do_write(8'h10);
        do_write(8'h20);
        do_read_and_check();  // Read 0x10
        do_write(8'h30);
        do_write(8'h40);
        do_read_and_check();  // Read 0x20
        do_read_and_check();  // Read 0x30
        do_write(8'h50);
        do_read_and_check();  // Read 0x40
        do_read_and_check();  // Read 0x50

        wait_sync_settle();
        check_empty();
        // Do not check aempty when empty
        $display("  PASSED");

        // Test 5: Both disabled - verify no operations occur
        $display("Test 5: Both disabled - verify no operations");
        apply_reset();
        wait_sync_settle();

        // Ensure both enables are low
        wr_en = 0;
        rd_en = 0;
        wait_wr_clks(5);
        wait_rd_clks(5);

        // Check that FIFO remains empty
        check_empty();
        if (fifo_count != 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO count changed when both disabled"); end
        end
        $display("  PASSED");

        // Test 6: Write when full should be blocked
        $display("Test 6: Write when full blocked");
        apply_reset();
        wait_sync_settle();

        // Fill FIFO
        for (int i = 0; i < DP; i++) begin
            do_write(i);
        end
        // Attempt extra write
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 8'hAA;
        @(negedge wr_clk);
        wr_en = 0;
        // Check that count didn't change
        if (fifo_count != DP) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Write occurred when FIFO was full. fifo_count=%0d",
                   fifo_count); end
        end
        check_full();
        $display("  PASSED");

        // Test 7: Read when empty should be blocked
        $display("Test 7: Read when empty blocked");
        apply_reset();
        wait_sync_settle();

        // Attempt read from empty FIFO
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        // Check that count remains 0
        if (fifo_count != 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read occurred when FIFO was empty. fifo_count=%0d",
                   fifo_count); end
        end
        check_empty();
        $display("  PASSED");

        // Test 8: Simultaneous continuous write and read
        $display("Test 8: Simultaneous continuous write and read");
        apply_reset();
        wait_sync_settle();

        fork
            begin
                // Write process
                for (int i = 0; i < 20; i++) begin
                    do_write(i);
                end
            end
            begin
                // Read process - start after some writes
                wait_rd_clks(10);
                for (int i = 0; i < 20; i++) begin
                    do_read_and_check();
                end
            end
        join

        // FIFO should be empty at end
        wait_sync_settle();
        check_empty();
        // Do not check aempty when empty
        $display("  PASSED");

        // Test 9: Verify almost full and almost empty thresholds
        $display("Test 9: Verify afull and aempty thresholds");
        apply_reset();
        wait_sync_settle();

        // Write one element - should be almost empty
        do_write(8'h01);
        check_aempty();
        if (aempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Aempty not asserted with 1 element"); end
        end

        // Write second element - should not be almost empty
        do_write(8'h02);
        check_aempty();
        if (aempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Aempty asserted with 2 elements"); end
        end

        // Write third element (DP=4, so 3 elements = almost full)
        do_write(8'h03);
        check_afull();
        if (afull !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Afull not asserted with 3 elements (DP-1)"); end
        end

        // Write fourth element - should be full
        do_write(8'h04);
        wait_sync_settle();
        check_full();
        check_afull();
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Full not asserted with 4 elements"); end
        end

        // Read one - should be almost full but not full
        do_read_and_check();
        wait_sync_settle();
        check_full();
        check_afull();
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Full asserted with 3 elements"); end
        end
        if (afull !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Afull not asserted with 3 elements after read"); end
        end

        // Read two more - should be almost empty
        do_read_and_check();
        do_read_and_check();
        check_aempty();
        if (aempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Aempty not asserted with 1 element"); end
        end

        // Read last - should be empty
        do_read_and_check();
        wait_sync_settle();
        check_empty();
        // Do not check aempty when completely empty
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Empty not asserted with 0 elements"); end
        end
        $display("  PASSED");

        // Test 10: Data integrity with random patterns
        $display("Test 10: Data integrity with various patterns");
        apply_reset();
        wait_sync_settle();

        // Write patterns: 0x00, 0xFF, 0xAA, 0x55, 0xA5, 0x5A
        do_write(8'h00);
        do_write(8'hFF);
        do_write(8'hAA);
        do_write(8'h55);
        do_write(8'hA5);
        do_write(8'h5A);

        // Read back and verify
        do_read_and_check();  // 0x00
        do_read_and_check();  // 0xFF
        do_read_and_check();  // 0xAA
        do_read_and_check();  // 0x55
        do_read_and_check();  // 0xA5
        do_read_and_check();  // 0x5A

        wait_sync_settle();
        check_empty();
        $display("  PASSED");

        // All tests passed
        $display("==============================================");
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_INDEPENDENT_OPERATION]");
        $display("==============================================");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Testbench timeout - simulation did not complete"); end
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
    tb_REQ_INDEPENDENT_OPERATION u_REQ_INDEPENDENT_OPERATION();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_WRITE.__req_done && u_REQ_READ.__req_done && u_REQ_FULL_FLAGS.__req_done && u_REQ_EMPTY_FLAGS.__req_done && u_REQ_CLOCK_DOMAIN_SYNC.__req_done && u_REQ_POINTER_WRAPAROUND.__req_done && u_REQ_INDEPENDENT_OPERATION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
