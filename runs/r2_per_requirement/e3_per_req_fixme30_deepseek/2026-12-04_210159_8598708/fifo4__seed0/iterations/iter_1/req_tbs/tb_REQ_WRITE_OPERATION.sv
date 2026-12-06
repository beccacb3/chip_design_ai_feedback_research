`timescale 1ns/1ps

module tb_REQ_WRITE_OPERATION;
    parameter dw = 8;
    
    // DUT signals
    logic clk, rst, clr, we, re;
    logic [dw:1] din;
    logic [dw:1] dout;
    logic full, empty;
    
    // Testbench control
    int error_count = 0;
    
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
    
    // Task to reset DUT
    task reset_dut();
        rst = 0;
        clr = 0;
        we = 0;
        re = 0;
        din = '0;
        @(posedge clk);
        @(posedge clk);
        rst = 1;
        @(posedge clk);
        @(posedge clk);
    endtask
    
    // Task to clear DUT
    task clear_dut();
        clr = 1;
        @(posedge clk);
        @(posedge clk);
        clr = 0;
        @(posedge clk);
        @(posedge clk);
    endtask
    
    // Task to perform write operation
    task write_data(input [dw:1] data);
        @(negedge clk);
        we = 1;
        din = data;
        @(posedge clk);
        @(negedge clk);
        we = 0;
        din = '0;
        @(posedge clk);
    endtask
    
    // Task to perform read operation
    task read_data();
        @(negedge clk);
        re = 1;
        @(posedge clk);
        @(negedge clk);
        re = 0;
        @(posedge clk);
    endtask
    
    // Task to check write operation
    task check_write(input [dw:1] expected_data, input int slot);
        logic [dw:1] read_data;
        
        // Read the data back
        @(negedge clk);
        re = 1;
        @(posedge clk);
        read_data = dout;
        @(negedge clk);
        re = 0;
        @(posedge clk);
        
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Data mismatch at slot %0d: expected %0h, got %0h", 
                   slot, expected_data, read_data);
        end
    endtask
    
    // Task to check full flag
    task check_full(input logic expected_full);
        @(negedge clk);
        if (full !== expected_full) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Full flag mismatch: expected %0b, got %0b", 
                   expected_full, full);
        end
    endtask
    
    // Task to check empty flag
    task check_empty(input logic expected_empty);
        @(negedge clk);
        if (empty !== expected_empty) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Empty flag mismatch: expected %0b, got %0b", 
                   expected_empty, empty);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 1;
        clr = 0;
        we = 0;
        re = 0;
        din = '0;
        
        // Test 1: write_when_empty
        $display("Test: write_when_empty");
        reset_dut();
        check_empty(1);
        check_full(0);
        
        // Write first data
        write_data(8'hA5);
        check_empty(0);
        check_full(0);
        
        // Verify data was written correctly
        check_write(8'hA5, 0);
        check_empty(1);  // FIFO should be empty after reading
        
        // Test 2: write_to_first_slot
        $display("Test: write_to_first_slot");
        reset_dut();
        
        // Write to first slot
        write_data(8'h11);
        check_empty(0);
        check_full(0);
        
        // Verify data in first slot
        check_write(8'h11, 0);
        check_empty(1);
        
        // Test 3: write_to_last_slot
        $display("Test: write_to_last_slot");
        reset_dut();
        
        // Fill FIFO with 3 elements, then write to last slot
        write_data(8'h01);
        write_data(8'h02);
        write_data(8'h03);
        check_full(0);
        
        // Write to last slot (4th element)
        write_data(8'h04);
        check_full(1);
        check_empty(0);
        
        // Verify all data in order
        check_write(8'h01, 0);
        check_write(8'h02, 1);
        check_write(8'h03, 2);
        check_write(8'h04, 3);
        check_empty(1);
        check_full(0);
        
        // Test 4: write_when_not_full
        $display("Test: write_when_not_full");
        reset_dut();
        
        // Write when FIFO is empty (not full)
        write_data(8'hAA);
        check_full(0);
        check_empty(0);
        
        // Write more data when not full
        write_data(8'hBB);
        check_full(0);
        check_empty(0);
        
        // Write more data when not full
        write_data(8'hCC);
        check_full(0);
        check_empty(0);
        
        // Write last data to make FIFO full
        write_data(8'hDD);
        check_full(1);
        check_empty(0);
        
        // Verify all data
        check_write(8'hAA, 0);
        check_write(8'hBB, 1);
        check_write(8'hCC, 2);
        check_write(8'hDD, 3);
        check_empty(1);
        check_full(0);
        
        // Test 5: Write pointer wrap-around
        $display("Test: write_pointer_wrap_around");
        reset_dut();
        
        // Fill and empty FIFO multiple times to test wrap-around
        for (int i = 0; i < 3; i++) begin
            // Fill FIFO
            write_data(8'h10 + i*4);
            write_data(8'h11 + i*4);
            write_data(8'h12 + i*4);
            write_data(8'h13 + i*4);
            check_full(1);
            
            // Read all data
            check_write(8'h10 + i*4, 0);
            check_write(8'h11 + i*4, 1);
            check_write(8'h12 + i*4, 2);
            check_write(8'h13 + i*4, 3);
            check_empty(1);
            check_full(0);
        end
        
        // Test 6: Write when full should not write
        $display("Test: write_when_full");
        reset_dut();
        
        // Fill FIFO
        write_data(8'hF1);
        write_data(8'hF2);
        write_data(8'hF3);
        write_data(8'hF4);
        check_full(1);
        
        // Attempt to write when full
        @(negedge clk);
        we = 1;
        din = 8'hFF;
        @(posedge clk);
        @(negedge clk);
        we = 0;
        din = '0;
        @(posedge clk);
        
        // Verify FIFO still contains original data
        check_write(8'hF1, 0);
        check_write(8'hF2, 1);
        check_write(8'hF3, 2);
        check_write(8'hF4, 3);
        check_empty(1);
        
        // Test 7: Clear operation
        $display("Test: clear_operation");
        reset_dut();
        
        // Write some data
        write_data(8'h11);
        write_data(8'h22);
        check_empty(0);
        
        // Clear the FIFO
        clear_dut();
        check_empty(1);
        check_full(0);
        
        // Verify can write after clear
        write_data(8'h33);
        check_empty(0);
        check_write(8'h33, 0);
        check_empty(1);
        
        // All tests passed
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Testbench timeout");
    end

endmodule
