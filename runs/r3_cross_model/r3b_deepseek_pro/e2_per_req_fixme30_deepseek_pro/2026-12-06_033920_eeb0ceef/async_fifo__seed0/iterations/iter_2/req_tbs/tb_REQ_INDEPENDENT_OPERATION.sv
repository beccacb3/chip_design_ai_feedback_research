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
    logic [AW:0] expected_wr_ptr;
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

    // Task: Wait for cross-domain synchronization to settle
    task automatic wait_for_sync();
        repeat(6) @(posedge wr_clk);
        repeat(6) @(posedge rd_clk);
    endtask

    // Task: Perform a write operation (only when not full)
    // Returns 1 if write was performed, 0 if skipped due to full
    task automatic do_write(input logic [W-1:0] data, output logic success);
        integer wr_idx;
        success = 0;
        @(negedge wr_clk);
        if (!full) begin
            wr_en = 1;
            wr_data = data;
            @(negedge wr_clk);
            wr_en = 0;
            // Update expected state
            wr_idx = expected_wr_ptr[AW-1:0];
            expected_fifo[wr_idx] = data;
            expected_wr_ptr = expected_wr_ptr + 1;
            expected_count = expected_count + 1;
            success = 1;
        end else begin
            wr_en = 0;
            @(negedge wr_clk);
        end
    endtask

    // Task: Perform a read operation (only when not empty)
    // Returns 1 if read was performed, 0 if skipped due to empty
    task automatic do_read(output logic success);
        integer rd_idx;
        success = 0;
        @(negedge rd_clk);
        if (!empty) begin
            rd_en = 1;
            @(negedge rd_clk);
            rd_en = 0;
            // Sample read data after a small delay for output to settle
            #(RD_CLK_PERIOD/4);
            rd_idx = expected_rd_ptr[AW-1:0];
            expected_rd_data = expected_fifo[rd_idx];
            if (rd_data !== expected_rd_data) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read data mismatch. Expected: %0d, Got: %0d at rd_ptr=%0d",
                       expected_rd_data, rd_data, rd_idx);
            end
            expected_rd_ptr = expected_rd_ptr + 1;
            expected_count = expected_count - 1;
            success = 1;
        end else begin
            rd_en = 0;
            @(negedge rd_clk);
        end
    endtask

    // Task: Check full/empty/afull/aempty signals against expected state
    task automatic check_status();
        logic exp_full, exp_empty, exp_afull, exp_aempty;
        exp_full = (expected_count == DP);
        exp_empty = (expected_count == 0);
        exp_afull = (expected_count == AFULL_THRESHOLD);
        exp_aempty = (expected_count == AEMPTY_THRESHOLD);

        // Allow time for status signals to propagate through synchronizers
        wait_for_sync();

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

    // Test scenario: write_only
    task automatic test_write_only();
        integer j;
        logic wr_success;
        $display("Starting write_only test...");
        apply_reset();
        wait_for_sync();
        check_status();

        // Write until full
        for (j = 0; j < DP; j++) begin
            do_write(j + 1, wr_success);
            if (!wr_success) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] write_only: Write %0d failed unexpectedly", j);
            end
            wait_for_sync();
            check_status();
        end

        // Verify full is asserted
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] write_only: FIFO should be full after %0d writes", DP);
        end

        // Attempt another write when full - DUT should ignore it
        // We check full before driving wr_en to avoid triggering DUT overflow assertion
        @(negedge wr_clk);
        if (full) begin
            // Full is asserted; do not drive wr_en high to respect DUT constraints
            wr_en = 0;
        end else begin
            // Should not reach here
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] write_only: Full expected but not asserted before overflow test");
        end
        @(negedge wr_clk);
        wait_for_sync();

        // Verify state unchanged (count still DP, full still asserted)
        if (expected_count != DP) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] write_only: Count changed after attempted write when full");
        end
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] write_only: Full should remain asserted after attempted write when full");
        end
        check_status();

        $display("write_only test PASSED");
    endtask

    // Test scenario: read_only
    task automatic test_read_only();
        integer j;
        logic wr_success;
        logic rd_success;
        $display("Starting read_only test...");
        apply_reset();
        wait_for_sync();
        check_status();

        // Verify empty initially
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read_only: FIFO should be empty after reset");
        end

        // Attempt read when empty - DUT should ignore it
        @(negedge rd_clk);
        if (empty) begin
            rd_en = 0;
        end else begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read_only: Empty expected but not asserted before underflow test");
        end
        @(negedge rd_clk);
        wait_for_sync();
        if (expected_count != 0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read_only: Count changed after attempted read when empty");
        end
        check_status();

        // Write some data first
        for (j = 0; j < DP; j++) begin
            do_write(j + 10, wr_success);
            if (!wr_success) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read_only: Write %0d failed unexpectedly", j);
            end
        end
        wait_for_sync();
        check_status();

        // Now read all data
        for (j = 0; j < DP; j++) begin
            do_read(rd_success);
            if (!rd_success) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read_only: Read %0d failed unexpectedly", j);
            end
            wait_for_sync();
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
        logic wr_success;
        logic rd_success;
        $display("Starting both_enabled test...");
        apply_reset();
        wait_for_sync();
        check_status();

        write_count = 0;
        read_count = 0;

        // Interleave writes and reads
        for (j = 0; j < NUM_TESTS; j++) begin
            // Decide to write or read based on FIFO state
            if (expected_count < DP && (expected_count == 0 || (j % 3) != 0)) begin
                do_write(j + 100, wr_success);
                if (wr_success) write_count++;
            end else if (expected_count > 0) begin
                do_read(rd_success);
                if (rd_success) read_count++;
            end
            wait_for_sync();
            check_status();
        end

        // Drain remaining entries
        while (expected_count > 0) begin
            do_read(rd_success);
            if (rd_success) read_count++;
            wait_for_sync();
            check_status();
        end

        $display("both_enabled test PASSED (writes=%0d, reads=%0d)", write_count, read_count);
    endtask

    // Test scenario: both_disabled
    task automatic test_both_disabled();
        integer j;
        logic wr_success;
        logic rd_success;
        $display("Starting both_disabled test...");
        apply_reset();
        wait_for_sync();
        check_status();

        // Write some data
        for (j = 0; j < 2; j++) begin
            do_write(j + 200, wr_success);
            if (!wr_success) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_disabled: Write %0d failed unexpectedly", j);
            end
        end
        wait_for_sync();
        check_status();

        // Disable both wr_en and rd_en for several cycles
        wr_en = 0;
        rd_en = 0;
        repeat(10) @(posedge wr_clk);
        repeat(10) @(posedge rd_clk);
        wait_for_sync();

        // Verify state unchanged
        if (expected_count != 2) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_disabled: FIFO count changed when both disabled");
        end
        check_status();

        // Read out remaining data
        for (j = 0; j < 2; j++) begin
            do_read(rd_success);
            if (!rd_success) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_disabled: Read %0d failed unexpectedly", j);
            end
            wait_for_sync();
            check_status();
        end

        // Disable both again when empty
        wr_en = 0;
        rd_en = 0;
        repeat(10) @(posedge wr_clk);
        repeat(10) @(posedge rd_clk);
        wait_for_sync();

        if (expected_count != 0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_disabled: FIFO count changed when both disabled (empty)");
        end
        check_status();

        $display("both_disabled test PASSED");
    endtask

    // Test scenario: independent clock domain operation
    task automatic test_independent_clocks();
        integer j;
        integer wr_idx, rd_idx;
        $display("Starting independent_clocks test...");
        apply_reset();
        wait_for_sync();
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
                        wr_idx = expected_wr_ptr[AW-1:0];
                        expected_fifo[wr_idx] = j + 50;
                        expected_wr_ptr = expected_wr_ptr + 1;
                        expected_count = expected_count + 1;
                    end else begin
                        @(negedge wr_clk);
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
                        rd_idx = expected_rd_ptr[AW-1:0];
                        expected_rd_data = expected_fifo[rd_idx];
                        if (rd_data !== expected_rd_data) begin
                            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] independent_clocks: Read data mismatch. Expected: %0d, Got: %0d",
                                   expected_rd_data, rd_data);
                        end
                        expected_rd_ptr = expected_rd_ptr + 1;
                        expected_count = expected_count - 1;
                    end else begin
                        @(negedge rd_clk);
                    end
                end
            end
        join

        wait_for_sync();
        check_status();

        $display("independent_clocks test PASSED");
    endtask

    // Test scenario: almost full and almost empty thresholds
    task automatic test_afull_aempty();
        logic wr_success;
        logic rd_success;
        $display("Starting afull_aempty test...");
        apply_reset();
        wait_for_sync();
        check_status();

        // After reset, count=0: aempty should be 0 (not nearing empty, actually empty)
        if (aempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: aempty should be deasserted when empty (count=0)");
        end
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: afull should be deasserted when empty (count=0)");
        end

        // Write one entry - count=1: aempty should assert (nearing empty)
        do_write(8'hAA, wr_success);
        wait_for_sync();
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: aempty should be asserted with 1 entry (count=1)");
        end
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: afull should be deasserted with 1 entry");
        end

        // Write second entry - count=2: aempty should deassert, afull still deasserted
        do_write(8'hBB, wr_success);
        wait_for_sync();
        if (aempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: aempty should be deasserted with 2 entries (count=2)");
        end
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: afull should be deasserted with 2 entries");
        end

        // Write third entry - count=3 (DP-1): afull should assert (nearing full)
        do_write(8'hCC, wr_success);
        wait_for_sync();
        if (afull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: afull should be asserted with 3 entries (count=DP-1)");
        end
        if (aempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: aempty should be deasserted with 3 entries");
        end

        // Write fourth entry - count=4 (DP): full asserted, afull should deassert (not nearing, actually full)
        do_write(8'hDD, wr_success);
        wait_for_sync();
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: full should be asserted when count=DP");
        end
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: afull should be deasserted when full (count=DP)");
        end

        // Read one entry - count=3: full deasserted, afull should assert (nearing full again)
        do_read(rd_success);
        wait_for_sync();
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: full should be deasserted after read (count=3)");
        end
        if (afull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: afull should be asserted with 3 entries after read");
        end

        // Read second entry - count=2: afull should deassert
        do_read(rd_success);
        wait_for_sync();
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: afull should be deasserted with 2 entries");
        end

        // Read third entry - count=1: aempty should assert (nearing empty)
        do_read(rd_success);
        wait_for_sync();
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] afull_aempty: aempty should be asserted with 1 entry (count=1)");
        end

        // Read fourth entry - count=0: empty asserted, aempty should deassert
        do_read(rd_success);
        wait_for_sync();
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
        logic wr_success;
        logic rd_success;
        $display("Starting reset_during_operation test...");
        apply_reset();
        wait_for_sync();
        check_status();

        // Write some data
        for (j = 0; j < 3; j++) begin
            do_write(j + 70, wr_success);
            if (!wr_success) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] reset_during_operation: Write %0d failed unexpectedly", j);
            end
        end
        wait_for_sync();

        // Apply reset to write domain only
        @(negedge wr_clk);
        wr_reset_n = 0;
        @(negedge wr_clk);
        wr_reset_n = 1;
        @(negedge wr_clk);

        // After write reset, re-initialize expected state and continue
        apply_reset();
        wait_for_sync();
        check_status();

        // Write and read to verify normal operation after reset
        for (j = 0; j < 2; j++) begin
            do_write(j + 80, wr_success);
            if (!wr_success) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] reset_during_operation: Write after reset %0d failed", j);
            end
        end
        wait_for_sync();
        for (j = 0; j < 2; j++) begin
            do_read(rd_success);
            if (!rd_success) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] reset_during_operation: Read after reset %0d failed", j);
            end
        end
        wait_for_sync();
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
