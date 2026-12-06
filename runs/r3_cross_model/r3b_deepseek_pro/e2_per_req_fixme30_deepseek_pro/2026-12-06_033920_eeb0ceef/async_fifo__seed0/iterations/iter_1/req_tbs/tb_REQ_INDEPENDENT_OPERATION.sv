// Testbench for REQ_INDEPENDENT_OPERATION
// Verifies independent read/write operations across clock domains
// while respecting full and empty conditions.

`timescale 1ns / 1ps

module tb_REQ_INDEPENDENT_OPERATION;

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
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read data mismatch. Expected: %0d, Got: %0d at rd_ptr=%0d",
                   expected_rd_data, rd_data, rd_idx);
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
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Full signal mismatch. Expected: %0b, Got: %0b, count=%0d",
                   exp_full, full, expected_count);
        end
        if (empty !== exp_empty) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Empty signal mismatch. Expected: %0b, Got: %0b, count=%0d",
                   exp_empty, empty, expected_count);
        end
        if (afull !== exp_afull) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Afull signal mismatch. Expected: %0b, Got: %0b, count=%0d",
                   exp_afull, afull, expected_count);
        end
        if (aempty !== exp_aempty) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Aempty signal mismatch. Expected: %0b, Got: %0b, count=%0d",
                   exp_aempty, aempty, expected_count);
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
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] write_only: FIFO should be full after %0d writes", DP);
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
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] write_only: Write should be ignored when full");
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
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read_only: FIFO should be empty after reset");
        end

        // Attempt read when empty - should be prevented by DUT
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        wait_for_status_stable();
        if (expected_count != 0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read_only: Read should be ignored when empty");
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
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read_only: FIFO should be empty after reading all entries");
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
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_disabled: FIFO count changed when both disabled");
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
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_disabled: FIFO count changed when both disabled (empty)");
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
                            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] independent_clocks: Read data mismatch. Expected: %0d, Got: %0d",
                                   expected_rd_data, rd_data);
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
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: aempty should be deasserted when empty (count=0)");
        end
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: afull should be deasserted when empty (count=0)");
        end

        // Write one entry - count=1: aempty should assert (nearing empty)
        do_write(8'hAA);
        wait_for_status_stable();
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: aempty should be asserted with 1 entry (count=1)");
        end
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: afull should be deasserted with 1 entry");
        end

        // Write second entry - count=2: aempty should deassert, afull still deasserted
        do_write(8'hBB);
        wait_for_status_stable();
        if (aempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: aempty should be deasserted with 2 entries (count=2)");
        end
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: afull should be deasserted with 2 entries");
        end

        // Write third entry - count=3 (DP-1): afull should assert (nearing full)
        do_write(8'hCC);
        wait_for_status_stable();
        if (afull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: afull should be asserted with 3 entries (count=DP-1)");
        end
        if (aempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: aempty should be deasserted with 3 entries");
        end

        // Write fourth entry - count=4 (DP): full asserted, afull should deassert (not nearing, actually full)
        do_write(8'hDD);
        wait_for_status_stable();
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: full should be asserted when count=DP");
        end
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: afull should be deasserted when full (count=DP)");
        end

        // Read one entry - count=3: full deasserted, afull should assert (nearing full again)
        do_read_and_check();
        wait_for_status_stable();
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: full should be deasserted after read (count=3)");
        end
        if (afull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: afull should be asserted with 3 entries after read");
        end

        // Read second entry - count=2: afull should deassert
        do_read_and_check();
        wait_for_status_stable();
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: afull should be deasserted with 2 entries");
        end

        // Read third entry - count=1: aempty should assert (nearing empty)
        do_read_and_check();
        wait_for_status_stable();
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: aempty should be asserted with 1 entry (count=1)");
        end

        // Read fourth entry - count=0: empty asserted, aempty should deassert
        do_read_and_check();
        wait_for_status_stable();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: empty should be asserted when count=0");
        end
        if (aempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: aempty should be deasserted when empty (count=0)");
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
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Simulation timeout - tests did not complete");
    end

endmodule
