`timescale 1ns/1ps

module tb_fifo4;
    parameter DW = 8;
    
    // DUT signals
    logic clk, rst, clr, we, re;
    logic [DW:1] din, dout;
    logic full, empty;
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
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
    
    // Task to apply reset - deasserts all control signals first
    task apply_reset();
        rst = 0;
        clr = 0;
        we = 0;
        re = 0;
        din = '0;
        @(negedge clk);
        rst = 1;
        @(negedge clk);
    endtask
    
    // Task to apply clear - deasserts all control signals first
    task apply_clear();
        rst = 1;
        clr = 1;
        we = 0;
        re = 0;
        din = '0;
        @(negedge clk);
        clr = 0;
        @(negedge clk);
    endtask
    
    // Task to write data
    task write_data(input [DW:1] data);
        @(negedge clk);
        we = 1;
        din = data;
        re = 0;
        @(posedge clk);
        #1; // Sample after DUT processes write
        we = 0;
        din = '0;
    endtask
    
    // Task to read data - sample dout after DUT processes read
    task read_data(output [DW:1] data);
        @(negedge clk);
        re = 1;
        we = 0;
        @(posedge clk);
        #1; // Sample after DUT updates on rising edge
        data = dout;
        re = 0;
    endtask
    
    // Task to check full flag
    task check_full(input logic expected);
        if (full !== expected) begin
            $fatal(1, "[REQ_FULL_FLAG] FAIL: full = %0b, expected %0b", full, expected);
        end
    endtask
    
    // Task to check empty flag
    task check_empty(input logic expected);
        if (empty !== expected) begin
            $fatal(1, "[REQ_EMPTY_FLAG] FAIL: empty = %0b, expected %0b", empty, expected);
        end
    endtask
    
    // Task to check dout
    task check_dout(input [DW:1] expected);
        if (dout !== expected) begin
            $fatal(1, "[REQ_READ_OPERATION] FAIL: dout = %0h, expected %0h", dout, expected);
        end
    endtask
    
    // Main test sequence
    initial begin
        logic [DW:1] read_data_val;
        logic [DW:1] test_data [0:3];
        
        // Initialize test data
        test_data[0] = 8'hA5;
        test_data[1] = 8'h5A;
        test_data[2] = 8'hFF;
        test_data[3] = 8'h00;
        
        // Initialize signals
        rst = 1;
        clr = 0;
        we = 0;
        re = 0;
        din = '0;
        
        // Test 1: Reset asserted [REQ_ASYNC_RESET]
        @(negedge clk);
        rst = 0;
        we = 0;
        re = 0;
        @(negedge clk);
        check_empty(1);
        check_full(0);
        rst = 1;
        @(negedge clk);
        $display("Test reset_asserted passed");
        
        // Test 2: Reset asserted with we [REQ_ASYNC_RESET]
        @(negedge clk);
        rst = 0;
        we = 1;
        din = test_data[0];
        re = 0;
        @(negedge clk);
        check_empty(1);
        check_full(0);
        rst = 1;
        we = 0;
        din = '0;
        @(negedge clk);
        $display("Test reset_asserted_with_we passed");
        
        // Test 3: Reset asserted with re [REQ_ASYNC_RESET]
        @(negedge clk);
        rst = 0;
        re = 1;
        we = 0;
        @(negedge clk);
        // Deassert re before checking empty
        re = 0;
        @(negedge clk);
        check_empty(1);
        check_full(0);
        rst = 1;
        @(negedge clk);
        $display("Test reset_asserted_with_re passed");
        
        // Test 4: Clear asserted [REQ_CLEAR_OPERATION]
        // First fill some data
        write_data(test_data[0]);
        write_data(test_data[1]);
        check_empty(0);
        // Now clear
        apply_clear();
        check_empty(1);
        check_full(0);
        $display("Test clear_asserted passed");
        
        // Test 5: Clear asserted with we [REQ_CLEAR_OPERATION]
        @(negedge clk);
        clr = 1;
        we = 1;
        din = test_data[0];
        re = 0;
        @(negedge clk);
        check_empty(1);
        check_full(0);
        clr = 0;
        we = 0;
        din = '0;
        @(negedge clk);
        $display("Test clear_asserted_with_we passed");
        
        // Test 6: Clear asserted with re [REQ_CLEAR_OPERATION]
        @(negedge clk);
        clr = 1;
        re = 1;
        we = 0;
        @(negedge clk);
        // Deassert re before checking empty
        re = 0;
        @(negedge clk);
        check_empty(1);
        check_full(0);
        clr = 0;
        @(negedge clk);
        $display("Test clear_asserted_with_re passed");
        
        // Test 7: Write when empty [REQ_WRITE_OPERATION]
        apply_reset();
        check_empty(1);
        write_data(test_data[0]);
        check_empty(0);
        check_full(0);
        $display("Test write_when_empty passed");
        
        // Test 8: Write to first slot [REQ_WRITE_OPERATION]
        apply_reset();
        write_data(test_data[0]);
        // Read back to verify
        read_data(read_data_val);
        check_dout(test_data[0]);
        $display("Test write_to_first_slot passed");
        
        // Test 9: Write to last slot [REQ_WRITE_OPERATION]
        apply_reset();
        write_data(test_data[0]);
        write_data(test_data[1]);
        write_data(test_data[2]);
        write_data(test_data[3]);
        check_full(1);
        // Read all and verify
        read_data(read_data_val);
        check_dout(test_data[0]);
        read_data(read_data_val);
        check_dout(test_data[1]);
        read_data(read_data_val);
        check_dout(test_data[2]);
        read_data(read_data_val);
        check_dout(test_data[3]);
        check_empty(1);
        $display("Test write_to_last_slot passed");
        
        // Test 10: Write when not full [REQ_WRITE_OPERATION]
        apply_reset();
        write_data(test_data[0]);
        write_data(test_data[1]);
        check_full(0);
        check_empty(0);
        $display("Test write_when_not_full passed");
        
        // Test 11: Read when not empty [REQ_READ_OPERATION]
        apply_reset();
        write_data(test_data[0]);
        read_data(read_data_val);
        check_dout(test_data[0]);
        check_empty(1);
        $display("Test read_when_not_empty passed");
        
        // Test 12: Read from first slot [REQ_READ_OPERATION]
        apply_reset();
        write_data(test_data[0]);
        write_data(test_data[1]);
        read_data(read_data_val);
        check_dout(test_data[0]);
        $display("Test read_from_first_slot passed");
        
        // Test 13: Read from last slot [REQ_READ_OPERATION]
        apply_reset();
        write_data(test_data[0]);
        write_data(test_data[1]);
        write_data(test_data[2]);
        write_data(test_data[3]);
        read_data(read_data_val);
        check_dout(test_data[0]);
        read_data(read_data_val);
        check_dout(test_data[1]);
        read_data(read_data_val);
        check_dout(test_data[2]);
        read_data(read_data_val);
        check_dout(test_data[3]);
        check_empty(1);
        $display("Test read_from_last_slot passed");
        
        // Test 14: Read when full [REQ_READ_OPERATION]
        apply_reset();
        write_data(test_data[0]);
        write_data(test_data[1]);
        write_data(test_data[2]);
        write_data(test_data[3]);
        check_full(1);
        read_data(read_data_val);
        check_dout(test_data[0]);
        check_full(0);
        $display("Test read_when_full passed");
        
        // Test 15: FIFO is full [REQ_FULL_FLAG]
        apply_reset();
        write_data(test_data[0]);
        write_data(test_data[1]);
        write_data(test_data[2]);
        write_data(test_data[3]);
        check_full(1);
        check_empty(0);
        $display("Test fifo_is_full passed");
        
        // Test 16: FIFO full with write attempt [REQ_FULL_FLAG]
        apply_reset();
        write_data(test_data[0]);
        write_data(test_data[1]);
        write_data(test_data[2]);
        write_data(test_data[3]);
        check_full(1);
        // Attempt write when full
        @(negedge clk);
        we = 1;
        din = 8'h11;
        re = 0;
        @(posedge clk);
        #1;
        we = 0;
        din = '0;
        check_full(1);
        // Verify data unchanged
        read_data(read_data_val);
        check_dout(test_data[0]);
        $display("Test fifo_full_with_write_attempt passed");
        
        // Test 17: FIFO is empty [REQ_EMPTY_FLAG]
        apply_reset();
        check_empty(1);
        check_full(0);
        $display("Test fifo_is_empty passed");
        
        // Test 18: FIFO empty with read attempt [REQ_EMPTY_FLAG]
        apply_reset();
        check_empty(1);
        // Attempt read when empty
        @(negedge clk);
        re = 1;
        we = 0;
        @(posedge clk);
        #1;
        re = 0;
        check_empty(1);
        $display("Test fifo_empty_with_read_attempt passed");
        
        // Test 19: Gray bit cleared on read [REQ_GRAY_BIT_MANAGEMENT]
        apply_reset();
        write_data(test_data[0]);
        write_data(test_data[1]);
        write_data(test_data[2]);
        write_data(test_data[3]);
        check_full(1);
        // Read one to clear gray bit
        read_data(read_data_val);
        check_dout(test_data[0]);
        check_full(0);
        check_empty(0);
        $display("Test gray_bit_cleared_on_read passed");
        
        // Test 20: Gray bit cleared on reset [REQ_GRAY_BIT_MANAGEMENT]
        apply_reset();
        write_data(test_data[0]);
        write_data(test_data[1]);
        write_data(test_data[2]);
        write_data(test_data[3]);
        check_full(1);
        apply_reset();
        check_empty(1);
        check_full(0);
        $display("Test gray_bit_cleared_on_reset passed");
        
        // Test 21: Gray bit cleared on clear [REQ_GRAY_BIT_MANAGEMENT]
        apply_reset();
        write_data(test_data[0]);
        write_data(test_data[1]);
        write_data(test_data[2]);
        write_data(test_data[3]);
        check_full(1);
        apply_clear();
        check_empty(1);
        check_full(0);
        $display("Test gray_bit_cleared_on_clear passed");
        
        // Test 22: Wrap-around behavior [REQ_WRITE_OPERATION][REQ_READ_OPERATION]
        apply_reset();
        // Fill FIFO
        write_data(test_data[0]);
        write_data(test_data[1]);
        write_data(test_data[2]);
        write_data(test_data[3]);
        check_full(1);
        // Read all
        read_data(read_data_val);
        check_dout(test_data[0]);
        read_data(read_data_val);
        check_dout(test_data[1]);
        read_data(read_data_val);
        check_dout(test_data[2]);
        read_data(read_data_val);
        check_dout(test_data[3]);
        check_empty(1);
        // Write again to test wrap-around
        write_data(test_data[0]);
        write_data(test_data[1]);
        read_data(read_data_val);
        check_dout(test_data[0]);
        read_data(read_data_val);
        check_dout(test_data[1]);
        check_empty(1);
        $display("Test wrap-around behavior passed");
        
        // Test 23: Simultaneous read and write [REQ_WRITE_OPERATION][REQ_READ_OPERATION]
        apply_reset();
        write_data(test_data[0]);
        write_data(test_data[1]);
        // Simultaneous read and write
        @(negedge clk);
        we = 1;
        re = 1;
        din = test_data[2];
        @(posedge clk);
        #1; // Sample after DUT updates
        read_data_val = dout;
        we = 0;
        re = 0;
        din = '0;
        check_dout(test_data[0]);
        // Verify new data written
        read_data(read_data_val);
        check_dout(test_data[1]);
        read_data(read_data_val);
        check_dout(test_data[2]);
        check_empty(1);
        $display("Test simultaneous read/write passed");
        
        // Test 24: Data integrity with multiple writes and reads
        apply_reset();
        for (int i = 0; i < 4; i++) begin
            write_data(test_data[i]);
        end
        check_full(1);
        for (int i = 0; i < 4; i++) begin
            read_data(read_data_val);
            check_dout(test_data[i]);
        end
        check_empty(1);
        $display("Test data integrity passed");
        
        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end
    
endmodule
