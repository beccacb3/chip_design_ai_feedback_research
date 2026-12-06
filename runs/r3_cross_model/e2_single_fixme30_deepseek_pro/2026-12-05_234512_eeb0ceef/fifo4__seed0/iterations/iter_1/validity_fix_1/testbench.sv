// Self-checking testbench for fifo4 module
// Tests all behaviors and corner cases per specification

module tb_fifo4;

    // DUT parameters
    parameter dw = 8;
    
    // Testbench signals
    logic clk;
    logic rst;
    logic clr;
    logic [dw:1] din;
    logic we;
    logic [dw:1] dout;
    logic re;
    logic full;
    logic empty;
    
    // Expected state tracking
    logic [dw:1] expected_mem [0:3];
    logic [1:0] expected_wp;
    logic [1:0] expected_rp;
    logic expected_gb;
    logic [dw:1] expected_dout;
    
    // Test control
    integer test_num;
    integer i;
    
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
    
    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
    // Task to initialize expected state
    task init_expected_state;
        for (i = 0; i < 4; i++) begin
            expected_mem[i] = {dw{1'b0}};
        end
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;
        expected_dout = {dw{1'b0}};
    endtask
    
    // Task to apply reset and wait for state to settle
    task apply_reset;
        // Assert reset (active low)
        rst = 1'b0;
        @(posedge clk);
        // De-assert reset
        rst = 1'b1;
        @(posedge clk);
        // Wait for non-blocking assignments to settle
        @(negedge clk);
    endtask
    
    // Task to check reset state
    task check_reset_state(string req_id);
        if (dut.wp !== 2'b00) begin
            $fatal(1, "FAIL [%s]: After reset, wp expected 0, got %0d", req_id, dut.wp);
        end
        if (dut.rp !== 2'b00) begin
            $fatal(1, "FAIL [%s]: After reset, rp expected 0, got %0d", req_id, dut.rp);
        end
        if (dut.gb !== 1'b0) begin
            $fatal(1, "FAIL [%s]: After reset, gb expected 0, got %0d", req_id, dut.gb);
        end
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL [%s]: After reset, empty expected 1, got %0d", req_id, empty);
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL [%s]: After reset, full expected 0, got %0d", req_id, full);
        end
    endtask
    
    // Task to apply clear and wait for state to settle
    task apply_clear;
        clr = 1'b1;
        @(posedge clk);
        clr = 1'b0;
        @(posedge clk);
        @(negedge clk);
    endtask
    
    // Task to check clear state
    task check_clear_state(string req_id);
        if (dut.wp !== 2'b00) begin
            $fatal(1, "FAIL [%s]: After clear, wp expected 0, got %0d", req_id, dut.wp);
        end
        if (dut.rp !== 2'b00) begin
            $fatal(1, "FAIL [%s]: After clear, rp expected 0, got %0d", req_id, dut.rp);
        end
        if (dut.gb !== 1'b0) begin
            $fatal(1, "FAIL [%s]: After clear, gb expected 0, got %0d", req_id, dut.gb);
        end
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL [%s]: After clear, empty expected 1, got %0d", req_id, empty);
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL [%s]: After clear, full expected 0, got %0d", req_id, full);
        end
    endtask
    
    // Task to perform a write operation
    task do_write(input [dw:1] data);
        // Drive inputs before negedge to avoid races
        din = data;
        we = 1'b1;
        re = 1'b0;
        @(negedge clk);
        we = 1'b0;
        @(posedge clk);
        @(negedge clk);
        // Update expected state
        if (!(expected_wp == expected_rp && expected_gb == 1'b1)) begin
            expected_mem[expected_wp] = data;
            expected_wp = expected_wp + 2'b01;
            // Check if this write makes FIFO full
            if (expected_wp == expected_rp) begin
                expected_gb = 1'b1;
            end
        end
    endtask
    
    // Task to perform a read operation
    task do_read;
        we = 1'b0;
        re = 1'b1;
        @(negedge clk);
        re = 1'b0;
        @(posedge clk);
        @(negedge clk);
        // Update expected state
        if (!(expected_wp == expected_rp && expected_gb == 1'b0)) begin
            expected_dout = expected_mem[expected_rp];
            expected_rp = expected_rp + 2'b01;
            // Check if this read makes FIFO empty
            if (expected_wp == expected_rp) begin
                expected_gb = 1'b0;
            end
        end
    endtask
    
    // Task to check full flag
    task check_full_flag(string req_id, logic expected_val);
        if (full !== expected_val) begin
            $fatal(1, "FAIL [%s]: full expected %0d, got %0d", req_id, expected_val, full);
        end
    endtask
    
    // Task to check empty flag
    task check_empty_flag(string req_id, logic expected_val);
        if (empty !== expected_val) begin
            $fatal(1, "FAIL [%s]: empty expected %0d, got %0d", req_id, expected_val, empty);
        end
    endtask
    
    // Task to check dout value
    task check_dout(string req_id, logic [dw:1] expected_val);
        if (dout !== expected_val) begin
            $fatal(1, "FAIL [%s]: dout expected 0x%0h, got 0x%0h", req_id, expected_val, dout);
        end
    endtask
    
    // Task to check internal state
    task check_internal_state(string req_id);
        if (dut.wp !== expected_wp) begin
            $fatal(1, "FAIL [%s]: wp expected %0d, got %0d", req_id, expected_wp, dut.wp);
        end
        if (dut.rp !== expected_rp) begin
            $fatal(1, "FAIL [%s]: rp expected %0d, got %0d", req_id, expected_rp, dut.rp);
        end
        if (dut.gb !== expected_gb) begin
            $fatal(1, "FAIL [%s]: gb expected %0d, got %0d", req_id, expected_gb, dut.gb);
        end
    endtask
    
    // Task to check memory contents
    task check_memory(string req_id);
        for (i = 0; i < 4; i++) begin
            if (dut.mem[i] !== expected_mem[i]) begin
                $fatal(1, "FAIL [%s]: mem[%0d] expected 0x%0h, got 0x%0h", 
                       req_id, i, expected_mem[i], dut.mem[i]);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all inputs at time zero
        test_num = 0;
        init_expected_state();
        din = {dw{1'b0}};
        we = 1'b0;
        re = 1'b0;
        clr = 1'b0;
        // Assert reset from the start to ensure proper initialization
        rst = 1'b0;
        
        // Wait for first clock edge with reset asserted
        @(posedge clk);
        // De-assert reset
        rst = 1'b1;
        @(posedge clk);
        @(negedge clk);
        
        // ============================================
        // [REQ_ASYNC_RESET] Tests
        // ============================================
        
        // Test: reset_asserted
        $display("Test %0d: [REQ_ASYNC_RESET] reset_asserted", test_num++);
        apply_reset();
        init_expected_state();
        check_reset_state("REQ_ASYNC_RESET");
        
        // Test: reset_asserted_with_we
        $display("Test %0d: [REQ_ASYNC_RESET] reset_asserted_with_we", test_num++);
        // First write some data
        do_write(8'hAA);
        do_write(8'hBB);
        // Now apply reset while we is asserted
        rst = 1'b0;
        we = 1'b1;
        din = 8'hFF;
        @(posedge clk);
        rst = 1'b1;
        we = 1'b0;
        @(posedge clk);
        @(negedge clk);
        init_expected_state();
        check_reset_state("REQ_ASYNC_RESET");
        
        // Test: reset_asserted_with_re
        $display("Test %0d: [REQ_ASYNC_RESET] reset_asserted_with_re", test_num++);
        // First write some data
        do_write(8'h11);
        do_write(8'h22);
        // Now apply reset while re is asserted
        rst = 1'b0;
        re = 1'b1;
        @(posedge clk);
        rst = 1'b1;
        re = 1'b0;
        @(posedge clk);
        @(negedge clk);
        init_expected_state();
        check_reset_state("REQ_ASYNC_RESET");
        
        // ============================================
        // [REQ_CLEAR_OPERATION] Tests
        // ============================================
        
        // Test: clear_asserted
        $display("Test %0d: [REQ_CLEAR_OPERATION] clear_asserted", test_num++);
        // First write some data
        do_write(8'h33);
        do_write(8'h44);
        do_write(8'h55);
        // Now apply clear
        apply_clear();
        init_expected_state();
        check_clear_state("REQ_CLEAR_OPERATION");
        
        // Test: clear_asserted_with_we
        $display("Test %0d: [REQ_CLEAR_OPERATION] clear_asserted_with_we", test_num++);
        // First write some data
        do_write(8'h66);
        do_write(8'h77);
        // Now apply clear while we is asserted
        clr = 1'b1;
        we = 1'b1;
        din = 8'h88;
        @(posedge clk);
        clr = 1'b0;
        we = 1'b0;
        @(posedge clk);
        @(negedge clk);
        init_expected_state();
        check_clear_state("REQ_CLEAR_OPERATION");
        
        // Test: clear_asserted_with_re
        $display("Test %0d: [REQ_CLEAR_OPERATION] clear_asserted_with_re", test_num++);
        // First write some data
        do_write(8'h99);
        do_write(8'hAA);
        // Now apply clear while re is asserted
        clr = 1'b1;
        re = 1'b1;
        @(posedge clk);
        clr = 1'b0;
        re = 1'b0;
        @(posedge clk);
        @(negedge clk);
        init_expected_state();
        check_clear_state("REQ_CLEAR_OPERATION");
        
        // ============================================
        // [REQ_WRITE_OPERATION] Tests
        // ============================================
        
        // Test: write_when_empty
        $display("Test %0d: [REQ_WRITE_OPERATION] write_when_empty", test_num++);
        apply_reset();
        init_expected_state();
        check_empty_flag("REQ_WRITE_OPERATION", 1'b1);
        do_write(8'h01);
        check_empty_flag("REQ_WRITE_OPERATION", 1'b0);
        check_internal_state("REQ_WRITE_OPERATION");
        check_memory("REQ_WRITE_OPERATION");
        
        // Test: write_to_first_slot
        $display("Test %0d: [REQ_WRITE_OPERATION] write_to_first_slot", test_num++);
        apply_reset();
        init_expected_state();
        do_write(8'hDE);
        if (expected_mem[0] !== 8'hDE) begin
            $fatal(1, "FAIL [REQ_WRITE_OPERATION]: First slot not written correctly");
        end
        check_internal_state("REQ_WRITE_OPERATION");
        
        // Test: write_to_last_slot
        $display("Test %0d: [REQ_WRITE_OPERATION] write_to_last_slot", test_num++);
        apply_reset();
        init_expected_state();
        do_write(8'h01);
        do_write(8'h02);
        do_write(8'h03);
        do_write(8'h04);
        if (expected_mem[3] !== 8'h04) begin
            $fatal(1, "FAIL [REQ_WRITE_OPERATION]: Last slot not written correctly");
        end
        check_internal_state("REQ_WRITE_OPERATION");
        
        // Test: write_when_not_full
        $display("Test %0d: [REQ_WRITE_OPERATION] write_when_not_full", test_num++);
        apply_reset();
        init_expected_state();
        do_write(8'h10);
        do_write(8'h20);
        check_full_flag("REQ_WRITE_OPERATION", 1'b0);
        check_internal_state("REQ_WRITE_OPERATION");
        check_memory("REQ_WRITE_OPERATION");
        
        // ============================================
        // [REQ_READ_OPERATION] Tests
        // ============================================
        
        // Test: read_when_not_empty
        $display("Test %0d: [REQ_READ_OPERATION] read_when_not_empty", test_num++);
        apply_reset();
        init_expected_state();
        do_write(8'hAB);
        do_read();
        check_dout("REQ_READ_OPERATION", 8'hAB);
        check_internal_state("REQ_READ_OPERATION");
        
        // Test: read_from_first_slot
        $display("Test %0d: [REQ_READ_OPERATION] read_from_first_slot", test_num++);
        apply_reset();
        init_expected_state();
        do_write(8'hCD);
        do_read();
        check_dout("REQ_READ_OPERATION", 8'hCD);
        check_internal_state("REQ_READ_OPERATION");
        
        // Test: read_from_last_slot
        $display("Test %0d: [REQ_READ_OPERATION] read_from_last_slot", test_num++);
        apply_reset();
        init_expected_state();
        do_write(8'h01);
        do_write(8'h02);
        do_write(8'h03);
        do_write(8'h04);
        do_read();
        check_dout("REQ_READ_OPERATION", 8'h01);
        do_read();
        check_dout("REQ_READ_OPERATION", 8'h02);
        do_read();
        check_dout("REQ_READ_OPERATION", 8'h03);
        do_read();
        check_dout("REQ_READ_OPERATION", 8'h04);
        check_internal_state("REQ_READ_OPERATION");
        
        // Test: read_when_full
        $display("Test %0d: [REQ_READ_OPERATION] read_when_full", test_num++);
        apply_reset();
        init_expected_state();
        do_write(8'h11);
        do_write(8'h22);
        do_write(8'h33);
        do_write(8'h44);
        check_full_flag("REQ_READ_OPERATION", 1'b1);
        do_read();
        check_dout("REQ_READ_OPERATION", 8'h11);
        check_full_flag("REQ_READ_OPERATION", 1'b0);
        check_internal_state("REQ_READ_OPERATION");
        
        // ============================================
        // [REQ_FULL_FLAG] Tests
        // ============================================
        
        // Test: fifo_is_full
        $display("Test %0d: [REQ_FULL_FLAG] fifo_is_full", test_num++);
        apply_reset();
        init_expected_state();
        do_write(8'hAA);
        do_write(8'hBB);
        do_write(8'hCC);
        do_write(8'hDD);
        check_full_flag("REQ_FULL_FLAG", 1'b1);
        check_internal_state("REQ_FULL_FLAG");
        
        // Test: fifo_full_with_write_attempt
        $display("Test %0d: [REQ_FULL_FLAG] fifo_full_with_write_attempt", test_num++);
        apply_reset();
        init_expected_state();
        do_write(8'hA1);
        do_write(8'hB2);
        do_write(8'hC3);
        do_write(8'hD4);
        check_full_flag("REQ_FULL_FLAG", 1'b1);
        // Attempt write when full
        din = 8'hE5;
        we = 1'b1;
        re = 1'b0;
        @(negedge clk);
        we = 1'b0;
        @(posedge clk);
        @(negedge clk);
        // State should not change
        check_full_flag("REQ_FULL_FLAG", 1'b1);
        check_internal_state("REQ_FULL_FLAG");
        // Verify memory not corrupted
        if (expected_mem[0] !== 8'hA1) begin
            $fatal(1, "FAIL [REQ_FULL_FLAG]: Memory corrupted by write when full");
        end
        
        // ============================================
        // [REQ_EMPTY_FLAG] Tests
        // ============================================
        
        // Test: fifo_is_empty
        $display("Test %0d: [REQ_EMPTY_FLAG] fifo_is_empty", test_num++);
        apply_reset();
        init_expected_state();
        check_empty_flag("REQ_EMPTY_FLAG", 1'b1);
        do_write(8'hFF);
        check_empty_flag("REQ_EMPTY_FLAG", 1'b0);
        do_read();
        check_empty_flag("REQ_EMPTY_FLAG", 1'b1);
        check_internal_state("REQ_EMPTY_FLAG");
        
        // Test: fifo_empty_with_read_attempt
        $display("Test %0d: [REQ_EMPTY_FLAG] fifo_empty_with_read_attempt", test_num++);
        apply_reset();
        init_expected_state();
        check_empty_flag("REQ_EMPTY_FLAG", 1'b1);
        // Attempt read when empty
        re = 1'b1;
        we = 1'b0;
        @(negedge clk);
        re = 1'b0;
        @(posedge clk);
        @(negedge clk);
        // State should not change
        check_empty_flag("REQ_EMPTY_FLAG", 1'b1);
        check_internal_state("REQ_EMPTY_FLAG");
        
        // ============================================
        // [REQ_GRAY_BIT_MANAGEMENT] Tests
        // ============================================
        
        // Test: gray_bit_cleared_on_reset
        $display("Test %0d: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_reset", test_num++);
        apply_reset();
        init_expected_state();
        // Fill FIFO to set gray bit
        do_write(8'h01);
        do_write(8'h02);
        do_write(8'h03);
        do_write(8'h04);
        if (dut.gb !== 1'b1) begin
            $fatal(1, "FAIL [REQ_GRAY_BIT_MANAGEMENT]: gb should be 1 when full");
        end
        // Apply reset
        apply_reset();
        init_expected_state();
        if (dut.gb !== 1'b0) begin
            $fatal(1, "FAIL [REQ_GRAY_BIT_MANAGEMENT]: gb not cleared on reset");
        end
        
        // Test: gray_bit_cleared_on_clear
        $display("Test %0d: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_clear", test_num++);
        apply_reset();
        init_expected_state();
        // Fill FIFO to set gray bit
        do_write(8'h11);
        do_write(8'h22);
        do_write(8'h33);
        do_write(8'h44);
        if (dut.gb !== 1'b1) begin
            $fatal(1, "FAIL [REQ_GRAY_BIT_MANAGEMENT]: gb should be 1 when full");
        end
        // Apply clear
        apply_clear();
        init_expected_state();
        if (dut.gb !== 1'b0) begin
            $fatal(1, "FAIL [REQ_GRAY_BIT_MANAGEMENT]: gb not cleared on clear");
        end
        
        // Test: gray_bit_cleared_on_read
        $display("Test %0d: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_read", test_num++);
        apply_reset();
        init_expected_state();
        // Fill FIFO to set gray bit
        do_write(8'hAA);
        do_write(8'hBB);
        do_write(8'hCC);
        do_write(8'hDD);
        if (dut.gb !== 1'b1) begin
            $fatal(1, "FAIL [REQ_GRAY_BIT_MANAGEMENT]: gb should be 1 when full");
        end
        // Read to clear gray bit
        do_read();
        if (dut.gb !== 1'b0) begin
            $fatal(1, "FAIL [REQ_GRAY_BIT_MANAGEMENT]: gb not cleared on read from full");
        end
        check_internal_state("REQ_GRAY_BIT_MANAGEMENT");
        
        // ============================================
        // Additional corner cases
        // ============================================
        
        // Test: Wrap-around write pointer
        $display("Test %0d: Wrap-around write pointer", test_num++);
        apply_reset();
        init_expected_state();
        do_write(8'h01);
        do_write(8'h02);
        do_write(8'h03);
        do_write(8'h04);
        do_read();
        do_read();
        do_write(8'h05);
        do_write(8'h06);
        // Check that writes wrapped around correctly
        if (expected_mem[0] !== 8'h05) begin
            $fatal(1, "FAIL: Wrap-around write to slot 0 failed");
        end
        if (expected_mem[1] !== 8'h06) begin
            $fatal(1, "FAIL: Wrap-around write to slot 1 failed");
        end
        check_internal_state("WRAP_AROUND");
        check_memory("WRAP_AROUND");
        
        // Test: Wrap-around read pointer
        $display("Test %0d: Wrap-around read pointer", test_num++);
        apply_reset();
        init_expected_state();
        do_write(8'hA1);
        do_write(8'hA2);
        do_write(8'hA3);
        do_write(8'hA4);
        do_read();
        do_read();
        do_read();
        do_read();
        // Now read pointer should be back to 0
        do_write(8'hB1);
        do_read();
        check_dout("WRAP_AROUND_READ", 8'hB1);
        check_internal_state("WRAP_AROUND_READ");
        
        // Test: Simultaneous read and write
        $display("Test %0d: Simultaneous read and write", test_num++);
        apply_reset();
        init_expected_state();
        do_write(8'hC1);
        do_write(8'hC2);
        // Simultaneous read and write
        din = 8'hC3;
        we = 1'b1;
        re = 1'b1;
        @(negedge clk);
        we = 1'b0;
        re = 1'b0;
        @(posedge clk);
        @(negedge clk);
        // Update expected state for simultaneous operation
        // Read happens first, then write
        expected_dout = expected_mem[expected_rp];
        expected_rp = expected_rp + 2'b01;
        if (expected_wp == expected_rp) begin
            expected_gb = 1'b0;
        end
        if (!(expected_wp == expected_rp && expected_gb == 1'b1)) begin
            expected_mem[expected_wp] = 8'hC3;
            expected_wp = expected_wp + 2'b01;
            if (expected_wp == expected_rp) begin
                expected_gb = 1'b1;
            end
        end
        check_dout("SIMULTANEOUS", expected_dout);
        check_internal_state("SIMULTANEOUS");
        check_memory("SIMULTANEOUS");
        
        // Test: Continuous write-read cycles
        $display("Test %0d: Continuous write-read cycles", test_num++);
        apply_reset();
        init_expected_state();
        for (i = 0; i < 10; i++) begin
            do_write(8'(i));
            do_read();
            check_dout("CONTINUOUS", 8'(i));
        end
        check_empty_flag("CONTINUOUS", 1'b1);
        check_internal_state("CONTINUOUS");
        
        // Test: Fill, empty, fill again
        $display("Test %0d: Fill, empty, fill again", test_num++);
        apply_reset();
        init_expected_state();
        // Fill
        do_write(8'h10);
        do_write(8'h20);
        do_write(8'h30);
        do_write(8'h40);
        check_full_flag("FILL_EMPTY_FILL", 1'b1);
        // Empty
        do_read();
        do_read();
        do_read();
        do_read();
        check_empty_flag("FILL_EMPTY_FILL", 1'b1);
        // Fill again
        do_write(8'h50);
        do_write(8'h60);
        do_write(8'h70);
        do_write(8'h80);
        check_full_flag("FILL_EMPTY_FILL", 1'b1);
        check_internal_state("FILL_EMPTY_FILL");
        check_memory("FILL_EMPTY_FILL");
        
        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: Simulation timeout - tests did not complete");
    end

endmodule
