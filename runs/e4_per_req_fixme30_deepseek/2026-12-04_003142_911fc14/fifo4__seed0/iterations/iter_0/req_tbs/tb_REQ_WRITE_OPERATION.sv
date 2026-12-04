`timescale 1ns/1ps

module tb_REQ_WRITE_OPERATION;
    parameter DW = 8;
    
    // DUT signals
    logic clk, rst, clr, we, re;
    logic [DW-1:0] din;
    logic [DW-1:0] dout;
    logic full, empty;
    
    // Testbench control
    integer errors = 0;
    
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
    
    // Task to reset DUT
    task reset_dut();
        rst = 0;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;
        @(negedge clk);
        rst = 1;
        @(negedge clk);
    endtask
    
    // Task to clear DUT
    task clear_dut();
        clr = 1;
        @(negedge clk);
        clr = 0;
        @(negedge clk);
    endtask
    
    // Task to perform write operation
    task write_data(input [DW-1:0] data);
        @(negedge clk);
        we = 1;
        din = data;
        @(negedge clk);
        we = 0;
        din = 0;
    endtask
    
    // Task to perform read operation
    task read_data();
        @(negedge clk);
        re = 1;
        @(negedge clk);
        re = 0;
    endtask
    
    // Task to check write operation
    task check_write(input [DW-1:0] expected_data, input integer slot);
        // Read back the data to verify
        @(negedge clk);
        re = 1;
        @(negedge clk);
        re = 0;
        
        if (dout !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Data mismatch at slot %0d: expected %0h, got %0h", 
                   slot, expected_data, dout);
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
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 0;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;
        
        // Wait for reset
        @(negedge clk);
        rst = 1;
        @(negedge clk);
        
        // Test 1: write_when_empty
        $display("Test: write_when_empty");
        check_empty(1'b1);
        check_full(1'b0);
        
        // Write first data
        write_data(8'hA5);
        check_empty(1'b0);
        check_full(1'b0);
        
        // Verify data was written to first slot
        check_write(8'hA5, 0);
        check_empty(1'b1);
        
        // Test 2: write_to_first_slot
        $display("Test: write_to_first_slot");
        write_data(8'h3C);
        check_write(8'h3C, 0);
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
        check_write(8'h11, 0);
        check_write(8'h22, 1);
        check_write(8'h33, 2);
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
        check_write(8'hAA, 0);
        check_write(8'hBB, 1);
        check_write(8'hCC, 2);
        check_write(8'hDD, 3);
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
        check_write(8'h02, 1);
        check_write(8'h03, 2);
        check_write(8'h04, 3);
        check_write(8'h05, 0);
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
        check_write(8'hF1, 0);
        check_write(8'hF2, 1);
        check_write(8'hF3, 2);
        check_write(8'hF4, 3);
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
        check_write(8'h77, 0);
        check_empty(1'b1);
        
        // Test 9: Multiple writes with different data widths
        $display("Test: multiple_writes");
        write_data(8'h00);
        write_data(8'hFF);
        write_data(8'h55);
        write_data(8'hAA);
        check_full(1'b1);
        
        check_write(8'h00, 0);
        check_write(8'hFF, 1);
        check_write(8'h55, 2);
        check_write(8'hAA, 3);
        check_empty(1'b1);
        
        // Test 10: Write and read interleaved
        $display("Test: write_read_interleaved");
        write_data(8'h10);
        read_data();
        check_empty(1'b1);
        
        write_data(8'h20);
        write_data(8'h30);
        read_data();
        check_write(8'h30, 0);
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
