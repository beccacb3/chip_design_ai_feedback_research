`timescale 1ns/1ps

module tb_fifo4;
    parameter DW = 8;
    
    // DUT signals
    logic clk, rst, clr, we, re;
    logic [DW-1:0] din, dout;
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
    
    // Task to apply reset with proper settling
    task apply_reset();
        rst = 0;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;
        @(posedge clk);
        #5;
        rst = 1;
        @(posedge clk);
        #5;
    endtask
    
    // Task to apply clear with proper settling
    task apply_clear();
        clr = 1;
        we = 0;
        re = 0;
        din = 0;
        @(posedge clk);
        #5;
        clr = 0;
        @(posedge clk);
        #5;
        // Verify clear was successful
        if (empty !== 1) begin
            $fatal(1, "[REQ_CLEAR_OPERATION] FAIL: empty = %b, expected 1 after clear", empty);
        end
        if (full !== 0) begin
            $fatal(1, "[REQ_CLEAR_OPERATION] FAIL: full = %b, expected 0 after clear", full);
        end
    endtask
    
    // Task to write data
    task write_data(input [DW-1:0] data);
        we = 1;
        din = data;
        re = 0;
        @(posedge clk);
        #5;
        we = 0;
        din = 0;
        @(posedge clk);
        #5;
    endtask
    
    // Task to read data
    task read_data(output [DW-1:0] data);
        re = 1;
        we = 0;
        @(posedge clk);
        #5;
        data = dout;
        re = 0;
        @(posedge clk);
        #5;
    endtask
    
    // Task to check full flag
    task check_full(input expected);
        if (full !== expected) begin
            $fatal(1, "[REQ_FULL_FLAG] FAIL: full = %b, expected %b", full, expected);
        end
    endtask
    
    // Task to check empty flag
    task check_empty(input expected);
        if (empty !== expected) begin
            $fatal(1, "[REQ_EMPTY_FLAG] FAIL: empty = %b, expected %b", empty, expected);
        end
    endtask
    
    // Task to check dout
    task check_dout(input [DW-1:0] expected);
        if (dout !== expected) begin
            $fatal(1, "[REQ_READ_OPERATION] FAIL: dout = %h, expected %h", dout, expected);
        end
    endtask
    
    // Main test sequence
    initial begin
        logic [DW-1:0] read_data_out;
        int i;
        
        // Initialize signals
        rst = 1;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;
        
        // Test 1: Reset behavior [REQ_ASYNC_RESET]
        @(posedge clk);
        #5;
        rst = 0;
        @(posedge clk);
        #5;
        check_empty(1);
        check_full(0);
        rst = 1;
        @(posedge clk);
        #5;
        $display("Test reset_asserted passed");
        
        // Test 2: Reset with write enable [REQ_ASYNC_RESET]
        rst = 0;
        we = 1;
        din = 8'hAA;
        @(posedge clk);
        #5;
        check_empty(1);
        check_full(0);
        rst = 1;
        we = 0;
        din = 0;
        @(posedge clk);
        #5;
        $display("Test reset_asserted_with_we passed");
        
        // Test 3: Reset with read enable [REQ_ASYNC_RESET]
        rst = 0;
        re = 1;
        @(posedge clk);
        #5;
        check_empty(1);
        check_full(0);
        rst = 1;
        re = 0;
        @(posedge clk);
        #5;
        $display("Test reset_asserted_with_re passed");
        
        // Test 4: Clear behavior [REQ_CLEAR_OPERATION]
        // First fill some data
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        check_full(1);
        
        // Now clear
        apply_clear();
        check_empty(1);
        check_full(0);
        $display("Test clear_asserted passed");
        
        // Test 5: Clear with write enable [REQ_CLEAR_OPERATION]
        write_data(8'h55);
        clr = 1;
        we = 1;
        din = 8'h66;
        @(posedge clk);
        #5;
        check_empty(1);
        check_full(0);
        clr = 0;
        we = 0;
        din = 0;
        @(posedge clk);
        #5;
        $display("Test clear_asserted_with_we passed");
        
        // Test 6: Clear with read enable [REQ_CLEAR_OPERATION]
        write_data(8'h77);
        clr = 1;
        re = 1;
        @(posedge clk);
        #5;
        check_empty(1);
        check_full(0);
        clr = 0;
        re = 0;
        @(posedge clk);
        #5;
        $display("Test clear_asserted_with_re passed");
        
        // Test 7: Write when empty [REQ_WRITE_OPERATION]
        check_empty(1);
        write_data(8'hAB);
        check_empty(0);
        check_full(0);
        $display("Test write_when_empty passed");
        
        // Test 8: Write to first slot [REQ_WRITE_OPERATION]
        write_data(8'hCD);
        check_empty(0);
        $display("Test write_to_first_slot passed");
        
        // Test 9: Write to last slot [REQ_WRITE_OPERATION]
        write_data(8'hEF);
        write_data(8'h12);
        check_full(1);
        $display("Test write_to_last_slot passed");
        
        // Test 10: Write when not full [REQ_WRITE_OPERATION]
        // Clear and test
        apply_clear();
        write_data(8'h34);
        check_empty(0);
        check_full(0);
        $display("Test write_when_not_full passed");
        
        // Test 11: Read when not empty [REQ_READ_OPERATION]
        read_data(read_data_out);
        check_dout(8'h34);
        check_empty(0);
        $display("Test read_when_not_empty passed");
        
        // Test 12: Read from first slot [REQ_READ_OPERATION]
        write_data(8'h56);
        read_data(read_data_out);
        check_dout(8'h56);
        $display("Test read_from_first_slot passed");
        
        // Test 13: Read from last slot [REQ_READ_OPERATION]
        // Fill FIFO
        apply_clear();
        write_data(8'h01);
        write_data(8'h02);
        write_data(8'h03);
        write_data(8'h04);
        check_full(1);
        
        // Read all
        read_data(read_data_out);
        check_dout(8'h01);
        read_data(read_data_out);
        check_dout(8'h02);
        read_data(read_data_out);
        check_dout(8'h03);
        read_data(read_data_out);
        check_dout(8'h04);
        check_empty(1);
        $display("Test read_from_last_slot passed");
        
        // Test 14: Read when full [REQ_READ_OPERATION]
        apply_clear();
        write_data(8'h0A);
        write_data(8'h0B);
        write_data(8'h0C);
        write_data(8'h0D);
        check_full(1);
        read_data(read_data_out);
        check_dout(8'h0A);
        check_full(0);
        $display("Test read_when_full passed");
        
        // Test 15: FIFO full flag [REQ_FULL_FLAG]
        apply_clear();
        write_data(8'h10);
        write_data(8'h20);
        write_data(8'h30);
        write_data(8'h40);
        check_full(1);
        check_empty(0);
        $display("Test fifo_is_full passed");
        
        // Test 16: FIFO full with write attempt [REQ_FULL_FLAG]
        // Try to write when full
        we = 1;
        din = 8'hFF;
        @(posedge clk);
        #5;
        check_full(1);
        we = 0;
        din = 0;
        @(posedge clk);
        #5;
        $display("Test fifo_full_with_write_attempt passed");
        
        // Test 17: FIFO empty flag [REQ_EMPTY_FLAG]
        apply_clear();
        check_empty(1);
        check_full(0);
        $display("Test fifo_is_empty passed");
        
        // Test 18: FIFO empty with read attempt [REQ_EMPTY_FLAG]
        re = 1;
        @(posedge clk);
        #5;
        check_empty(1);
        re = 0;
        @(posedge clk);
        #5;
        $display("Test fifo_empty_with_read_attempt passed");
        
        // Test 19: Gray bit cleared on read [REQ_GRAY_BIT_MANAGEMENT]
        apply_clear();
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        check_full(1);
        
        // Read one to clear gray bit
        read_data(read_data_out);
        check_dout(8'h11);
        check_full(0);
        check_empty(0);
        
        // Read remaining
        read_data(read_data_out);
        check_dout(8'h22);
        read_data(read_data_out);
        check_dout(8'h33);
        read_data(read_data_out);
        check_dout(8'h44);
        check_empty(1);
        $display("Test gray_bit_cleared_on_read passed");
        
        // Test 20: Gray bit cleared on reset [REQ_GRAY_BIT_MANAGEMENT]
        write_data(8'h55);
        write_data(8'h66);
        rst = 0;
        @(posedge clk);
        #5;
        check_empty(1);
        check_full(0);
        rst = 1;
        @(posedge clk);
        #5;
        $display("Test gray_bit_cleared_on_reset passed");
        
        // Test 21: Gray bit cleared on clear [REQ_GRAY_BIT_MANAGEMENT]
        write_data(8'h77);
        write_data(8'h88);
        apply_clear();
        check_empty(1);
        check_full(0);
        $display("Test gray_bit_cleared_on_clear passed");
        
        // Test 22: Wrap-around behavior
        apply_clear();
        // Write 4 elements
        for (i = 0; i < 4; i++) begin
            write_data(i);
        end
        check_full(1);
        
        // Read 2 elements
        read_data(read_data_out);
        check_dout(0);
        read_data(read_data_out);
        check_dout(1);
        
        // Write 2 more (should wrap around)
        write_data(8'hAA);
        write_data(8'hBB);
        check_full(1);
        
        // Read remaining
        read_data(read_data_out);
        check_dout(2);
        read_data(read_data_out);
        check_dout(3);
        read_data(read_data_out);
        check_dout(8'hAA);
        read_data(read_data_out);
        check_dout(8'hBB);
        check_empty(1);
        $display("Test wrap-around behavior passed");
        
        // Test 23: Simultaneous read and write
        apply_clear();
        write_data(8'h01);
        write_data(8'h02);
        write_data(8'h03);
        
        // Simultaneous read and write
        we = 1;
        re = 1;
        din = 8'h04;
        @(posedge clk);
        #5;
        check_dout(8'h01);
        we = 0;
        re = 0;
        din = 0;
        @(posedge clk);
        #5;
        
        // Verify remaining data
        read_data(read_data_out);
        check_dout(8'h02);
        read_data(read_data_out);
        check_dout(8'h03);
        read_data(read_data_out);
        check_dout(8'h04);
        check_empty(1);
        $display("Test simultaneous read/write passed");
        
        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end
    
endmodule
