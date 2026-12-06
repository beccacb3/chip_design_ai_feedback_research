`timescale 1ns/1ps

// ===== Requirement Group: REQ_ASYNC_RESET =====
// Testbench for REQ_ASYNC_RESET requirement
// Verifies that active-low reset (rst) clears the FIFO to its default state
// including wp=0, rp=0, gb=0, making the FIFO empty and ready for new operations

module tb_REQ_ASYNC_RESET;
    reg __req_done = 1'b0;

    // DUT parameters
    parameter dw = 8;
    
    // Testbench signals
    reg clk;
    reg rst;
    reg clr;
    reg [dw:1] din;
    reg we;
    reg re;
    wire [dw:1] dout;
    wire full;
    wire empty;
    
    // Clock generation
    always #5 clk = ~clk;
    
    // DUT instantiation
    fifo4 #(.dw(dw)) dut (
        .clk(clk),
        .rst(rst),
        .clr(clr),
        .din(din),
        .we(we),
        .dout(dout),
        .re(re),
        .full(full),
        .empty(empty)
    );
    
    // Task to wait one full clock cycle (stimulus applied on negedge, sampled on posedge)
    task wait_cycle();
        @(negedge clk);
        @(posedge clk);
        #1; // Small delay to allow outputs to settle
    endtask
    
    // Task to apply stimulus on negedge and wait for posedge sampling
    task apply_and_sample();
        @(negedge clk);
        @(posedge clk);
        #1;
    endtask
    
    // Task to check reset state (empty=1, full=0)
    task check_reset_state(string scenario);
        // Check empty flag is asserted
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: empty flag should be 1 after reset, got %b", scenario, empty); end
        end
        
        // Check full flag is deasserted
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: full flag should be 0 after reset, got %b", scenario, full); end
        end
    endtask
    
    // Task to verify FIFO can accept writes and reads after reset
    task verify_fifo_operational_after_reset(string scenario);
        reg [dw:1] test_data;
        integer i;
        
        // Write 4 values to fill FIFO
        for (i = 0; i < 4; i = i + 1) begin
            test_data = i + 8'hA0;
            @(negedge clk);
            din = test_data;
            we = 1'b1;
            re = 1'b0;
            clr = 1'b0;
            rst = 1'b1;
            
            @(posedge clk);
            #1;
            
            // After first write, empty should deassert
            if (i == 0) begin
                if (empty !== 1'b0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: empty should deassert after first write post-reset", scenario); end
                end
            end
            
            // After last write, full should assert
            if (i == 3) begin
                if (full !== 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: full should assert after filling FIFO post-reset", scenario); end
                end
            end
        end
        
        // Read back all 4 values
        for (i = 0; i < 4; i = i + 1) begin
            test_data = i + 8'hA0;
            @(negedge clk);
            din = {dw{1'b0}};
            we = 1'b0;
            re = 1'b1;
            clr = 1'b0;
            rst = 1'b1;
            
            @(posedge clk);
            #1;
            
            if (dout !== test_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: read data mismatch. Expected %h, got %h at index %0d",
                       scenario, test_data, dout, i); end
            end
            
            // After last read, empty should assert
            if (i == 3) begin
                if (empty !== 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: empty should assert after reading all data post-reset", scenario); end
                end
            end
        end
    endtask
    
    // Task to apply reset while operations are active
    task apply_reset_during_operation(reg we_active, reg re_active, string scenario);
        reg [dw:1] test_data;
        
        // First, put FIFO in a non-empty state by writing one value
        @(negedge clk);
        din = 8'h55;
        we = 1'b1;
        re = 1'b0;
        clr = 1'b0;
        rst = 1'b1;
        
        @(posedge clk);
        #1;
        
        // Verify FIFO is not empty after write
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: FIFO should not be empty before reset", scenario); end
        end
        
        // Now apply reset with specified control signals
        @(negedge clk);
        din = 8'hAA;
        we = we_active;
        re = re_active;
        clr = 1'b0;
        rst = 1'b0; // Assert reset (active low)
        
        @(posedge clk);
        #1;
        
        // Check reset state
        check_reset_state(scenario);
        
        // Deassert reset
        @(negedge clk);
        rst = 1'b1;
        we = 1'b0;
        re = 1'b0;
        
        @(posedge clk);
        #1;
        
        // Verify FIFO is operational
        verify_fifo_operational_after_reset(scenario);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        clk = 1'b0;
        rst = 1'b1; // Start with reset deasserted
        clr = 1'b0;
        din = {dw{1'b0}};
        we = 1'b0;
        re = 1'b0;
        
        // Wait a few clock cycles for initialization
        repeat(3) @(posedge clk);
        
        // ============================================
        // Scenario 1: reset_asserted
        // Basic reset assertion when FIFO is idle
        // ============================================
        $display("Running scenario: reset_asserted");
        
        // Put FIFO in a known non-empty state first
        @(negedge clk);
        din = 8'h42;
        we = 1'b1;
        re = 1'b0;
        clr = 1'b0;
        rst = 1'b1;
        
        @(posedge clk);
        #1;
        
        // Verify FIFO is not empty after write
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_asserted: FIFO should not be empty before reset"); end
        end
        
        // Assert reset
        @(negedge clk);
        rst = 1'b0;
        we = 1'b0;
        re = 1'b0;
        
        @(posedge clk);
        #1;
        
        // Check reset state
        check_reset_state("reset_asserted");
        
        // Deassert reset
        @(negedge clk);
        rst = 1'b1;
        
        @(posedge clk);
        #1;
        
        // Verify FIFO is operational after reset
        verify_fifo_operational_after_reset("reset_asserted");
        
        $display("PASS: reset_asserted scenario completed");
        
        // ============================================
        // Scenario 2: reset_asserted_with_we
        // Reset asserted while write enable is active
        // ============================================
        $display("Running scenario: reset_asserted_with_we");
        
        apply_reset_during_operation(1'b1, 1'b0, "reset_asserted_with_we");
        
        $display("PASS: reset_asserted_with_we scenario completed");
        
        // ============================================
        // Scenario 3: reset_asserted_with_re
        // Reset asserted while read enable is active
        // ============================================
        $display("Running scenario: reset_asserted_with_re");
        
        apply_reset_during_operation(1'b0, 1'b1, "reset_asserted_with_re");
        
        $display("PASS: reset_asserted_with_re scenario completed");
        
        // ============================================
        // Additional corner case: Reset during simultaneous read and write
        // ============================================
        $display("Running scenario: reset_asserted_with_we_and_re");
        
        apply_reset_during_operation(1'b1, 1'b1, "reset_asserted_with_we_and_re");
        
        $display("PASS: reset_asserted_with_we_and_re scenario completed");
        
        // ============================================
        // Additional corner case: Multiple resets in sequence
        // ============================================
        $display("Running scenario: multiple_resets");
        
        // Fill FIFO partially with two writes
        @(negedge clk);
        din = 8'h11;
        we = 1'b1;
        re = 1'b0;
        clr = 1'b0;
        rst = 1'b1;
        
        @(posedge clk);
        #1;
        
        @(negedge clk);
        din = 8'h22;
        we = 1'b1;
        re = 1'b0;
        
        @(posedge clk);
        #1;
        
        // Verify FIFO is not empty
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] multiple_resets: FIFO should not be empty before first reset"); end
        end
        
        // First reset
        @(negedge clk);
        rst = 1'b0;
        we = 1'b0;
        re = 1'b0;
        
        @(posedge clk);
        #1;
        
        check_reset_state("multiple_resets_1");
        
        // Deassert reset
        @(negedge clk);
        rst = 1'b1;
        
        @(posedge clk);
        #1;
        
        // Write one value
        @(negedge clk);
        din = 8'h33;
        we = 1'b1;
        re = 1'b0;
        
        @(posedge clk);
        #1;
        
        // Verify not empty after write
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] multiple_resets: FIFO should not be empty before second reset"); end
        end
        
        // Second reset
        @(negedge clk);
        rst = 1'b0;
        we = 1'b0;
        re = 1'b0;
        
        @(posedge clk);
        #1;
        
        check_reset_state("multiple_resets_2");
        
        // Deassert reset
        @(negedge clk);
        rst = 1'b1;
        
        @(posedge clk);
        #1;
        
        // Verify FIFO is operational after multiple resets
        verify_fifo_operational_after_reset("multiple_resets");
        
        $display("PASS: multiple_resets scenario completed");
        
        // ============================================
        // Additional corner case: Reset held for multiple cycles
        // ============================================
        $display("Running scenario: reset_held_multiple_cycles");
        
        // Put FIFO in non-empty state
        @(negedge clk);
        din = 8'h77;
        we = 1'b1;
        re = 1'b0;
        clr = 1'b0;
        rst = 1'b1;
        
        @(posedge clk);
        #1;
        
        // Verify not empty
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_held_multiple_cycles: FIFO should not be empty before reset"); end
        end
        
        // Assert reset and hold for 3 cycles
        @(negedge clk);
        rst = 1'b0;
        we = 1'b0;
        re = 1'b0;
        
        repeat(3) @(posedge clk);
        #1;
        
        // Check reset state is maintained
        check_reset_state("reset_held_multiple_cycles");
        
        // Deassert reset
        @(negedge clk);
        rst = 1'b1;
        
        @(posedge clk);
        #1;
        
        // Verify FIFO is operational
        verify_fifo_operational_after_reset("reset_held_multiple_cycles");
        
        $display("PASS: reset_held_multiple_cycles scenario completed");
        
        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_ASYNC_RESET]");
        $display("ALL TESTS PASSED");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] Simulation timeout - tests did not complete"); end
    end

endmodule

// ===== Requirement Group: REQ_CLEAR_OPERATION =====
module tb_REQ_CLEAR_OPERATION;
    reg __req_done = 1'b0;

    // DUT parameters and local constants
    localparam DW = 8;
    localparam FIFO_DEPTH = 4;

    // DUT interface signals
    logic clk;
    logic rst;
    logic clr;
    logic [DW:1] din;
    logic we;
    logic [DW:1] dout;
    logic re;
    logic full;
    logic empty;

    // Instantiate DUT
    fifo4 #(.dw(DW)) dut (
        .clk(clk),
        .rst(rst),
        .clr(clr),
        .din(din),
        .we(we),
        .dout(dout),
        .re(re),
        .full(full),
        .empty(empty)
    );

    // Clock generation: 10 time units period
    always #5 clk = ~clk;

    // Expected state tracking
    logic [DW:1] expected_mem [0:FIFO_DEPTH-1];
    logic [1:0] expected_wp;
    logic [1:0] expected_rp;
    logic expected_gb;
    logic expected_full;
    logic expected_empty;

    // Task to initialize expected state to default (empty FIFO)
    task automatic init_expected_state();
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;
        expected_full = 1'b0;
        expected_empty = 1'b1;
    endtask

    // Task to apply reset sequence
    task automatic apply_reset();
        rst = 1'b0;
        clr = 1'b0;
        we = 1'b0;
        re = 1'b0;
        din = {DW{1'b0}};
        @(negedge clk);
        rst = 1'b1;
        @(negedge clk);
        init_expected_state();
    endtask

    // Task to wait for a specified number of clock cycles (posedge to posedge)
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge clk);
    endtask

    // Task to perform a write operation and update expected state
    task automatic do_write(input logic [DW:1] data);
        if (expected_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] Attempted write while FIFO expected full"); end
        end
        @(negedge clk);
        we = 1'b1;
        re = 1'b0;
        din = data;
        clr = 1'b0;
        @(posedge clk);
        expected_mem[expected_wp] = data;
        expected_wp = expected_wp + 2'b01;
        if (expected_wp == expected_rp) begin
            expected_gb = 1'b1;
            expected_full = 1'b1;
        end
        expected_empty = 1'b0;
        @(negedge clk);
        we = 1'b0;
    endtask

    // Task to perform a read operation and update expected state
    task automatic do_read();
        if (expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] Attempted read while FIFO expected empty"); end
        end
        @(negedge clk);
        re = 1'b1;
        we = 1'b0;
        clr = 1'b0;
        @(posedge clk);
        expected_rp = expected_rp + 2'b01;
        if (expected_gb) begin
            expected_gb = 1'b0;
            expected_full = 1'b0;
        end
        if (expected_wp == expected_rp) begin
            expected_empty = 1'b1;
        end
        @(negedge clk);
        re = 1'b0;
    endtask

    // Task to check DUT outputs against expected state
    task automatic check_state(string scenario);
        if (full !== expected_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: full flag mismatch. Expected %b, got %b",
                   scenario, expected_full, full); end
        end
        if (empty !== expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: empty flag mismatch. Expected %b, got %b",
                   scenario, expected_empty, empty); end
        end
        if (!expected_empty) begin
            if (dout !== expected_mem[expected_rp]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: dout mismatch. Expected %h, got %h",
                       scenario, expected_mem[expected_rp], dout); end
            end
        end
    endtask

    // Task to assert clear (with we=0, re=0) and verify FIFO returns to default state
    task automatic assert_clear_and_check(string scenario);
        @(negedge clk);
        clr = 1'b1;
        we = 1'b0;
        re = 1'b0;
        @(posedge clk);
        init_expected_state();
        check_state(scenario);
        @(negedge clk);
        clr = 1'b0;
        @(posedge clk);
        check_state({scenario, " after clr deassert"});
    endtask

    // -----------------------------------------------------------------------
    // Main test sequence
    // -----------------------------------------------------------------------
    initial begin
        clk = 1'b0;
        rst = 1'b0;
        clr = 1'b0;
        we = 1'b0;
        re = 1'b0;
        din = {DW{1'b0}};

        apply_reset();
        wait_cycles(2);

        // ---------------------------------------------------------------
        // Scenario 1: clear_asserted (FIFO empty)
        // ---------------------------------------------------------------
        $display("Running scenario: clear_asserted");
        assert_clear_and_check("clear_asserted");

        // ---------------------------------------------------------------
        // Scenario 2: clear_asserted_with_we
        // Assert clear after we was asserted in previous cycle, not simultaneously.
        // First write data, then assert clr alone to verify clear overrides
        // previous non-empty state.
        // ---------------------------------------------------------------
        $display("Running scenario: clear_asserted_with_we");

        do_write(8'hA5);
        do_write(8'h5A);
        check_state("clear_asserted_with_we: after writes");

        // Assert clear alone (we=0) to clear the FIFO
        assert_clear_and_check("clear_asserted_with_we");

        // Verify FIFO is operational after clear
        do_write(8'hCC);
        check_state("clear_asserted_with_we: write after clear");
        do_read();
        check_state("clear_asserted_with_we: read after clear");
        if (!expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] clear_asserted_with_we: FIFO not empty after read"); end
        end

        // ---------------------------------------------------------------
        // Scenario 3: clear_asserted_with_re
        // Assert clear after re was asserted in previous cycle, not simultaneously.
        // First write data, read one item, then assert clr alone to verify clear
        // overrides previous non-empty state.
        // ---------------------------------------------------------------
        $display("Running scenario: clear_asserted_with_re");

        do_write(8'h11);
        do_write(8'h22);
        do_write(8'h33);
        do_read();
        check_state("clear_asserted_with_re: after writes and read");

        // Assert clear alone (re=0) to clear the FIFO
        assert_clear_and_check("clear_asserted_with_re");

        // Verify FIFO is operational after clear
        do_write(8'hDD);
        check_state("clear_asserted_with_re: write after clear");
        do_read();
        check_state("clear_asserted_with_re: read after clear");
        if (!expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] clear_asserted_with_re: FIFO not empty after read"); end
        end

        // ---------------------------------------------------------------
        // Scenario 4: clear_when_full
        // ---------------------------------------------------------------
        $display("Running scenario: clear_when_full");

        do_write(8'hAA);
        do_write(8'hBB);
        do_write(8'hCC);
        do_write(8'hDD);
        check_state("clear_when_full: FIFO full");
        if (!expected_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] FIFO not full before clear test"); end
        end

        assert_clear_and_check("clear_when_full");

        // ---------------------------------------------------------------
        // Scenario 5: post_clear_operation
        // Verify multiple clear cycles and subsequent operations
        // ---------------------------------------------------------------
        $display("Running scenario: post_clear_operation");

        // Clear again from empty state
        assert_clear_and_check("post_clear_operation: clear from empty");

        // Write and read to confirm normal operation
        do_write(8'h42);
        check_state("post_clear_operation: write after clear");
        do_read();
        check_state("post_clear_operation: read after clear");
        if (!expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] post_clear_operation: FIFO not empty after read"); end
        end

        // Clear from empty again
        assert_clear_and_check("post_clear_operation: second clear from empty");

        $display("PASS: [REQ_CLEAR_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_READ_OPERATION =====
module tb_REQ_READ_OPERATION;
    reg __req_done = 1'b0;

    // DUT parameters and local constants
    localparam DW = 8;
    localparam FIFO_DEPTH = 4;

    // DUT signals
    logic clk;
    logic rst;
    logic clr;
    logic [DW:1] din;
    logic we;
    logic [DW:1] dout;
    logic re;
    logic full;
    logic empty;

    // Testbench state
    logic [DW:1] expected_mem [0:FIFO_DEPTH-1];
    logic [1:0]  expected_rp;
    logic [1:0]  expected_wp;
    logic        expected_gb;
    int          write_count;
    int          read_count;

    // DUT instantiation
    fifo4 #(.dw(DW)) dut (
        .clk   (clk),
        .rst   (rst),
        .clr   (clr),
        .din   (din),
        .we    (we),
        .dout  (dout),
        .re    (re),
        .full  (full),
        .empty (empty)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task: Initialize DUT and testbench state
    task automatic init();
        clk   = 0;
        rst   = 1;
        clr   = 0;
        din   = '0;
        we    = 0;
        re    = 0;
        expected_rp   = 0;
        expected_wp   = 0;
        expected_gb   = 0;
        write_count   = 0;
        read_count    = 0;
        foreach (expected_mem[i]) expected_mem[i] = '0;

        // Apply reset
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        rst = 1;
        @(negedge clk);

        // Verify reset state
        check_empty_flag(1);
        check_full_flag(0);
    endtask

    // Task: Write one word to FIFO
    task automatic write_word(input logic [DW:1] data);
        @(negedge clk);
        din = data;
        we  = 1;
        re  = 0;
        @(negedge clk);
        we  = 0;

        // Update expected state
        expected_mem[expected_wp] = data;
        expected_wp = expected_wp + 1;
        if (expected_wp == expected_rp)
            expected_gb = 1;
        write_count++;
    endtask

    // Task: Read one word from FIFO and return the expected data
    task automatic read_word(output logic [DW:1] data_out);
        // Capture expected data before pointer update
        data_out = expected_mem[expected_rp];

        @(negedge clk);
        re  = 1;
        we  = 0;
        @(negedge clk);
        re  = 0;

        // Update expected state after read
        expected_rp = expected_rp + 1;
        if (expected_gb)
            expected_gb = 0;
        read_count++;
    endtask

    // Task: Check empty flag
    task automatic check_empty_flag(input logic expected);
        if (empty !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] empty flag mismatch. Expected %b, got %b",
                   expected, empty); end
        end
    endtask

    // Task: Check full flag
    task automatic check_full_flag(input logic expected);
        if (full !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] full flag mismatch. Expected %b, got %b",
                   expected, full); end
        end
    endtask

    // Task: Check dout value
    task automatic check_dout(input logic [DW:1] expected);
        if (dout !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] dout mismatch. Expected %h, got %h",
                   expected, dout); end
        end
    endtask

    // Task: Fill FIFO completely
    task automatic fill_fifo();
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            write_word(DW'(i + 1));
        end
        check_full_flag(1);
        check_empty_flag(0);
    endtask

    // Task: Empty FIFO completely
    task automatic empty_fifo();
        logic [DW:1] rd_data;
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            read_word(rd_data);
            check_dout(rd_data);
        end
        check_empty_flag(1);
        check_full_flag(0);
    endtask

    // Test: read_when_not_empty
    task automatic test_read_when_not_empty();
        logic [DW:1] rd_data;
        $display("Running test_read_when_not_empty...");
        init();

        // Write two words
        write_word(8'hAA);
        write_word(8'hBB);

        // Read first word
        read_word(rd_data);
        check_dout(rd_data);
        check_empty_flag(0);

        // Read second word
        read_word(rd_data);
        check_dout(rd_data);
        check_empty_flag(1);

        $display("test_read_when_not_empty PASSED");
    endtask

    // Test: read_from_first_slot
    task automatic test_read_from_first_slot();
        logic [DW:1] rd_data;
        $display("Running test_read_from_first_slot...");
        init();

        // Write one word to slot 0
        write_word(8'h11);

        // Read from slot 0
        read_word(rd_data);
        check_dout(rd_data);
        check_empty_flag(1);

        $display("test_read_from_first_slot PASSED");
    endtask

    // Test: read_from_last_slot
    task automatic test_read_from_last_slot();
        logic [DW:1] rd_data;
        $display("Running test_read_from_last_slot...");
        init();

        // Fill FIFO (slots 0,1,2,3)
        fill_fifo();

        // Read all except last
        for (int i = 0; i < FIFO_DEPTH-1; i++) begin
            read_word(rd_data);
            check_dout(rd_data);
        end

        // Now read from last slot (slot 3)
        read_word(rd_data);
        check_dout(rd_data);
        check_empty_flag(1);

        $display("test_read_from_last_slot PASSED");
    endtask

    // Test: read_when_full
    task automatic test_read_when_full();
        logic [DW:1] rd_data;
        $display("Running test_read_when_full...");
        init();

        // Fill FIFO
        fill_fifo();

        // Read while full - first read should succeed and deassert full
        read_word(rd_data);
        check_dout(rd_data);
        check_full_flag(0);
        check_empty_flag(0);

        // Read remaining
        for (int i = 1; i < FIFO_DEPTH; i++) begin
            read_word(rd_data);
            check_dout(rd_data);
        end
        check_empty_flag(1);

        $display("test_read_when_full PASSED");
    endtask

    // Test: read pointer wrap-around
    task automatic test_read_pointer_wraparound();
        logic [DW:1] rd_data;
        $display("Running test_read_pointer_wraparound...");
        init();

        // Fill FIFO
        fill_fifo();

        // Read all 4 entries
        empty_fifo();

        // Write two more entries (should wrap to slots 0,1)
        write_word(8'h55);
        write_word(8'h66);

        // Read them back
        read_word(rd_data);
        check_dout(rd_data);
        read_word(rd_data);
        check_dout(rd_data);
        check_empty_flag(1);

        $display("test_read_pointer_wraparound PASSED");
    endtask

    // Test: read after clear
    task automatic test_read_after_clear();
        logic [DW:1] rd_data;
        $display("Running test_read_after_clear...");
        init();

        // Write two words
        write_word(8'hAA);
        write_word(8'hBB);

        // Assert clear
        @(negedge clk);
        clr = 1;
        @(negedge clk);
        clr = 0;

        // Reset expected state
        expected_rp = 0;
        expected_wp = 0;
        expected_gb = 0;
        write_count = 0;
        read_count  = 0;

        check_empty_flag(1);
        check_full_flag(0);

        // Write and read to verify normal operation
        write_word(8'hCC);
        read_word(rd_data);
        check_dout(rd_data);
        check_empty_flag(1);

        $display("test_read_after_clear PASSED");
    endtask

    // Test: consecutive reads without writes
    task automatic test_consecutive_reads();
        logic [DW:1] rd_data;
        $display("Running test_consecutive_reads...");
        init();

        // Write three words
        write_word(8'h10);
        write_word(8'h20);
        write_word(8'h30);

        // Read all three consecutively
        read_word(rd_data);
        check_dout(rd_data);
        read_word(rd_data);
        check_dout(rd_data);
        read_word(rd_data);
        check_dout(rd_data);
        check_empty_flag(1);

        $display("test_consecutive_reads PASSED");
    endtask

    // Test: read with re held high for multiple cycles
    task automatic test_read_multiple_cycles();
        logic [DW:1] rd_data1;
        logic [DW:1] rd_data2;
        $display("Running test_read_multiple_cycles...");
        init();

        // Write two words
        write_word(8'h77);
        write_word(8'h88);

        // Capture expected data before reads
        rd_data1 = expected_mem[expected_rp];
        rd_data2 = expected_mem[expected_rp + 1];

        // Assert re for two cycles - should read two words
        @(negedge clk);
        re = 1;
        @(negedge clk);  // First read
        check_dout(rd_data1);
        @(negedge clk);  // Second read
        check_dout(rd_data2);
        re = 0;

        // Update expected state
        expected_rp = expected_rp + 2;
        expected_gb = 0;
        read_count = read_count + 2;

        check_empty_flag(1);

        $display("test_read_multiple_cycles PASSED");
    endtask

    // Main test sequence
    initial begin
        $display("Starting tb_REQ_READ_OPERATION...");

        test_read_when_not_empty();
        test_read_from_first_slot();
        test_read_from_last_slot();
        test_read_when_full();
        test_read_pointer_wraparound();
        test_read_after_clear();
        test_consecutive_reads();
        test_read_multiple_cycles();

        $display("PASS: [REQ_READ_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_FULL_FLAG =====
module tb_REQ_FULL_FLAG;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam DW = 8;

    // DUT signals
    logic clk;
    logic rst;
    logic clr;
    logic [DW:1] din;
    logic we;
    logic [DW:1] dout;
    logic re;
    logic full;
    logic empty;

    // Instantiate DUT
    fifo4 #(.dw(DW)) dut (
        .clk(clk),
        .rst(rst),
        .clr(clr),
        .din(din),
        .we(we),
        .dout(dout),
        .re(re),
        .full(full),
        .empty(empty)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Test data
    logic [DW:1] test_data [0:7];
    integer i;

    // Initialize test data
    initial begin
        test_data[0] = 8'hA1;
        test_data[1] = 8'hB2;
        test_data[2] = 8'hC3;
        test_data[3] = 8'hD4;
        test_data[4] = 8'hE5;
        test_data[5] = 8'hF6;
        test_data[6] = 8'h07;
        test_data[7] = 8'h18;
    end

    // Task to apply reset
    task automatic apply_reset();
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        rst = 1;
        @(posedge clk);
    endtask

    // Task to apply clear
    task automatic apply_clear();
        @(negedge clk);
        clr = 1;
        @(negedge clk);
        clr = 0;
        @(posedge clk);
    endtask

    // Task to write one element
    task automatic write_fifo(input logic [DW:1] data);
        @(negedge clk);
        din = data;
        we = 1;
        re = 0;
        @(negedge clk);
        we = 0;
        @(posedge clk);
    endtask

    // Task to read one element
    task automatic read_fifo();
        @(negedge clk);
        re = 1;
        we = 0;
        @(negedge clk);
        re = 0;
        @(posedge clk);
    endtask

    // Task to perform simultaneous read and write
    task automatic read_write_fifo(input logic [DW:1] data);
        @(negedge clk);
        din = data;
        we = 1;
        re = 1;
        @(negedge clk);
        we = 0;
        re = 0;
        @(posedge clk);
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs
        clk = 0;
        rst = 1;
        clr = 0;
        din = 0;
        we = 0;
        re = 0;

        // Apply reset and wait for first posedge
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        rst = 1;
        @(posedge clk);

        // Verify initial state: FIFO should be empty, not full
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] After reset, full flag should be 0, got %b", full); end
        end
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] After reset, empty flag should be 1, got %b", empty); end
        end

        // Test scenario: fifo_is_full
        // Fill the FIFO with 4 writes and verify full flag asserts
        $display("Test: fifo_is_full - Fill FIFO and verify full flag");
        for (i = 0; i < 4; i++) begin
            write_fifo(test_data[i]);
            // After each write, check flags
            if (i < 3) begin
                // Not yet full
                if (full !== 1'b0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] After %0d writes, full should be 0, got %b", i+1, full); end
                end
                if (empty !== 1'b0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] After %0d writes, empty should be 0, got %b", i+1, empty); end
                end
            end else begin
                // After 4th write, FIFO should be full
                if (full !== 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] After 4 writes, full should be 1, got %b", full); end
                end
                if (empty !== 1'b0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] After 4 writes, empty should be 0, got %b", empty); end
                end
            end
        end

        // Verify full stays asserted while FIFO is full
        @(posedge clk);
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] Full flag should remain 1 when FIFO is full, got %b", full); end
        end

        // Test scenario: fifo_full_with_write_attempt
        // Attempt to write when FIFO is full, verify full remains asserted
        // and data is not corrupted
        $display("Test: fifo_full_with_write_attempt - Write to full FIFO");
        @(negedge clk);
        din = test_data[4];
        we = 1;
        re = 0;
        @(negedge clk);
        we = 0;
        @(posedge clk);

        // Full should still be asserted after the write attempt
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] After write attempt to full FIFO, full should remain 1, got %b", full); end
        end

        // Read one element to make space, then verify data integrity
        read_fifo();

        // Check that the first written data is read correctly
        if (dout !== test_data[0]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] First read data mismatch: expected %h, got %h", test_data[0], dout); end
        end

        // After one read, FIFO should not be full
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] After reading from full FIFO, full should be 0, got %b", full); end
        end

        // Read remaining elements to verify no data corruption from the write attempt
        for (i = 1; i < 4; i++) begin
            read_fifo();
            if (dout !== test_data[i]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] Data corruption after full write attempt: expected %h, got %h at index %0d", test_data[i], dout, i); end
            end
        end

        // FIFO should now be empty
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] After reading all elements, empty should be 1, got %b", empty); end
        end

        // Additional corner case: Fill, read one, write one, verify full again
        $display("Test: Fill, read one, write one, verify full again");
        // Fill FIFO
        for (i = 0; i < 4; i++) begin
            write_fifo(test_data[i]);
        end
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] After refill, full should be 1, got %b", full); end
        end

        // Read one
        read_fifo();
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] After one read from full, full should be 0, got %b", full); end
        end

        // Write one, should become full again
        write_fifo(test_data[4]);
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] After write to almost-full FIFO, full should be 1, got %b", full); end
        end

        // Test clear operation effect on full flag
        $display("Test: Clear full FIFO and verify full flag deasserts");
        apply_clear();
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] After clear, full should be 0, got %b", full); end
        end
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] After clear, empty should be 1, got %b", empty); end
        end

        // Test reset operation effect on full flag
        $display("Test: Fill then reset, verify full flag deasserts");
        // Fill FIFO again
        for (i = 0; i < 4; i++) begin
            write_fifo(test_data[i]);
        end
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] After fill before reset, full should be 1, got %b", full); end
        end

        // Apply reset
        apply_reset();
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] After reset of full FIFO, full should be 0, got %b", full); end
        end
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] After reset of full FIFO, empty should be 1, got %b", empty); end
        end

        // Test simultaneous read and write on full FIFO
        $display("Test: Simultaneous read and write on full FIFO");
        // Fill FIFO
        for (i = 0; i < 4; i++) begin
            write_fifo(test_data[i]);
        end
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] Before simultaneous op, full should be 1, got %b", full); end
        end

        // Simultaneous read and write
        read_write_fifo(test_data[5]);

        // After simultaneous read/write on full FIFO, it should remain full
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] After simultaneous read/write on full FIFO, full should remain 1, got %b", full); end
        end
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] After simultaneous read/write on full FIFO, empty should be 0, got %b", empty); end
        end

        // Verify data integrity after simultaneous operation
        // Read all 4 elements
        for (i = 0; i < 4; i++) begin
            read_fifo();
            // Expected: test_data[1], test_data[2], test_data[3], test_data[5]
            if (i < 3) begin
                if (dout !== test_data[i+1]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] Data mismatch after simultaneous op: expected %h, got %h at read %0d", test_data[i+1], dout, i); end
                end
            end else begin
                if (dout !== test_data[5]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] Data mismatch after simultaneous op: expected %h, got %h at read %0d", test_data[5], dout, i); end
                end
            end
        end

        // All tests passed
        $display("PASS: [REQ_FULL_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_EMPTY_FLAG =====
module tb_REQ_EMPTY_FLAG;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam DW = 8;

    // DUT signals
    logic clk;
    logic rst;
    logic clr;
    logic [DW:1] din;
    logic we;
    logic [DW:1] dout;
    logic re;
    logic full;
    logic empty;

    // Testbench expected state
    logic [DW:1] expected_data [0:3];
    logic [1:0]  expected_wp;
    logic [1:0]  expected_rp;
    logic        expected_gb;
    logic        expected_empty;
    logic        expected_full;

    // DUT instantiation
    fifo4 #(.dw(DW)) dut (
        .clk(clk),
        .rst(rst),
        .clr(clr),
        .din(din),
        .we(we),
        .dout(dout),
        .re(re),
        .full(full),
        .empty(empty)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task to apply reset with proper timing
    task automatic apply_reset();
        // Drive reset low (active) for multiple cycles
        rst = 1'b0;
        clr = 1'b0;
        we  = 1'b0;
        re  = 1'b0;
        din = '0;
        repeat(3) @(posedge clk);
        // Deassert reset away from clock edge
        @(negedge clk);
        rst = 1'b1;
        @(posedge clk);
        // Initialize expected state after reset
        expected_wp    = 2'b00;
        expected_rp    = 2'b00;
        expected_gb    = 1'b0;
        expected_empty = 1'b1;
        expected_full  = 1'b0;
    endtask

    // Task to apply clear
    task automatic apply_clear();
        @(negedge clk);
        clr = 1'b1;
        @(posedge clk);
        @(negedge clk);
        clr = 1'b0;
        @(posedge clk);
        // Initialize expected state after clear
        expected_wp    = 2'b00;
        expected_rp    = 2'b00;
        expected_gb    = 1'b0;
        expected_empty = 1'b1;
        expected_full  = 1'b0;
    endtask

    // Task to perform a write operation
    task automatic do_write(input logic [DW:1] data);
        @(negedge clk);
        din = data;
        we  = 1'b1;
        re  = 1'b0;
        @(posedge clk);
        @(negedge clk);
        we  = 1'b0;
        @(posedge clk);
        // Update expected state
        expected_data[expected_wp] = data;
        expected_wp = expected_wp + 2'b01;
        // Update gray bit and flags
        if (expected_wp == expected_rp) begin
            expected_gb = 1'b1;
        end
        expected_empty = 1'b0;
        if ((expected_wp == expected_rp) && (expected_gb == 1'b1)) begin
            expected_full = 1'b1;
        end else begin
            expected_full = 1'b0;
        end
    endtask

    // Task to perform a read operation
    task automatic do_read();
        @(negedge clk);
        re  = 1'b1;
        we  = 1'b0;
        @(posedge clk);
        @(negedge clk);
        re  = 1'b0;
        @(posedge clk);
        // Update expected state
        expected_rp = expected_rp + 2'b01;
        // Update gray bit and flags
        if (expected_wp == expected_rp) begin
            expected_gb = 1'b0;
        end
        if ((expected_wp == expected_rp) && (expected_gb == 1'b0)) begin
            expected_empty = 1'b1;
        end else begin
            expected_empty = 1'b0;
        end
        expected_full = 1'b0;
    endtask

    // Task to check empty flag
    task automatic check_empty();
        #1; // Allow combinational outputs to settle
        if (empty !== expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Empty flag mismatch. Expected %b, got %b at time %t",
                   expected_empty, empty, $time); end
        end
    endtask

    // Task to check full flag
    task automatic check_full();
        #1;
        if (full !== expected_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Full flag mismatch. Expected %b, got %b at time %t",
                   expected_full, full, $time); end
        end
    endtask

    // Task to check data output
    task automatic check_data();
        #1;
        if (!expected_empty) begin
            if (dout !== expected_data[expected_rp]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Data output mismatch. Expected %h, got %h at time %t",
                       expected_data[expected_rp], dout, $time); end
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize all signals at time 0
        clk = 1'b0;
        rst = 1'b0;
        clr = 1'b0;
        we  = 1'b0;
        re  = 1'b0;
        din = '0;

        // Apply reset
        apply_reset();

        // ============================================
        // Scenario: fifo_is_empty
        // Verify empty flag after reset
        // ============================================
        $display("Test: fifo_is_empty - Check empty after reset");
        check_empty();

        // Write one element, then read it back to become empty
        $display("Test: fifo_is_empty - Write then read to empty");
        do_write(8'hAA);
        check_empty(); // Should not be empty
        do_read();
        check_empty(); // Should be empty now

        // Fill FIFO completely, then read all to empty
        $display("Test: fifo_is_empty - Fill then drain to empty");
        do_write(8'h11);
        do_write(8'h22);
        do_write(8'h33);
        do_write(8'h44);
        check_empty(); // Should not be empty
        do_read();
        do_read();
        do_read();
        do_read();
        check_empty(); // Should be empty

        // ============================================
        // Scenario: fifo_empty_with_read_attempt
        // Verify behavior when reading from empty FIFO
        // ============================================
        $display("Test: fifo_empty_with_read_attempt - Read from empty FIFO");
        apply_reset();
        check_empty();

        // Attempt read while empty
        @(negedge clk);
        re = 1'b1;
        we = 1'b0;
        @(posedge clk);
        @(negedge clk);
        re = 1'b0;
        @(posedge clk);
        // After read attempt, FIFO should still be empty
        // According to spec, read is enabled only when not empty.
        // If read is attempted while empty, pointers should not change.
        expected_wp    = 2'b00;
        expected_rp    = 2'b00;
        expected_gb    = 1'b0;
        expected_empty = 1'b1;
        expected_full  = 1'b0;
        check_empty();

        // Write one element, read it, then attempt extra read
        $display("Test: fifo_empty_with_read_attempt - Extra read after draining");
        do_write(8'h55);
        do_read();
        check_empty();
        // Attempt extra read
        @(negedge clk);
        re = 1'b1;
        we = 1'b0;
        @(posedge clk);
        @(negedge clk);
        re = 1'b0;
        @(posedge clk);
        // Should remain empty
        expected_wp    = 2'b01;
        expected_rp    = 2'b01;
        expected_gb    = 1'b0;
        expected_empty = 1'b1;
        expected_full  = 1'b0;
        check_empty();

        // ============================================
        // Additional corner case: clear operation
        // ============================================
        $display("Test: Clear operation and empty flag");
        apply_reset();
        do_write(8'hAA);
        do_write(8'hBB);
        check_empty();
        apply_clear();
        check_empty();

        // ============================================
        // Additional corner case: wrap-around empty
        // ============================================
        $display("Test: Wrap-around empty condition");
        apply_reset();
        // Write 4, read 2, write 2, read 4 to test wrap-around
        do_write(8'h01);
        do_write(8'h02);
        do_write(8'h03);
        do_write(8'h04);
        do_read();
        do_read();
        // After 4 writes: wp=0, rp=0, gb=1, full=1, empty=0
        // After 1st read: wp=0, rp=1, gb=0, full=0, empty=0
        // After 2nd read: wp=0, rp=2, gb=0, full=0, empty=0
        check_empty();
        do_write(8'h05);
        do_write(8'h06);
        // Now wp=2, rp=2, gb=1, full=1, empty=0
        check_empty();
        do_read();
        do_read();
        do_read();
        do_read();
        // After 4 reads: wp=2, rp=2, gb=0, full=0, empty=1
        check_empty();

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_EMPTY_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module fifo4_combined_tb;
    tb_REQ_ASYNC_RESET u_REQ_ASYNC_RESET();
    tb_REQ_CLEAR_OPERATION u_REQ_CLEAR_OPERATION();
    tb_REQ_READ_OPERATION u_REQ_READ_OPERATION();
    tb_REQ_FULL_FLAG u_REQ_FULL_FLAG();
    tb_REQ_EMPTY_FLAG u_REQ_EMPTY_FLAG();

    initial begin
        wait (u_REQ_ASYNC_RESET.__req_done && u_REQ_CLEAR_OPERATION.__req_done && u_REQ_READ_OPERATION.__req_done && u_REQ_FULL_FLAG.__req_done && u_REQ_EMPTY_FLAG.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
