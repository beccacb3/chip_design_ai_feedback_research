`timescale 1ns/1ps

module tb_REQ_WRITE_OPERATION;
    parameter DW = 8;
    
    // DUT signals
    logic clk, rst, clr, we, re;
    logic [DW-1:0] din;
    logic [DW-1:0] dout;
    logic full, empty;
    
    // Expected FIFO state
    logic [DW-1:0] expected_mem [0:3];
    integer wp_expected, rp_expected;
    logic gb_expected;
    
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
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to reset DUT and expected state
    task reset_dut();
        rst = 0;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;
        @(negedge clk);
        rst = 1;
        @(negedge clk);
        
        // Initialize expected state
        wp_expected = 0;
        rp_expected = 0;
        gb_expected = 0;
        for (int i = 0; i < 4; i++) expected_mem[i] = 0;
    endtask
    
    // Task to clear DUT and expected state
    task clear_dut();
        clr = 1;
        @(negedge clk);
        clr = 0;
        @(negedge clk);
        
        // Update expected state
        wp_expected = 0;
        rp_expected = 0;
        gb_expected = 0;
        for (int i = 0; i < 4; i++) expected_mem[i] = 0;
    endtask
    
    // Task to perform write operation
    task write_data(input [DW-1:0] data);
        @(negedge clk);
        we = 1;
        din = data;
        @(negedge clk);
        we = 0;
        din = 0;
        
        // Update expected state if write was accepted
        if (!full) begin
            expected_mem[wp_expected] = data;
            wp_expected = (wp_expected + 1) % 4;
            if (wp_expected == rp_expected) gb_expected = 1;
        end
    endtask
    
    // Task to perform read operation
    task read_data();
        @(negedge clk);
        re = 1;
        @(negedge clk);
        re = 0;
        
        // Update expected state if read was accepted
        if (!empty) begin
            rp_expected = (rp_expected + 1) % 4;
            if (wp_expected == rp_expected) gb_expected = 0;
        end
    endtask
    
    // Task to check full flag
    task check_full(input logic expected_full);
        if (full !== expected_full) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Full flag mismatch: expected %0b, got %0b", 
                   expected_full, full);
        end
    endtask
    
    // Task to check empty flag
    task check_empty(input logic expected_empty);
        if (empty !== expected_empty) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Empty flag mismatch: expected %0b, got %0b", 
                   expected_empty, empty);
        end
    endtask
    
    // Task to verify FIFO contents by reading all entries
    task verify_fifo_contents();
        integer i;
        integer num_entries;
        logic [DW-1:0] read_data;
        
        // Calculate number of entries in FIFO
        if (wp_expected >= rp_expected)
            num_entries = wp_expected - rp_expected;
        else
            num_entries = 4 - rp_expected + wp_expected;
        
        // Read and verify each entry
        for (i = 0; i < num_entries; i++) begin
            @(negedge clk);
            re = 1;
            @(negedge clk);
            re = 0;
            read_data = dout;
            
            if (read_data !== expected_mem[rp_expected]) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Data mismatch at slot %0d: expected %0h, got %0h", 
                       rp_expected, expected_mem[rp_expected], read_data);
            end
            
            // Update expected read pointer
            rp_expected = (rp_expected + 1) % 4;
            if (wp_expected == rp_expected) gb_expected = 0;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 0;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: write_when_empty
        $display("Test: write_when_empty");
        check_empty(1'b1);
        check_full(1'b0);
        
        // Write first data
        write_data(8'hA5);
        check_empty(1'b0);
        check_full(1'b0);
        
        // Verify data was written correctly
        verify_fifo_contents();
        check_empty(1'b1);
        
        // Test 2: write_to_first_slot
        $display("Test: write_to_first_slot");
        write_data(8'h3C);
        verify_fifo_contents();
        check_empty(1'b1);
        
        // Test 3: write_when_not_full
        $display("Test: write_when_not_full");
        // Fill FIFO with 3 entries
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        check_full(1'b0);
        check_empty(1'b0);
        
        // Verify all writes
        verify_fifo_contents();
        check_empty(1'b1);
        
        // Test 4: write_to_last_slot
        $display("Test: write_to_last_slot");
        // Fill FIFO completely
        write_data(8'hAA);
        write_data(8'hBB);
        write_data(8'hCC);
        write_data(8'hDD);
        check_full(1'b1);
        check_empty(1'b0);
        
        // Verify last slot write
        verify_fifo_contents();
        check_empty(1'b1);
        
        // Test 5: Write pointer wrap-around
        $display("Test: write_pointer_wraparound");
        // Fill FIFO
        write_data(8'h01);
        write_data(8'h02);
        write_data(8'h03);
        write_data(8'h04);
        check_full(1'b1);
        
        // Read one entry to make space
        read_data();
        check_full(1'b0);
        
        // Write new data - should go to slot 0 (wrapped)
        write_data(8'h05);
        check_full(1'b1);
        
        // Verify wrap-around write
        verify_fifo_contents();
        check_empty(1'b1);
        
        // Test 6: Write when full should not write
        $display("Test: write_when_full");
        // Fill FIFO
        write_data(8'hF1);
        write_data(8'hF2);
        write_data(8'hF3);
        write_data(8'hF4);
        check_full(1'b1);
        
        // Attempt write when full
        @(negedge clk);
        we = 1;
        din = 8'hFF;
        @(negedge clk);
        we = 0;
        din = 0;
        
        // Verify data was not written
        check_full(1'b1);
        verify_fifo_contents();
        check_empty(1'b1);
        
        // Test 7: Clear operation
        $display("Test: clear_operation");
        clear_dut();
        check_empty(1'b1);
        check_full(1'b0);
        
        // Test 8: Write after clear
        $display("Test: write_after_clear");
        write_data(8'h77);
        check_empty(1'b0);
        verify_fifo_contents();
        check_empty(1'b1);
        
        // Test 9: Multiple writes with different data widths
        $display("Test: multiple_writes");
        write_data(8'h00);
        write_data(8'hFF);
        write_data(8'h55);
        write_data(8'hAA);
        check_full(1'b1);
        
        verify_fifo_contents();
        check_empty(1'b1);
        
        // Test 10: Write and read interleaved
        $display("Test: write_read_interleaved");
        write_data(8'h10);
        read_data();
        check_empty(1'b1);
        
        write_data(8'h20);
        write_data(8'h30);
        read_data();
        verify_fifo_contents();
        check_empty(1'b1);
        
        // Final reset
        reset_dut();
        check_empty(1'b1);
        check_full(1'b0);
        
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Testbench timeout");
    end

endmodule
