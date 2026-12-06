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
    
    // Expected state tracking
    reg [dw:1] expected_mem [0:3];
    reg [1:0] expected_wp;
    reg [1:0] expected_rp;
    reg expected_gb;
    reg [dw:1] expected_dout;
    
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
    
    // Task to initialize testbench state
    task init_tb_state();
        integer i;
        for (i = 0; i < 4; i = i + 1) begin
            expected_mem[i] = {dw{1'b0}};
        end
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;
        expected_dout = {dw{1'b0}};
    endtask
    
    // Task to apply reset and check results
    task check_reset_state(string scenario);
        // Wait for next clock edge to ensure reset is sampled
        @(posedge clk);
        #1; // Small delay to allow outputs to settle
        
        // Check empty flag is asserted
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: empty flag should be 1 after reset, got %b", scenario, empty); end
        end
        
        // Check full flag is deasserted
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: full flag should be 0 after reset, got %b", scenario, full); end
        end
        
        // Verify FIFO is ready for new operations by writing and reading
        // This indirectly verifies wp=0, rp=0, gb=0
    endtask
    
    // Task to verify FIFO can accept writes after reset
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
            rst = 1'b1; // Keep reset deasserted
            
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
        
        // First, put FIFO in a non-empty state
        @(negedge clk);
        din = 8'h55;
        we = 1'b1;
        re = 1'b0;
        clr = 1'b0;
        rst = 1'b1;
        
        @(posedge clk);
        #1;
        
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
        
        init_tb_state();
        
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
        
        // Verify FIFO is not empty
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
        
        // Fill FIFO partially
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
        // Memory contents are not checked after clear/reset, only pointers and flags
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
        // Pre-condition: FIFO should not be full
        if (expected_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] Attempted write while FIFO expected full"); end
        end
        @(negedge clk);
        we = 1'b1;
        re = 1'b0;
        din = data;
        clr = 1'b0;
        @(posedge clk);
        // Update expected state
        expected_mem[expected_wp] = data;
        expected_wp = expected_wp + 2'b01;
        // Check if full condition occurs
        if (expected_wp == expected_rp) begin
            expected_gb = 1'b1;
            expected_full = 1'b1;
        end
        expected_empty = 1'b0;
        // Deassert we after posedge
        @(negedge clk);
        we = 1'b0;
    endtask

    // Task to perform a read operation and update expected state
    task automatic do_read();
        // Pre-condition: FIFO should not be empty
        if (expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] Attempted read while FIFO expected empty"); end
        end
        @(negedge clk);
        re = 1'b1;
        we = 1'b0;
        clr = 1'b0;
        @(posedge clk);
        // Update expected state
        expected_rp = expected_rp + 2'b01;
        if (expected_gb) begin
            expected_gb = 1'b0;
            expected_full = 1'b0;
        end
        if (expected_wp == expected_rp) begin
            expected_empty = 1'b1;
        end
        // Deassert re after posedge
        @(negedge clk);
        re = 1'b0;
    endtask

    // Task to check DUT outputs against expected state
    task automatic check_state(string scenario);
        // Check full flag
        if (full !== expected_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: full flag mismatch. Expected %b, got %b",
                   scenario, expected_full, full); end
        end
        // Check empty flag
        if (empty !== expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: empty flag mismatch. Expected %b, got %b",
                   scenario, expected_empty, empty); end
        end
        // If not empty, check dout matches expected data at read pointer
        if (!expected_empty) begin
            if (dout !== expected_mem[expected_rp]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: dout mismatch. Expected %h, got %h",
                       scenario, expected_mem[expected_rp], dout); end
            end
        end
    endtask

    // Task to assert clear and verify FIFO returns to default state
    task automatic assert_clear_and_check(string scenario);
        @(negedge clk);
        clr = 1'b1;
        we = 1'b0;
        re = 1'b0;
        @(posedge clk);
        // After clear, FIFO should be empty with pointers and gb reset
        init_expected_state();
        // Check outputs immediately after posedge where clr was sampled
        check_state(scenario);
        // Deassert clr
        @(negedge clk);
        clr = 1'b0;
        // Check again after clr deassertion to ensure state persists
        @(posedge clk);
        check_state({scenario, " after clr deassert"});
    endtask

    // -----------------------------------------------------------------------
    // Main test sequence
    // -----------------------------------------------------------------------
    initial begin
        // Initialize clock and signals
        clk = 1'b0;
        rst = 1'b0;
        clr = 1'b0;
        we = 1'b0;
        re = 1'b0;
        din = {DW{1'b0}};

        // Apply reset to start from known state
        apply_reset();
        wait_cycles(2);

        // ---------------------------------------------------------------
        // Scenario 1: clear_asserted
        // Description: Assert clear when FIFO is empty and verify default state.
        // ---------------------------------------------------------------
        $display("Running scenario: clear_asserted");
        // FIFO is already empty after reset
        assert_clear_and_check("clear_asserted");

        // ---------------------------------------------------------------
        // Scenario 2: clear_asserted_with_we
        // Description: Assert clear while write enable is active.
        // First, write some data to make FIFO non-empty, then assert clr
        // simultaneously with we, and verify FIFO clears.
        // ---------------------------------------------------------------
        $display("Running scenario: clear_asserted_with_we");

        // Write two data items to get FIFO into a non-empty state
        do_write(8'hA5);
        do_write(8'h5A);
        check_state("clear_asserted_with_we: after writes");

        // Now assert clr while we is also asserted
        @(negedge clk);
        clr = 1'b1;
        we  = 1'b1;  // we active simultaneously
        re  = 1'b0;
        din = 8'hFF; // irrelevant data
        @(posedge clk);
        // FIFO should be cleared regardless of we
        init_expected_state();
        check_state("clear_asserted_with_we: during clr+we");
        @(negedge clk);
        clr = 1'b0;
        we  = 1'b0;
        @(posedge clk);
        check_state("clear_asserted_with_we: after clr+we deassert");

        // ---------------------------------------------------------------
        // Scenario 3: clear_asserted_with_re
        // Description: Assert clear while read enable is active.
        // First, write data, then read one item to make FIFO non-empty but not full,
        // then assert clr simultaneously with re, and verify FIFO clears.
        // ---------------------------------------------------------------
        $display("Running scenario: clear_asserted_with_re");

        // Write three data items
        do_write(8'h11);
        do_write(8'h22);
        do_write(8'h33);
        // Read one item to leave FIFO with two items
        do_read();
        check_state("clear_asserted_with_re: after writes and read");

        // Now assert clr while re is also asserted
        @(negedge clk);
        clr = 1'b1;
        re  = 1'b1;  // re active simultaneously
        we  = 1'b0;
        @(posedge clk);
        // FIFO should be cleared regardless of re
        init_expected_state();
        check_state("clear_asserted_with_re: during clr+re");
        @(negedge clk);
        clr = 1'b0;
        re  = 1'b0;
        @(posedge clk);
        check_state("clear_asserted_with_re: after clr+re deassert");

        // ---------------------------------------------------------------
        // Additional corner case: clear when FIFO is full
        // ---------------------------------------------------------------
        $display("Running scenario: clear_when_full");

        // Fill FIFO completely
        do_write(8'hAA);
        do_write(8'hBB);
        do_write(8'hCC);
        do_write(8'hDD);
        check_state("clear_when_full: FIFO full");
        if (!expected_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] FIFO not full before clear test"); end
        end

        // Assert clear
        assert_clear_and_check("clear_when_full");

        // ---------------------------------------------------------------
        // Additional corner case: clear when FIFO is empty (already covered,
        // but verify that subsequent operations work correctly after clear)
        // ---------------------------------------------------------------
        $display("Running scenario: post_clear_operation");

        // After clear, FIFO should be empty and ready for new writes
        do_write(8'h42);
        check_state("post_clear_operation: write after clear");
        do_read();
        check_state("post_clear_operation: read after clear");
        if (!expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] FIFO not empty after read following clear"); end
        end

        // All tests passed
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
    logic [DW:1] expected_dout;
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
        expected_dout = '0;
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

    // Task: Read one word from FIFO
    task automatic read_word();
        @(negedge clk);
        re  = 1;
        we  = 0;
        @(negedge clk);
        re  = 0;

        // Update expected state
        expected_dout = expected_mem[expected_rp];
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
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            read_word();
            check_dout(expected_dout);
        end
        check_empty_flag(1);
        check_full_flag(0);
    endtask

    // Test: read_when_not_empty
    task automatic test_read_when_not_empty();
        $display("Running test_read_when_not_empty...");
        init();

        // Write two words
        write_word(8'hAA);
        write_word(8'hBB);

        // Read first word
        read_word();
        check_dout(8'hAA);
        check_empty_flag(0);

        // Read second word
        read_word();
        check_dout(8'hBB);
        check_empty_flag(1);

        $display("test_read_when_not_empty PASSED");
    endtask

    // Test: read_from_first_slot
    task automatic test_read_from_first_slot();
        $display("Running test_read_from_first_slot...");
        init();

        // Write one word to slot 0
        write_word(8'h11);

        // Read from slot 0
        read_word();
        check_dout(8'h11);
        check_empty_flag(1);

        $display("test_read_from_first_slot PASSED");
    endtask

    // Test: read_from_last_slot
    task automatic test_read_from_last_slot();
        $display("Running test_read_from_last_slot...");
        init();

        // Fill FIFO (slots 0,1,2,3)
        fill_fifo();

        // Read all except last
        for (int i = 0; i < FIFO_DEPTH-1; i++) begin
            read_word();
            check_dout(expected_dout);
        end

        // Now read from last slot (slot 3)
        read_word();
        check_dout(8'h04);  // Last written value was 4
        check_empty_flag(1);

        $display("test_read_from_last_slot PASSED");
    endtask

    // Test: read_when_full
    task automatic test_read_when_full();
        $display("Running test_read_when_full...");
        init();

        // Fill FIFO
        fill_fifo();

        // Read while full - first read should succeed and deassert full
        read_word();
        check_dout(8'h01);
        check_full_flag(0);
        check_empty_flag(0);

        // Read remaining
        for (int i = 1; i < FIFO_DEPTH; i++) begin
            read_word();
            check_dout(expected_dout);
        end
        check_empty_flag(1);

        $display("test_read_when_full PASSED");
    endtask

    // Test: read pointer wrap-around
    task automatic test_read_pointer_wraparound();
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
        read_word();
        check_dout(8'h55);
        read_word();
        check_dout(8'h66);
        check_empty_flag(1);

        $display("test_read_pointer_wraparound PASSED");
    endtask

    // Test: read after clear
    task automatic test_read_after_clear();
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
        read_word();
        check_dout(8'hCC);
        check_empty_flag(1);

        $display("test_read_after_clear PASSED");
    endtask

    // Test: consecutive reads without writes
    task automatic test_consecutive_reads();
        $display("Running test_consecutive_reads...");
        init();

        // Write three words
        write_word(8'h10);
        write_word(8'h20);
        write_word(8'h30);

        // Read all three consecutively
        read_word();
        check_dout(8'h10);
        read_word();
        check_dout(8'h20);
        read_word();
        check_dout(8'h30);
        check_empty_flag(1);

        $display("test_consecutive_reads PASSED");
    endtask

    // Test: read with re held high for multiple cycles
    task automatic test_read_multiple_cycles();
        $display("Running test_read_multiple_cycles...");
        init();

        // Write two words
        write_word(8'h77);
        write_word(8'h88);

        // Assert re for two cycles - should read two words
        @(negedge clk);
        re = 1;
        @(negedge clk);  // First read
        check_dout(8'h77);
        @(negedge clk);  // Second read
        check_dout(8'h88);
        re = 0;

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

    // Main test sequence
    initial begin
        // Initialize all inputs
        clk = 0;
        rst = 1;
        clr = 0;
        din = 0;
        we = 0;
        re = 0;

        // Apply reset
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        rst = 1;
        @(negedge clk);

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
            @(negedge clk);
            din = test_data[i];
            we = 1;
            re = 0;
            @(negedge clk);
            we = 0;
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
        @(negedge clk);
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

        // Full should still be asserted
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] After write attempt to full FIFO, full should remain 1, got %b", full); end
        end

        // Read one element to make space, then verify data integrity
        @(negedge clk);
        re = 1;
        we = 0;
        @(negedge clk);
        re = 0;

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
            @(negedge clk);
            re = 1;
            we = 0;
            @(negedge clk);
            re = 0;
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
            @(negedge clk);
            din = test_data[i];
            we = 1;
            re = 0;
            @(negedge clk);
            we = 0;
        end
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] After refill, full should be 1, got %b", full); end
        end

        // Read one
        @(negedge clk);
        re = 1;
        we = 0;
        @(negedge clk);
        re = 0;
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] After one read from full, full should be 0, got %b", full); end
        end

        // Write one, should become full again
        @(negedge clk);
        din = test_data[4];
        we = 1;
        re = 0;
        @(negedge clk);
        we = 0;
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] After write to almost-full FIFO, full should be 1, got %b", full); end
        end

        // Test clear operation effect on full flag
        $display("Test: Clear full FIFO and verify full flag deasserts");
        @(negedge clk);
        clr = 1;
        @(negedge clk);
        clr = 0;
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
            @(negedge clk);
            din = test_data[i];
            we = 1;
            re = 0;
            @(negedge clk);
            we = 0;
        end
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] After fill before reset, full should be 1, got %b", full); end
        end

        // Apply reset
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        rst = 1;
        @(negedge clk);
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
            @(negedge clk);
            din = test_data[i];
            we = 1;
            re = 0;
            @(negedge clk);
            we = 0;
        end
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] Before simultaneous op, full should be 1, got %b", full); end
        end

        // Simultaneous read and write
        @(negedge clk);
        din = test_data[5];
        we = 1;
        re = 1;
        @(negedge clk);
        we = 0;
        re = 0;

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
            @(negedge clk);
            re = 1;
            we = 0;
            @(negedge clk);
            re = 0;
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

    // Testbench control
    logic [DW:1] expected_data [0:3];
    logic [1:0]  expected_wp;
    logic [1:0]  expected_rp;
    logic        expected_gb;
    logic        expected_empty;
    logic        expected_full;
    int          write_count;
    int          read_count;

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

    // Task to apply reset
    task automatic apply_reset();
        rst = 1'b0;
        clr = 1'b0;
        we  = 1'b0;
        re  = 1'b0;
        din = '0;
        @(posedge clk);
        rst = 1'b1;
        @(posedge clk);
        // Initialize expected state after reset
        expected_wp    = 2'b00;
        expected_rp    = 2'b00;
        expected_gb    = 1'b0;
        expected_empty = 1'b1;
        expected_full  = 1'b0;
        write_count    = 0;
        read_count     = 0;
    endtask

    // Task to apply clear
    task automatic apply_clear();
        clr = 1'b1;
        @(posedge clk);
        clr = 1'b0;
        @(posedge clk);
        // Initialize expected state after clear
        expected_wp    = 2'b00;
        expected_rp    = 2'b00;
        expected_gb    = 1'b0;
        expected_empty = 1'b1;
        expected_full  = 1'b0;
        write_count    = 0;
        read_count     = 0;
    endtask

    // Task to perform a write operation
    task automatic do_write(input logic [DW:1] data);
        // Wait for clock edge, then apply write
        @(posedge clk);
        din = data;
        we  = 1'b1;
        re  = 1'b0;
        @(posedge clk);
        we  = 1'b0;
        // Update expected state
        expected_data[expected_wp] = data;
        expected_wp = expected_wp + 2'b01;
        write_count = write_count + 1;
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
        // Wait for clock edge, then apply read
        @(posedge clk);
        re  = 1'b1;
        we  = 1'b0;
        @(posedge clk);
        re  = 1'b0;
        // Update expected state
        expected_rp = expected_rp + 2'b01;
        read_count  = read_count + 1;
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
        @(posedge clk);
        #1; // Small delay to allow outputs to settle
        if (empty !== expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Empty flag mismatch. Expected %b, got %b at time %t",
                   expected_empty, empty, $time); end
        end
    endtask

    // Task to check full flag
    task automatic check_full();
        @(posedge clk);
        #1;
        if (full !== expected_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Full flag mismatch. Expected %b, got %b at time %t",
                   expected_full, full, $time); end
        end
    endtask

    // Task to check data output
    task automatic check_data();
        @(posedge clk);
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
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should be empty after reset"); end
        end

        // Write one element, then read it back to become empty
        $display("Test: fifo_is_empty - Write then read to empty");
        do_write(8'hAA);
        check_empty(); // Should not be empty
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should not be empty after write"); end
        end
        do_read();
        check_empty(); // Should be empty now
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should be empty after reading last element"); end
        end

        // Fill FIFO completely, then read all to empty
        $display("Test: fifo_is_empty - Fill then drain to empty");
        do_write(8'h11);
        do_write(8'h22);
        do_write(8'h33);
        do_write(8'h44);
        check_empty(); // Should not be empty
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should not be empty when full"); end
        end
        do_read();
        do_read();
        do_read();
        do_read();
        check_empty(); // Should be empty
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should be empty after draining all elements"); end
        end

        // ============================================
        // Scenario: fifo_empty_with_read_attempt
        // Verify behavior when reading from empty FIFO
        // ============================================
        $display("Test: fifo_empty_with_read_attempt - Read from empty FIFO");
        apply_reset();
        check_empty();
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should be empty after reset for read attempt test"); end
        end

        // Attempt read while empty
        @(posedge clk);
        re = 1'b1;
        we = 1'b0;
        @(posedge clk);
        re = 1'b0;
        // After read attempt, FIFO should still be empty
        // Expected state: wp=0, rp=0, gb=0 (unchanged because read should be ignored when empty)
        // According to spec, read is enabled only when not empty.
        // If read is attempted while empty, pointers should not change.
        expected_wp    = 2'b00;
        expected_rp    = 2'b00;
        expected_gb    = 1'b0;
        expected_empty = 1'b1;
        expected_full  = 1'b0;
        check_empty();
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should remain empty after read attempt on empty FIFO"); end
        end

        // Write one element, read it, then attempt extra read
        $display("Test: fifo_empty_with_read_attempt - Extra read after draining");
        do_write(8'h55);
        do_read();
        check_empty();
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should be empty after reading last element"); end
        end
        // Attempt extra read
        @(posedge clk);
        re = 1'b1;
        we = 1'b0;
        @(posedge clk);
        re = 1'b0;
        // Should remain empty
        expected_wp    = 2'b01;
        expected_rp    = 2'b01;
        expected_gb    = 1'b0;
        expected_empty = 1'b1;
        expected_full  = 1'b0;
        check_empty();
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should remain empty after extra read attempt"); end
        end

        // ============================================
        // Additional corner case: clear operation
        // ============================================
        $display("Test: Clear operation and empty flag");
        apply_reset();
        do_write(8'hAA);
        do_write(8'hBB);
        check_empty();
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should not be empty after writes"); end
        end
        apply_clear();
        check_empty();
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should be empty after clear"); end
        end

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
        // Now wp=0, rp=2, gb=1 (full was true, but after reads gb should be 0? Let's trace)
        // After 4 writes: wp=0, rp=0, gb=1, full=1, empty=0
        // After 1st read: wp=0, rp=1, gb=0, full=0, empty=0
        // After 2nd read: wp=0, rp=2, gb=0, full=0, empty=0
        check_empty();
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should not be empty after partial drain"); end
        end
        do_write(8'h05);
        do_write(8'h06);
        // Now wp=2, rp=2, gb=1, full=1, empty=0
        check_empty();
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should not be empty when full after wrap"); end
        end
        do_read();
        do_read();
        do_read();
        do_read();
        // After 4 reads: wp=2, rp=2, gb=0, full=0, empty=1
        check_empty();
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] FIFO should be empty after draining wrapped data"); end
        end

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
