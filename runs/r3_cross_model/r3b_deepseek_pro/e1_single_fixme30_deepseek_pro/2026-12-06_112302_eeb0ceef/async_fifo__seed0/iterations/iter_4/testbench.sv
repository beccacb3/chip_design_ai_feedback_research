// Self-checking testbench for async_fifo
// Tests all behaviors and corner cases from the specification

`timescale 1ns / 1ps

module tb_async_fifo;

    // DUT parameters
    parameter W = 8;
    parameter DP = 4;
    parameter WR_FAST = 1;
    parameter RD_FAST = 1;
    parameter FULL_DP = DP;
    parameter EMPTY_DP = 0;
    parameter AW = (DP == 2)   ? 1 : 
                   (DP == 4)   ? 2 :
                   (DP == 8)   ? 3 :
                   (DP == 16)  ? 4 :
                   (DP == 32)  ? 5 :
                   (DP == 64)  ? 6 :
                   (DP == 128) ? 7 :
                   (DP == 256) ? 8 : 0;

    // Testbench constants
    localparam CLK_PERIOD_WR = 10;
    localparam CLK_PERIOD_RD = 13;  // Different period for async testing
    localparam TIMEOUT = 10000;
    localparam SYNC_SETTLE_CYCLES = 20;  // Cycles for synchronizers to settle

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

    // Expected state tracking using a simple array with head/tail pointers
    localparam MAX_FIFO_DEPTH = 256;
    logic [W-1:0] expected_fifo [0:MAX_FIFO_DEPTH-1];
    int wr_count;
    int rd_count;
    int fifo_depth;
    int head_ptr;  // Points to next read location
    int tail_ptr;  // Points to next write location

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
    initial begin
        wr_clk = 0;
        forever #(CLK_PERIOD_WR/2) wr_clk = ~wr_clk;
    end

    initial begin
        rd_clk = 0;
        forever #(CLK_PERIOD_RD/2) rd_clk = ~rd_clk;
    end

    // Reset generation
    task automatic reset_fifo;
        integer i;
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        
        // Clear expected state
        for (i = 0; i < MAX_FIFO_DEPTH; i++) begin
            expected_fifo[i] = 0;
        end
        wr_count = 0;
        rd_count = 0;
        fifo_depth = 0;
        head_ptr = 0;
        tail_ptr = 0;

        // Hold reset for several cycles in both domains
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
        
        // Release reset
        wr_reset_n = 1;
        rd_reset_n = 1;
        
        // Wait for reset to propagate and synchronizers to settle
        // Use enough cycles for two-stage synchronizers in both domains
        repeat(SYNC_SETTLE_CYCLES) @(posedge wr_clk);
        repeat(SYNC_SETTLE_CYCLES) @(posedge rd_clk);
    endtask

    // Write operation
    task automatic write_fifo(input logic [W-1:0] data);
        int timeout_counter;
        timeout_counter = 0;
        while (full && timeout_counter < TIMEOUT) begin
            @(posedge wr_clk);
            timeout_counter++;
        end
        
        if (timeout_counter >= TIMEOUT) begin
            $fatal(1, "FAIL: Timeout waiting for FIFO not full during write");
        end

        // Drive write away from sampling edge
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(posedge wr_clk);
        wr_en = 0;
        
        // Update expected state
        expected_fifo[tail_ptr] = data;
        tail_ptr = (tail_ptr + 1) % MAX_FIFO_DEPTH;
        fifo_depth++;
        wr_count++;
    endtask

    // Read operation
    task automatic read_fifo(output logic [W-1:0] data);
        int timeout_counter;
        timeout_counter = 0;
        while (empty && timeout_counter < TIMEOUT) begin
            @(posedge rd_clk);
            timeout_counter++;
        end
        
        if (timeout_counter >= TIMEOUT) begin
            $fatal(1, "FAIL: Timeout waiting for FIFO not empty during read");
        end

        // Drive read away from sampling edge
        @(negedge rd_clk);
        rd_en = 1;
        @(posedge rd_clk);
        rd_en = 0;
        
        // Sample data after read settles (on negedge to avoid races)
        @(negedge rd_clk);
        data = rd_data;
        
        // Update expected state
        if (fifo_depth > 0) begin
            head_ptr = (head_ptr + 1) % MAX_FIFO_DEPTH;
            fifo_depth--;
            rd_count++;
        end
    endtask

    // Check reset state - sample write-domain outputs on write clock,
    // read-domain outputs on read clock
    task automatic check_reset_state;
        // Sample write-domain outputs
        @(negedge wr_clk);
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: full should be 0 after reset, got %b", full);
        end
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL: afull should be 0 after reset, got %b", afull);
        end
        
        // Sample read-domain outputs
        @(negedge rd_clk);
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: empty should be 1 after reset, got %b", empty);
        end
        // aempty is a threshold-based combinational signal; after reset with
        // empty FIFO, it should assert once synchronizers have settled.
        // The reset_fifo task already waits SYNC_SETTLE_CYCLES, so aempty
        // should be stable by now.
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: aempty should be 1 when FIFO is empty, got %b", aempty);
        end
    endtask

    // Check empty condition
    task automatic check_empty;
        @(negedge rd_clk);
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: empty should be 1 when FIFO is empty, got %b", empty);
        end
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: aempty should be 1 when FIFO is empty, got %b", aempty);
        end
    endtask

    // Check full condition
    task automatic check_full;
        @(negedge wr_clk);
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: full should be 1 when FIFO is full, got %b", full);
        end
        if (afull !== 1'b1) begin
            $fatal(1, "FAIL: afull should be 1 when FIFO is full, got %b", afull);
        end
    endtask

    // Check almost full condition
    task automatic check_afull;
        @(negedge wr_clk);
        if (afull !== 1'b1) begin
            $fatal(1, "FAIL: afull should be 1 when FIFO is almost full, got %b", afull);
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: full should be 0 when FIFO is almost full, got %b", full);
        end
    endtask

    // Check almost empty condition
    task automatic check_aempty;
        @(negedge rd_clk);
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: aempty should be 1 when FIFO is almost empty, got %b", aempty);
        end
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: empty should be 0 when FIFO is almost empty, got %b", empty);
        end
    endtask

    // Test 1: Reset behavior
    task automatic test_reset;
        $display("Test 1: Reset behavior");
        reset_fifo();
        check_reset_state();
        $display("Test 1: PASSED");
    endtask

    // Test 2: Basic write and read
    task automatic test_basic_write_read;
        logic [W-1:0] read_data;
        logic [W-1:0] test_data;
        
        $display("Test 2: Basic write and read");
        reset_fifo();
        
        // Write one data
        test_data = 8'hA5;
        write_fifo(test_data);
        
        // Read it back
        read_fifo(read_data);
        
        // Check data
        if (read_data !== test_data) begin
            $fatal(1, "FAIL: Read data mismatch. Expected %h, got %h", test_data, read_data);
        end
        
        // Check empty after read
        check_empty();
        
        $display("Test 2: PASSED");
    endtask

    // Test 3: Fill FIFO completely
    task automatic test_fill_fifo;
        logic [W-1:0] read_data;
        logic [W-1:0] test_data;
        logic [W-1:0] expected_val;
        int i;
        int temp_int;
        
        $display("Test 3: Fill FIFO completely");
        reset_fifo();
        
        // Write until full
        for (i = 0; i < DP; i++) begin
            temp_int = i;
            expected_val = temp_int[W-1:0];
            test_data = expected_val;
            write_fifo(test_data);
        end
        
        // Check full
        check_full();
        
        // Try to write when full (should be blocked)
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 8'hFF;
        @(posedge wr_clk);
        wr_en = 0;
        
        // Read all data back
        for (i = 0; i < DP; i++) begin
            temp_int = i;
            expected_val = temp_int[W-1:0];
            read_fifo(read_data);
            if (read_data !== expected_val) begin
                $fatal(1, "FAIL: Read data mismatch at index %0d. Expected %h, got %h", i, expected_val, read_data);
            end
        end
        
        // Check empty
        check_empty();
        
        $display("Test 3: PASSED");
    endtask

    // Test 4: Almost full and almost empty
    task automatic test_almost_flags;
        logic [W-1:0] read_data;
        logic [W-1:0] test_data;
        logic [W-1:0] expected_val;
        int i;
        int temp_int;
        
        $display("Test 4: Almost full and almost empty flags");
        reset_fifo();
        
        // Write DP-1 entries (should trigger afull)
        for (i = 0; i < DP-1; i++) begin
            temp_int = i;
            expected_val = temp_int[W-1:0];
            test_data = expected_val;
            write_fifo(test_data);
        end
        
        // Check almost full
        check_afull();
        
        // Write one more to make full
        temp_int = DP-1;
        expected_val = temp_int[W-1:0];
        test_data = expected_val;
        write_fifo(test_data);
        check_full();
        
        // Read until almost empty (1 entry left)
        for (i = 0; i < DP-1; i++) begin
            read_fifo(read_data);
        end
        
        // Check almost empty
        check_aempty();
        
        // Read last entry
        read_fifo(read_data);
        check_empty();
        
        $display("Test 4: PASSED");
    endtask

    // Test 5: Multiple writes and reads interleaved
    task automatic test_interleaved;
        logic [W-1:0] read_data;
        logic [W-1:0] test_data;
        logic [W-1:0] expected_val;
        int i;
        int temp_int;
        
        $display("Test 5: Interleaved writes and reads");
        reset_fifo();
        
        // Write 2, read 1, write 2, read 3
        for (i = 0; i < 2; i++) begin
            temp_int = i;
            expected_val = temp_int[W-1:0];
            test_data = expected_val;
            write_fifo(test_data);
        end
        
        read_fifo(read_data);
        temp_int = 0;
        expected_val = temp_int[W-1:0];
        if (read_data !== expected_val) begin
            $fatal(1, "FAIL: Read data mismatch. Expected 0, got %h", read_data);
        end
        
        for (i = 2; i < 4; i++) begin
            temp_int = i;
            expected_val = temp_int[W-1:0];
            test_data = expected_val;
            write_fifo(test_data);
        end
        
        for (i = 1; i < 4; i++) begin
            temp_int = i;
            expected_val = temp_int[W-1:0];
            read_fifo(read_data);
            if (read_data !== expected_val) begin
                $fatal(1, "FAIL: Read data mismatch. Expected %0d, got %h", i, read_data);
            end
        end
        
        check_empty();
        
        $display("Test 5: PASSED");
    endtask

    // Test 6: Write and read in different clock domains
    task automatic test_async_operation;
        logic [W-1:0] read_data;
        logic [W-1:0] test_data;
        logic [W-1:0] expected_val;
        int i;
        int temp_int;
        
        $display("Test 6: Asynchronous operation");
        reset_fifo();
        
        // Write multiple entries
        for (i = 0; i < DP; i++) begin
            temp_int = i * 2;
            expected_val = temp_int[W-1:0];
            test_data = expected_val;
            write_fifo(test_data);
        end
        
        // Read them back
        for (i = 0; i < DP; i++) begin
            temp_int = i * 2;
            expected_val = temp_int[W-1:0];
            read_fifo(read_data);
            if (read_data !== expected_val) begin
                $fatal(1, "FAIL: Read data mismatch. Expected %0d, got %h", i*2, read_data);
            end
        end
        
        check_empty();
        
        $display("Test 6: PASSED");
    endtask

    // Test 7: Continuous write and read (stress test)
    task automatic test_stress;
        logic [W-1:0] read_data;
        logic [W-1:0] test_data;
        logic [W-1:0] expected_val;
        int i;
        int transactions;
        int temp_int;
        
        $display("Test 7: Stress test with continuous writes and reads");
        reset_fifo();
        
        transactions = 20;
        
        fork
            begin
                // Writer process
                for (i = 0; i < transactions; i++) begin
                    temp_int = i;
                    expected_val = temp_int[W-1:0];
                    test_data = expected_val;
                    write_fifo(test_data);
                end
            end
            begin
                // Reader process
                for (i = 0; i < transactions; i++) begin
                    temp_int = i;
                    expected_val = temp_int[W-1:0];
                    read_fifo(read_data);
                    if (read_data !== expected_val) begin
                        $fatal(1, "FAIL: Stress test read mismatch. Expected %0d, got %h", i, read_data);
                    end
                end
            end
        join
        
        check_empty();
        
        $display("Test 7: PASSED");
    endtask

    // Test 8: Write enable and read enable gating
    task automatic test_enable_gating;
        logic [W-1:0] read_data;
        logic [W-1:0] test_data;
        
        $display("Test 8: Write and read enable gating");
        reset_fifo();
        
        // Attempt write with wr_en low
        @(negedge wr_clk);
        wr_en = 0;
        wr_data = 8'hFF;
        @(posedge wr_clk);
        
        // Should still be empty
        check_empty();
        
        // Write valid data
        test_data = 8'h55;
        write_fifo(test_data);
        
        // Attempt read with rd_en low
        @(negedge rd_clk);
        rd_en = 0;
        @(posedge rd_clk);
        
        // Data should still be in FIFO
        @(negedge rd_clk);
        if (empty) begin
            $fatal(1, "FAIL: FIFO should not be empty after failed read attempt");
        end
        
        // Read valid data
        read_fifo(read_data);
        if (read_data !== test_data) begin
            $fatal(1, "FAIL: Read data mismatch. Expected %h, got %h", test_data, read_data);
        end
        
        check_empty();
        
        $display("Test 8: PASSED");
    endtask

    // Test 9: Data integrity with all possible values
    task automatic test_data_integrity;
        logic [W-1:0] read_data;
        logic [W-1:0] test_data;
        
        $display("Test 9: Data integrity with various patterns");
        reset_fifo();
        
        // Test with all zeros
        test_data = 8'h00;
        write_fifo(test_data);
        read_fifo(read_data);
        if (read_data !== test_data) begin
            $fatal(1, "FAIL: Zero pattern mismatch. Expected %h, got %h", test_data, read_data);
        end
        
        // Test with all ones
        test_data = 8'hFF;
        write_fifo(test_data);
        read_fifo(read_data);
        if (read_data !== test_data) begin
            $fatal(1, "FAIL: Ones pattern mismatch. Expected %h, got %h", test_data, read_data);
        end
        
        // Test with alternating bits
        test_data = 8'hAA;
        write_fifo(test_data);
        read_fifo(read_data);
        if (read_data !== test_data) begin
            $fatal(1, "FAIL: Alternating pattern mismatch. Expected %h, got %h", test_data, read_data);
        end
        
        // Test with alternating bits inverted
        test_data = 8'h55;
        write_fifo(test_data);
        read_fifo(read_data);
        if (read_data !== test_data) begin
            $fatal(1, "FAIL: Inverted alternating pattern mismatch. Expected %h, got %h", test_data, read_data);
        end
        
        check_empty();
        
        $display("Test 9: PASSED");
    endtask

    // Test 10: Wrap-around behavior
    task automatic test_wraparound;
        logic [W-1:0] read_data;
        logic [W-1:0] test_data;
        logic [W-1:0] expected_val;
        int i;
        int cycle;
        int temp_int;
        
        $display("Test 10: Wrap-around behavior");
        reset_fifo();
        
        // Fill and empty multiple times to test pointer wrap-around
        for (cycle = 0; cycle < 3; cycle++) begin
            // Fill
            for (i = 0; i < DP; i++) begin
                temp_int = (cycle << 4) | i;
                expected_val = temp_int[W-1:0];
                test_data = expected_val;
                write_fifo(test_data);
            end
            check_full();
            
            // Empty
            for (i = 0; i < DP; i++) begin
                temp_int = (cycle << 4) | i;
                expected_val = temp_int[W-1:0];
                read_fifo(read_data);
                if (read_data !== expected_val) begin
                    $fatal(1, "FAIL: Wrap-around read mismatch at cycle %0d, index %0d. Expected %h, got %h", 
                           cycle, i, expected_val, read_data);
                end
            end
            check_empty();
        end
        
        $display("Test 10: PASSED");
    endtask

    // Test 11: Back-to-back writes and reads
    task automatic test_back_to_back;
        logic [W-1:0] read_data;
        logic [W-1:0] test_data;
        
        $display("Test 11: Back-to-back operations");
        reset_fifo();
        
        // Back-to-back writes
        test_data = 8'h11;
        write_fifo(test_data);
        test_data = 8'h22;
        write_fifo(test_data);
        
        // Back-to-back reads
        read_fifo(read_data);
        if (read_data !== 8'h11) begin
            $fatal(1, "FAIL: Back-to-back read mismatch. Expected 11, got %h", read_data);
        end
        read_fifo(read_data);
        if (read_data !== 8'h22) begin
            $fatal(1, "FAIL: Back-to-back read mismatch. Expected 22, got %h", read_data);
        end
        
        check_empty();
        
        $display("Test 11: PASSED");
    endtask

    // Test 12: Full flag prevents writes
    task automatic test_full_prevention;
        logic [W-1:0] read_data;
        logic [W-1:0] test_data;
        logic [W-1:0] expected_val;
        int i;
        int temp_int;
        
        $display("Test 12: Full flag prevents writes");
        reset_fifo();
        
        // Fill FIFO
        for (i = 0; i < DP; i++) begin
            temp_int = i;
            expected_val = temp_int[W-1:0];
            test_data = expected_val;
            write_fifo(test_data);
        end
        
        // Verify full
        check_full();
        
        // Attempt write when full
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 8'hFF;
        @(posedge wr_clk);
        wr_en = 0;
        
        // Read back - should get original data, not the overwrite attempt
        for (i = 0; i < DP; i++) begin
            temp_int = i;
            expected_val = temp_int[W-1:0];
            read_fifo(read_data);
            if (read_data !== expected_val) begin
                $fatal(1, "FAIL: Data corrupted by write when full. Expected %0d, got %h", i, read_data);
            end
        end
        
        check_empty();
        
        $display("Test 12: PASSED");
    endtask

    // Test 13: Empty flag prevents reads
    task automatic test_empty_prevention;
        logic [W-1:0] read_data;
        logic [W-1:0] test_data;
        
        $display("Test 13: Empty flag prevents reads");
        reset_fifo();
        
        // Verify empty
        check_empty();
        
        // Attempt read when empty
        @(negedge rd_clk);
        rd_en = 1;
        @(posedge rd_clk);
        rd_en = 0;
        
        // Write and read to verify FIFO still works
        test_data = 8'h77;
        write_fifo(test_data);
        read_fifo(read_data);
        if (read_data !== test_data) begin
            $fatal(1, "FAIL: Read data mismatch after empty read attempt. Expected %h, got %h", test_data, read_data);
        end
        
        check_empty();
        
        $display("Test 13: PASSED");
    endtask

    // Main test sequence
    initial begin
        $display("Starting async_fifo testbench");
        $display("Parameters: W=%0d, DP=%0d, WR_FAST=%0d, RD_FAST=%0d", W, DP, WR_FAST, RD_FAST);
        
        // Initialize signals
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        
        // Run all tests
        test_reset();
        test_basic_write_read();
        test_fill_fifo();
        test_almost_flags();
        test_interleaved();
        test_async_operation();
        test_stress();
        test_enable_gating();
        test_data_integrity();
        test_wraparound();
        test_back_to_back();
        test_full_prevention();
        test_empty_prevention();
        
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #TIMEOUT;
        $fatal(1, "FAIL: Simulation timeout - tests did not complete");
    end

endmodule
