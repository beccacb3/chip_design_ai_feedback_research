`timescale 1ns/1ps

module tb_fifo4;
    parameter dw = 8;
    
    // DUT signals
    logic clk, rst, clr, we, re;
    logic [dw:1] din, dout;
    logic full, empty;
    
    // Clock generation
    initial clk = 0;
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
    
    // Task to apply reset
    task apply_reset;
        rst = 0;
        clr = 0;
        we = 0;
        re = 0;
        din = '0;
        @(negedge clk);
        rst = 1;
        @(negedge clk);
    endtask
    
    // Task to apply clear
    task apply_clear;
        rst = 1;
        clr = 1;
        we = 0;
        re = 0;
        din = '0;
        @(negedge clk);
        clr = 0;
        @(negedge clk);
    endtask
    
    // Task to write data (single clock cycle)
    task write_data(input [dw:1] data);
        @(negedge clk);
        we = 1;
        din = data;
        re = 0;
        @(posedge clk);
        @(negedge clk);
        we = 0;
    endtask
    
    // Task to read data (single clock cycle, with output)
    task read_data(output [dw:1] data);
        @(negedge clk);
        re = 1;
        we = 0;
        @(posedge clk);
        @(negedge clk);
        data = dout;
        re = 0;
    endtask
    
    // Task to read data without output (single clock cycle)
    task read_data_no_output;
        logic [dw:1] dummy;
        @(negedge clk);
        re = 1;
        we = 0;
        @(posedge clk);
        @(negedge clk);
        dummy = dout;
        re = 0;
    endtask
    
    // Task to check full flag
    task check_full(input logic expected, input string msg);
        if (full !== expected) begin
            $fatal(1, "FAIL: %s - full=%b expected=%b", msg, full, expected);
        end
    endtask
    
    // Task to check empty flag
    task check_empty(input logic expected, input string msg);
        if (empty !== expected) begin
            $fatal(1, "FAIL: %s - empty=%b expected=%b", msg, empty, expected);
        end
    endtask
    
    // Task to check dout
    task check_dout(input [dw:1] expected, input string msg);
        if (dout !== expected) begin
            $fatal(1, "FAIL: %s - dout=%h expected=%h", msg, dout, expected);
        end
    endtask
    
    // Main test sequence
    initial begin
        logic [dw:1] read_val;
        
        // Initialize signals
        rst = 1;
        clr = 0;
        we = 0;
        re = 0;
        din = '0;
        
        // Test 1: [REQ_ASYNC_RESET] reset_asserted
        apply_reset;
        check_empty(1, "[REQ_ASYNC_RESET] reset_asserted - empty");
        check_full(0, "[REQ_ASYNC_RESET] reset_asserted - full");
        
        // Test 2: [REQ_ASYNC_RESET] reset_asserted_with_we
        apply_reset;
        write_data(8'hAA);
        apply_reset;
        check_empty(1, "[REQ_ASYNC_RESET] reset_asserted_with_we - empty");
        check_full(0, "[REQ_ASYNC_RESET] reset_asserted_with_we - full");
        
        // Test 3: [REQ_ASYNC_RESET] reset_asserted_with_re
        apply_reset;
        write_data(8'hBB);
        read_data_no_output;
        apply_reset;
        check_empty(1, "[REQ_ASYNC_RESET] reset_asserted_with_re - empty");
        check_full(0, "[REQ_ASYNC_RESET] reset_asserted_with_re - full");
        
        // Test 4: [REQ_CLEAR_OPERATION] clear_asserted
        apply_reset;
        write_data(8'hCC);
        apply_clear;
        check_empty(1, "[REQ_CLEAR_OPERATION] clear_asserted - empty");
        check_full(0, "[REQ_CLEAR_OPERATION] clear_asserted - full");
        
        // Test 5: [REQ_CLEAR_OPERATION] clear_asserted_with_we
        apply_reset;
        write_data(8'hDD);
        apply_clear;
        write_data(8'hEE);
        check_empty(0, "[REQ_CLEAR_OPERATION] clear_asserted_with_we - not empty");
        check_full(0, "[REQ_CLEAR_OPERATION] clear_asserted_with_we - not full");
        
        // Test 6: [REQ_CLEAR_OPERATION] clear_asserted_with_re
        apply_reset;
        write_data(8'hFF);
        apply_clear;
        // Check empty immediately after clear, before any read attempt
        check_empty(1, "[REQ_CLEAR_OPERATION] clear_asserted_with_re - empty after clear");
        // Now attempt read on empty FIFO (single cycle)
        read_data_no_output;
        // Check still empty after read attempt
        check_empty(1, "[REQ_CLEAR_OPERATION] clear_asserted_with_re - empty after read attempt");
        
        // Test 7: [REQ_WRITE_OPERATION] write_when_not_full
        apply_reset;
        write_data(8'h11);
        check_empty(0, "[REQ_WRITE_OPERATION] write_when_not_full - not empty");
        check_full(0, "[REQ_WRITE_OPERATION] write_when_not_full - not full");
        
        // Test 8: [REQ_WRITE_OPERATION] write_to_first_slot
        apply_reset;
        write_data(8'h22);
        read_data(read_val);
        check_dout(8'h22, "[REQ_WRITE_OPERATION] write_to_first_slot - dout");
        
        // Test 9: [REQ_WRITE_OPERATION] write_to_last_slot
        apply_reset;
        write_data(8'h33);
        write_data(8'h44);
        write_data(8'h55);
        write_data(8'h66);
        check_full(1, "[REQ_WRITE_OPERATION] write_to_last_slot - full");
        
        // Test 10: [REQ_WRITE_OPERATION] write_when_empty
        apply_reset;
        check_empty(1, "[REQ_WRITE_OPERATION] write_when_empty - empty before write");
        write_data(8'h77);
        check_empty(0, "[REQ_WRITE_OPERATION] write_when_empty - not empty after write");
        
        // Test 11: [REQ_READ_OPERATION] read_when_not_empty
        apply_reset;
        write_data(8'h88);
        read_data(read_val);
        check_dout(8'h88, "[REQ_READ_OPERATION] read_when_not_empty - dout");
        
        // Test 12: [REQ_READ_OPERATION] read_from_first_slot
        apply_reset;
        write_data(8'h99);
        write_data(8'hAA);
        read_data(read_val);
        check_dout(8'h99, "[REQ_READ_OPERATION] read_from_first_slot - dout");
        
        // Test 13: [REQ_READ_OPERATION] read_from_last_slot
        apply_reset;
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        read_data(read_val);
        check_dout(8'h11, "[REQ_READ_OPERATION] read_from_last_slot - dout");
        read_data(read_val);
        check_dout(8'h22, "[REQ_READ_OPERATION] read_from_last_slot - dout2");
        read_data(read_val);
        check_dout(8'h33, "[REQ_READ_OPERATION] read_from_last_slot - dout3");
        read_data(read_val);
        check_dout(8'h44, "[REQ_READ_OPERATION] read_from_last_slot - dout4");
        
        // Test 14: [REQ_READ_OPERATION] read_when_full
        apply_reset;
        write_data(8'h55);
        write_data(8'h66);
        write_data(8'h77);
        write_data(8'h88);
        check_full(1, "[REQ_READ_OPERATION] read_when_full - full before read");
        read_data(read_val);
        check_dout(8'h55, "[REQ_READ_OPERATION] read_when_full - dout");
        check_full(0, "[REQ_READ_OPERATION] read_when_full - not full after read");
        
        // Test 15: [REQ_FULL_FLAG] fifo_is_full
        apply_reset;
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        check_full(1, "[REQ_FULL_FLAG] fifo_is_full - full");
        check_empty(0, "[REQ_FULL_FLAG] fifo_is_full - not empty");
        
        // Test 16: [REQ_FULL_FLAG] fifo_full_with_write_attempt
        apply_reset;
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        check_full(1, "[REQ_FULL_FLAG] fifo_full_with_write_attempt - full before write");
        write_data(8'h55); // This write should be ignored
        check_full(1, "[REQ_FULL_FLAG] fifo_full_with_write_attempt - still full");
        read_data(read_val);
        check_dout(8'h11, "[REQ_FULL_FLAG] fifo_full_with_write_attempt - dout");
        
        // Test 17: [REQ_EMPTY_FLAG] fifo_is_empty
        apply_reset;
        check_empty(1, "[REQ_EMPTY_FLAG] fifo_is_empty - empty");
        check_full(0, "[REQ_EMPTY_FLAG] fifo_is_empty - not full");
        
        // Test 18: [REQ_EMPTY_FLAG] fifo_empty_with_read_attempt
        apply_reset;
        read_data_no_output; // Read from empty FIFO (single cycle)
        check_empty(1, "[REQ_EMPTY_FLAG] fifo_empty_with_read_attempt - still empty");
        
        // Test 19: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_read
        apply_reset;
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        check_full(1, "[REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_read - full");
        read_data(read_val);
        check_full(0, "[REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_read - not full after read");
        check_empty(0, "[REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_read - not empty");
        
        // Test 20: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_reset
        apply_reset;
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        check_full(1, "[REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_reset - full before reset");
        apply_reset;
        check_empty(1, "[REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_reset - empty after reset");
        check_full(0, "[REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_reset - not full after reset");
        
        // Test 21: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_clear
        apply_reset;
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        check_full(1, "[REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_clear - full before clear");
        apply_clear;
        check_empty(1, "[REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_clear - empty after clear");
        check_full(0, "[REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_clear - not full after clear");
        
        // Additional edge case: write after full, then read
        apply_reset;
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        check_full(1, "write after full - full");
        write_data(8'h55); // Should be ignored
        read_data(read_val);
        check_dout(8'h11, "write after full - dout");
        write_data(8'h66); // Now should work
        read_data(read_val);
        check_dout(8'h22, "write after full - dout2");
        read_data(read_val);
        check_dout(8'h33, "write after full - dout3");
        read_data(read_val);
        check_dout(8'h44, "write after full - dout4");
        read_data(read_val);
        check_dout(8'h66, "write after full - dout5");
        check_empty(1, "write after full - empty");
        
        // Test wrap-around behavior
        apply_reset;
        write_data(8'h01);
        write_data(8'h02);
        write_data(8'h03);
        write_data(8'h04);
        read_data(read_val);
        read_data(read_val);
        write_data(8'h05);
        write_data(8'h06);
        check_full(1, "wrap-around - full");
        read_data(read_val);
        check_dout(8'h03, "wrap-around - dout");
        read_data(read_val);
        check_dout(8'h04, "wrap-around - dout2");
        read_data(read_val);
        check_dout(8'h05, "wrap-around - dout3");
        read_data(read_val);
        check_dout(8'h06, "wrap-around - dout4");
        check_empty(1, "wrap-around - empty");
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
endmodule
