// Testbench for REQ_INDEPENDENT_OPERATION
// Verifies independent read/write operations across two clock domains
// while respecting full and empty conditions.

`timescale 1ns / 1ps

module tb_REQ_INDEPENDENT_OPERATION;

    // DUT parameters
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam AW = 2;  // DP=4 => AW=2

    // Testbench constants
    localparam WR_CLK_PERIOD = 10;
    localparam RD_CLK_PERIOD = 13;  // Different period for async operation
    localparam TIMEOUT_CYCLES = 1000;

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
    logic [W-1:0] expected_data [$];  // Queue to track expected data
    int wr_count;                     // Number of successful writes
    int rd_count;                     // Number of successful reads
    int timeout_counter;
    logic [W-1:0] tmp_pop;            // Temporary for pop_front

    // Instantiate DUT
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

    // Clock generation
    initial begin
        wr_clk = 0;
        forever #(WR_CLK_PERIOD/2) wr_clk = ~wr_clk;
    end

    initial begin
        rd_clk = 0;
        forever #(RD_CLK_PERIOD/2) rd_clk = ~rd_clk;
    end

    // Write domain driver - drive on negedge to avoid races with posedge sampling
    task automatic do_write(input logic [W-1:0] data);
        @(negedge wr_clk);
        wr_en <= 1'b1;
        wr_data <= data;
        @(negedge wr_clk);
        wr_en <= 1'b0;
    endtask

    // Read domain checker - sample on negedge after DUT updates
    task automatic do_read(output logic [W-1:0] data);
        @(negedge rd_clk);
        rd_en <= 1'b1;
        @(negedge rd_clk);
        data = rd_data;
        rd_en <= 1'b0;
    endtask

    // Wait for write domain state to stabilize
    task automatic wait_wr_stable;
        repeat(5) @(negedge wr_clk);
    endtask

    // Wait for read domain state to stabilize
    task automatic wait_rd_stable;
        repeat(5) @(negedge rd_clk);
    endtask

    // Reset both domains
    task automatic reset_dut;
        wr_reset_n <= 1'b0;
        rd_reset_n <= 1'b0;
        wr_en <= 1'b0;
        rd_en <= 1'b0;
        wr_data <= '0;
        repeat(10) @(negedge wr_clk);
        repeat(10) @(negedge rd_clk);
        wr_reset_n <= 1'b1;
        rd_reset_n <= 1'b1;
        wait_wr_stable;
        wait_rd_stable;
    endtask

    // Check initial state after reset
    task automatic check_reset_state;
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] After reset, full should be 0, got %b", full);
        end
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] After reset, empty should be 1, got %b", empty);
        end
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] After reset, afull should be 0, got %b", afull);
        end
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] After reset, aempty should be 1, got %b", aempty);
        end
    endtask

    // Fill FIFO completely
    task automatic fill_fifo;
        int i;
        for (i = 0; i < DP; i++) begin
            // Wait until not full
            timeout_counter = 0;
            while (full === 1'b1) begin
                @(negedge wr_clk);
                timeout_counter++;
                if (timeout_counter > TIMEOUT_CYCLES) begin
                    $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Timeout waiting for FIFO not full during fill");
                end
            end
            do_write(i[W-1:0]);
            expected_data.push_back(i[W-1:0]);
            wr_count++;
        end
    endtask

    // Empty FIFO completely
    task automatic empty_fifo;
        logic [W-1:0] read_val;
        int i;
        for (i = 0; i < DP; i++) begin
            // Wait until not empty
            timeout_counter = 0;
            while (empty === 1'b1) begin
                @(negedge rd_clk);
                timeout_counter++;
                if (timeout_counter > TIMEOUT_CYCLES) begin
                    $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Timeout waiting for FIFO not empty during empty");
                end
            end
            do_read(read_val);
            if (expected_data.size() == 0) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Expected data queue empty but read data %h", read_val);
            end
            if (read_val !== expected_data[0]) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read data mismatch: expected %h, got %h", expected_data[0], read_val);
            end
            tmp_pop = expected_data.pop_front();
            rd_count++;
        end
    endtask

    // Partial empty helper - defined before use
    task automatic empty_fifo_partial(int count);
        logic [W-1:0] read_val;
        int i;
        for (i = 0; i < count; i++) begin
            timeout_counter = 0;
            while (empty === 1'b1) begin
                @(negedge rd_clk);
                timeout_counter++;
                if (timeout_counter > TIMEOUT_CYCLES) begin
                    $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Timeout waiting for FIFO not empty during partial empty");
                end
            end
            do_read(read_val);
            if (expected_data.size() == 0) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Expected data queue empty during partial empty");
            end
            if (read_val !== expected_data[0]) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read data mismatch: expected %h, got %h", expected_data[0], read_val);
            end
            tmp_pop = expected_data.pop_front();
            rd_count++;
        end
    endtask

    // Test scenario: write_only
    task automatic test_write_only;
        $display("Test: write_only - Writing data without reads");
        reset_dut;
        check_reset_state;
        expected_data.delete();
        wr_count = 0;
        rd_count = 0;

        // Write until full
        fill_fifo;

        // Verify full is asserted
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] write_only: FIFO should be full after %0d writes", DP);
        end

        // Verify afull is asserted (when DP entries, afull should be set)
        if (afull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] write_only: afull should be asserted when FIFO is full");
        end

        // Attempt another write - should be blocked by full
        @(negedge wr_clk);
        wr_en <= 1'b1;
        wr_data <= 8'hFF;
        @(negedge wr_clk);
        wr_en <= 1'b0;

        // Data should not have been written (full prevents write)
        // Verify by reading back - should get original data, not 0xFF
        wait_rd_stable;
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] write_only: FIFO should not be empty after writes");
        end

        // Read back all data to verify integrity
        empty_fifo;

        // Verify empty after reading all
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] write_only: FIFO should be empty after reading all data");
        end

        $display("PASS: write_only scenario");
    endtask

    // Test scenario: read_only
    task automatic test_read_only;
        $display("Test: read_only - Reading from empty FIFO");
        reset_dut;
        check_reset_state;
        expected_data.delete();
        wr_count = 0;
        rd_count = 0;

        // Verify empty is asserted
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read_only: FIFO should be empty after reset");
        end

        // Attempt read from empty FIFO
        @(negedge rd_clk);
        rd_en <= 1'b1;
        @(negedge rd_clk);
        rd_en <= 1'b0;

        // Empty should remain asserted
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read_only: empty should remain 1 after read attempt on empty FIFO");
        end

        // Write one value, then read it back to verify read functionality works
        do_write(8'hAA);
        expected_data.push_back(8'hAA);
        wr_count++;

        wait_rd_stable;
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read_only: FIFO should not be empty after write");
        end

        empty_fifo;

        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read_only: FIFO should be empty after read");
        end

        $display("PASS: read_only scenario");
    endtask

    // Test scenario: both_enabled
    task automatic test_both_enabled;
        $display("Test: both_enabled - Simultaneous read and write operations");
        reset_dut;
        check_reset_state;
        expected_data.delete();
        wr_count = 0;
        rd_count = 0;

        // Concurrent write and read operations
        fork
            begin: write_thread
                int i;
                for (i = 0; i < 20; i++) begin
                    timeout_counter = 0;
                    while (full === 1'b1) begin
                        @(negedge wr_clk);
                        timeout_counter++;
                        if (timeout_counter > TIMEOUT_CYCLES) begin
                            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_enabled: Timeout waiting for FIFO not full in write thread");
                        end
                    end
                    do_write(i[W-1:0]);
                    expected_data.push_back(i[W-1:0]);
                    wr_count++;
                end
            end

            begin: read_thread
                logic [W-1:0] read_val;
                int i;
                for (i = 0; i < 20; i++) begin
                    timeout_counter = 0;
                    while (empty === 1'b1) begin
                        @(negedge rd_clk);
                        timeout_counter++;
                        if (timeout_counter > TIMEOUT_CYCLES) begin
                            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_enabled: Timeout waiting for FIFO not empty in read thread");
                        end
                    end
                    do_read(read_val);
                    if (expected_data.size() == 0) begin
                        $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_enabled: Expected data queue empty");
                    end
                    if (read_val !== expected_data[0]) begin
                        $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_enabled: Read data mismatch: expected %h, got %h", expected_data[0], read_val);
                    end
                    tmp_pop = expected_data.pop_front();
                    rd_count++;
                end
            end
        join

        // Verify all data was written and read
        if (wr_count != 20) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_enabled: Expected 20 writes, got %0d", wr_count);
        end
        if (rd_count != 20) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_enabled: Expected 20 reads, got %0d", rd_count);
        end
        if (expected_data.size() != 0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_enabled: Expected data queue should be empty, size=%0d", expected_data.size());
        end

        // FIFO should be empty at the end
        wait_rd_stable;
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_enabled: FIFO should be empty after all reads");
        end

        $display("PASS: both_enabled scenario");
    endtask

    // Test scenario: both_disabled
    task automatic test_both_disabled;
        $display("Test: both_disabled - No read or write operations");
        reset_dut;
        check_reset_state;
        expected_data.delete();
        wr_count = 0;
        rd_count = 0;

        // Keep both enables low for several cycles
        wr_en <= 1'b0;
        rd_en <= 1'b0;
        repeat(20) @(negedge wr_clk);
        repeat(20) @(negedge rd_clk);

        // State should remain unchanged
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_disabled: full should remain 0");
        end
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_disabled: empty should remain 1");
        end
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_disabled: afull should remain 0");
        end
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_disabled: aempty should remain 1");
        end

        // Write one value, then disable both and verify data persists
        do_write(8'h5A);
        expected_data.push_back(8'h5A);
        wr_count++;

        wr_en <= 1'b0;
        rd_en <= 1'b0;
        repeat(20) @(negedge wr_clk);
        repeat(20) @(negedge rd_clk);

        // Data should still be available
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_disabled: empty should be 0 after write");
        end

        // Read back the data
        empty_fifo;

        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] both_disabled: FIFO should be empty after read");
        end

        $display("PASS: both_disabled scenario");
    endtask

    // Test full/empty flag transitions during independent operations
    task automatic test_flag_transitions;
        int i;
        $display("Test: Flag transitions during independent operations");
        reset_dut;
        check_reset_state;
        expected_data.delete();
        wr_count = 0;
        rd_count = 0;

        // Write one entry, check empty deasserts
        do_write(8'h01);
        expected_data.push_back(8'h01);
        wr_count++;

        wait_rd_stable;
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] flag_transitions: empty should deassert after first write");
        end
        if (aempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] flag_transitions: aempty should deassert after first write");
        end

        // Write until full
        for (i = 1; i < DP; i++) begin
            timeout_counter = 0;
            while (full === 1'b1) begin
                @(negedge wr_clk);
                timeout_counter++;
                if (timeout_counter > TIMEOUT_CYCLES) begin
                    $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] flag_transitions: Timeout waiting for not full");
                end
            end
            do_write((i+1)[W-1:0]);
            expected_data.push_back((i+1)[W-1:0]);
            wr_count++;
        end

        wait_wr_stable;
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] flag_transitions: full should be asserted when FIFO is full");
        end
        if (afull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] flag_transitions: afull should be asserted when FIFO is full");
        end

        // Read one entry, check full deasserts
        empty_fifo_partial(1);

        wait_wr_stable;
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] flag_transitions: full should deassert after reading one entry");
        end

        // Read remaining entries
        empty_fifo_partial(DP - 1);

        wait_rd_stable;
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] flag_transitions: empty should be asserted after reading all entries");
        end
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] flag_transitions: aempty should be asserted when FIFO is empty");
        end

        $display("PASS: flag_transitions scenario");
    endtask

    // Test independent clock domain operation
    task automatic test_independent_clocks;
        $display("Test: Independent clock domain operation");
        reset_dut;
        check_reset_state;
        expected_data.delete();
        wr_count = 0;
        rd_count = 0;

        // Write data at write clock rate
        fork
            begin: fast_write
                int i;
                for (i = 0; i < 10; i++) begin
                    timeout_counter = 0;
                    while (full === 1'b1) begin
                        @(negedge wr_clk);
                        timeout_counter++;
                        if (timeout_counter > TIMEOUT_CYCLES) begin
                            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] independent_clocks: Timeout in fast_write");
                        end
                    end
                    do_write(i[W-1:0]);
                    expected_data.push_back(i[W-1:0]);
                    wr_count++;
                end
            end

            begin: slow_read
                logic [W-1:0] read_val;
                int i;
                for (i = 0; i < 10; i++) begin
                    timeout_counter = 0;
                    while (empty === 1'b1) begin
                        @(negedge rd_clk);
                        timeout_counter++;
                        if (timeout_counter > TIMEOUT_CYCLES) begin
                            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] independent_clocks: Timeout in slow_read");
                        end
                    end
                    do_read(read_val);
                    if (expected_data.size() == 0) begin
                        $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] independent_clocks: Expected data queue empty");
                    end
                    if (read_val !== expected_data[0]) begin
                        $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] independent_clocks: Read data mismatch: expected %h, got %h", expected_data[0], read_val);
                    end
                    tmp_pop = expected_data.pop_front();
                    rd_count++;
                end
            end
        join

        if (wr_count != 10) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] independent_clocks: Expected 10 writes, got %0d", wr_count);
        end
        if (rd_count != 10) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] independent_clocks: Expected 10 reads, got %0d", rd_count);
        end

        $display("PASS: independent_clocks scenario");
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_INDEPENDENT_OPERATION testbench");
        $display("Write clock period: %0d ns, Read clock period: %0d ns", WR_CLK_PERIOD, RD_CLK_PERIOD);

        // Initialize signals
        wr_reset_n = 1'b0;
        rd_reset_n = 1'b0;
        wr_en = 1'b0;
        rd_en = 1'b0;
        wr_data = '0;
        expected_data.delete();
        wr_count = 0;
        rd_count = 0;
        timeout_counter = 0;
        tmp_pop = '0;

        // Run all test scenarios
        test_write_only;
        test_read_only;
        test_both_enabled;
        test_both_disabled;
        test_flag_transitions;
        test_independent_clocks;

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Global timeout
    initial begin
        #(TIMEOUT_CYCLES * WR_CLK_PERIOD * 10);
        $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Global timeout reached");
    end

endmodule
