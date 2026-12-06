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
        // Hold reset for two full clock cycles to ensure it is sampled
        @(posedge clk);
        @(posedge clk);
        // De-assert reset
        rst = 1'b1;
        // Wait for non-blocking assignments to settle
        @(posedge clk);
        @(negedge clk);
    endtask
    
    // Task to check reset state using only observable outputs
    task check_reset_state(string req_id);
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
        @(posedge clk);
        clr = 1'b0;
        @(posedge clk);
        @(negedge clk);
    endtask
    
    // Task to check clear state using only observable outputs
    task check_clear_state(string req_id);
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
        // Capture expected read data before read operation
        if (!(expected_wp == expected_rp && expected_gb == 1'b0)) begin
            expected_dout = expected_mem[expected_rp];
        end else begin
            expected_dout = {dw{1'bx}};
        end
        we = 1'b0;
        re = 1'b1;
        @(negedge clk);
        re = 1'b0;
        @(posedge clk);
        @(negedge clk);
        // Update expected state
        if (!(expected_wp == expected_rp && expected_gb == 1'b0)) begin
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
    
    // Task to verify FIFO behavior by writing then reading back
    task verify_write_read(input [dw:1] data, string req_id);
        do_write(data);
        do_read();
        check_dout(req_id, data);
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
        
        // Wait for two clock edges with reset asserted to ensure DUT samples it
        @(posedge clk);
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
        // Verify FIFO is functional after reset by writing and reading
        verify_write_read(8'hA5, "REQ_ASYNC_RESET");
        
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
        @(posedge clk);
        rst = 1'b1;
        we = 1'b0;
        @(posedge clk);
        @(negedge clk);
        init_expected_state();
        check_reset_state("REQ_ASYNC_RESET");
        // Verify FIFO is functional after reset
        verify_write_read(8'h5A, "REQ_ASYNC_RESET");
        
        // Test: reset_asserted_with_re
        $display("Test %0d: [REQ_ASYNC_RESET] reset_asserted_with_re", test_num++);
        // First write some data
        do_write(8'h11);
        do_write(8'h22);
        // Now apply reset while re is asserted
        rst = 1'b0;
        re = 1'b1;
        @(posedge clk);
        @(posedge clk);
        rst = 1'b1;
        re = 1'b0;
        @(posedge clk);
        @(negedge clk);
        init_expected_state();
        check_reset_state("REQ_ASYNC_RESET");
        // Verify FIFO is functional after reset
        verify_write_read(8'h3C, "REQ_ASYNC_RESET");
        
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
        // Verify FIFO is functional after clear
        verify_write_read(8'h6B, "REQ_CLEAR_OPERATION");
        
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
        @(posedge clk);
        clr = 1'b0;
        we = 1'b0;
        @(posedge clk);
        @(negedge clk);
        init_expected_state();
        check_clear_state("REQ_CLEAR_OPERATION");
        // Verify FIFO is functional after clear
        verify_write_read(8'h7D, "REQ_CLEAR_OPERATION");
        
        // Test: clear_asserted_with_re
        $display("Test %0d: [REQ_CLEAR_OPERATION] clear_asserted_with_re", test_num++);
        // First write some data
        do_write(8'h99);
        do_write(8'hAA);
        // Now apply clear while re is asserted
        clr = 1'b1;
        re = 1'b1;
        @(posedge clk);
        @(posedge clk);
        clr = 1'b0;
        re = 1'b0;
        @(posedge clk);
        @(negedge clk);
        init_expected_state();
        check_clear_state("REQ_CLEAR_OPERATION");
        // Verify FIFO is functional after clear
        verify_write_read(8'hE1, "REQ_CLEAR_OPERATION");
        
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
        // Verify data was written by reading back
        do_read();
        check_dout("REQ_WRITE_OPERATION", 8'h01);
        
        // Test: write_to_first_slot
        $display("Test %0d: [REQ_WRITE_OPERATION] write_to_first_slot", test_num++);
        apply_reset();
        init_expected_state();
        do_write(8'hDE);
        do_read();
        check_dout("REQ_WRITE_OPERATION", 8'hDE);
        
        // Test: write_to_last_slot
        $display("Test %0d: [REQ_WRITE_OPERATION] write_to_last_slot", test_num++);
        apply_reset();
        init_expected_state();
        do_write(8'h01);
        do_write(8'h02);
        do_write(8'h03);
        do_write(8'h04);
        // Read all back to verify all slots written correctly
        do_read();
        check_dout("REQ_WRITE_OPERATION", 8'h01);
        do_read();
        check_dout("REQ_WRITE_OPERATION", 8'h02);
        do_read();
        check_dout("REQ_WRITE_OPERATION", 8'h03);
        do_read();
        check_dout("REQ_WRITE_OPERATION", 8'h04);
        
        // Test: write_when_not_full
        $display("Test %0d: [REQ_WRITE_OPERATION] write_when_not_full", test_num++);
        apply_reset();
        init_expected_state();
        do_write(8'h10);
        do_write(8'h20);
        check_full_flag("REQ_WRITE_OPERATION", 1'b0);
        do_read();
        check_dout("REQ_WRITE_OPERATION", 8'h10);
        do_read();
        check_dout("REQ_WRITE_OPERATION", 8'h20);
        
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
        
        // Test: read_from_first_slot
        $display("Test %0d: [REQ_READ_OPERATION] read_from_first_slot", test_num++);
        apply_reset();
        init_expected_state();
        do_write(8'hCD);
        do_read();
        check_dout("REQ_READ_OPERATION", 8'hCD);
        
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
        // State should not change - full flag should remain asserted
        check_full_flag("REQ_FULL_FLAG", 1'b1);
        // Verify memory not corrupted by reading back all entries
        do_read();
        check_dout("REQ_FULL_FLAG", 8'hA1);
        do_read();
        check_dout("REQ_FULL_FLAG", 8'hB2);
        do_read();
        check_dout("REQ_FULL_FLAG", 8'hC3);
        do_read();
        check_dout("REQ_FULL_FLAG", 8'hD4);
        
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
        // State should not change - empty flag should remain asserted
        check_empty_flag("REQ_EMPTY_FLAG", 1'b1);
        
        // ============================================
        // [REQ_GRAY_BIT_MANAGEMENT] Tests
        // ============================================
        
        // Test: gray_bit_cleared_on_reset
        $display("Test %0d: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_reset", test_num++);
        apply_reset();
        init_expected_state();
        // Fill FIFO to set gray bit (full condition)
        do_write(8'h01);
        do_write(8'h02);
        do_write(8'h03);
        do_write(8'h04);
        check_full_flag("REQ_GRAY_BIT_MANAGEMENT", 1'b1);
        // Apply reset
        apply_reset();
        init_expected_state();
        // After reset, FIFO should be empty (gb cleared)
        check_empty_flag("REQ_GRAY_BIT_MANAGEMENT", 1'b1);
        check_full_flag("REQ_GRAY_BIT_MANAGEMENT", 1'b0);
        
        // Test: gray_bit_cleared_on_clear
        $display("Test %0d: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_clear", test_num++);
        apply_reset();
        init_expected_state();
        // Fill FIFO to set gray bit (full condition)
        do_write(8'h11);
        do_write(8'h22);
        do_write(8'h33);
        do_write(8'h44);
        check_full_flag("REQ_GRAY_BIT_MANAGEMENT", 1'b1);
        // Apply clear
        apply_clear();
        init_expected_state();
        // After clear, FIFO should be empty (gb cleared)
        check_empty_flag("REQ_GRAY_BIT_MANAGEMENT", 1'b1);
        check_full_flag("REQ_GRAY_BIT_MANAGEMENT", 1'b0);
        
        // Test: gray_bit_cleared_on_read
        $display("Test %0d: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_read", test_num++);
        apply_reset();
        init_expected_state();
        // Fill FIFO to set gray bit (full condition)
        do_write(8'hAA);
        do_write(8'hBB);
        do_write(8'hCC);
        do_write(8'hDD);
        check_full_flag("REQ_GRAY_BIT_MANAGEMENT", 1'b1);
        // Read to clear gray bit (transition from full to not full)
        do_read();
        check_dout("REQ_GRAY_BIT_MANAGEMENT", 8'hAA);
        check_full_flag("REQ_GRAY_BIT_MANAGEMENT", 1'b0);
        // Read remaining entries to reach empty
        do_read();
        check_dout("REQ_GRAY_BIT_MANAGEMENT", 8'hBB);
        do_read();
        check_dout("REQ_GRAY_BIT_MANAGEMENT", 8'hCC);
        do_read();
        check_dout("REQ_GRAY_BIT_MANAGEMENT", 8'hDD);
        check_empty_flag("REQ_GRAY_BIT_MANAGEMENT", 1'b1);
        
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
        // Read back all to verify wrap-around writes
        do_read();
        check_dout("WRAP_AROUND", 8'h03);
        do_read();
        check_dout("WRAP_AROUND", 8'h04);
        do_read();
        check_dout("WRAP_AROUND", 8'h05);
        do_read();
        check_dout("WRAP_AROUND", 8'h06);
        check_empty_flag("WRAP_AROUND", 1'b1);
        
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
        // Now read pointer should be back to 0, write another and read
        do_write(8'hB1);
        do_read();
        check_dout("WRAP_AROUND_READ", 8'hB1);
        check_empty_flag("WRAP_AROUND_READ", 1'b1);
        
        // Test: Simultaneous read and write (read before write behavior)
        $display("Test %0d: Simultaneous read and write", test_num++);
        apply_reset();
        init_expected_state();
        do_write(8'hC1);
        do_write(8'hC2);
        // Capture expected read data before simultaneous operation
        expected_dout = expected_mem[expected_rp];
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
        // Verify remaining data
        do_read();
        check_dout("SIMULTANEOUS", 8'hC3);
        check_empty_flag("SIMULTANEOUS", 1'b1);
        
        // Test: Continuous write-read cycles
        $display("Test %0d: Continuous write-read cycles", test_num++);
        apply_reset();
        init_expected_state();
        for (i = 0; i < 10; i++) begin
            verify_write_read(8'(i), "CONTINUOUS");
        end
        check_empty_flag("CONTINUOUS", 1'b1);
        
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
        check_dout("FILL_EMPTY_FILL", 8'h10);
        do_read();
        check_dout("FILL_EMPTY_FILL", 8'h20);
        do_read();
        check_dout("FILL_EMPTY_FILL", 8'h30);
        do_read();
        check_dout("FILL_EMPTY_FILL", 8'h40);
        check_empty_flag("FILL_EMPTY_FILL", 1'b1);
        // Fill again
        do_write(8'h50);
        do_write(8'h60);
        do_write(8'h70);
        do_write(8'h80);
        check_full_flag("FILL_EMPTY_FILL", 1'b1);
        // Verify second fill data
        do_read();
        check_dout("FILL_EMPTY_FILL", 8'h50);
        do_read();
        check_dout("FILL_EMPTY_FILL", 8'h60);
        do_read();
        check_dout("FILL_EMPTY_FILL", 8'h70);
        do_read();
        check_dout("FILL_EMPTY_FILL", 8'h80);
        check_empty_flag("FILL_EMPTY_FILL", 1'b1);
        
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
