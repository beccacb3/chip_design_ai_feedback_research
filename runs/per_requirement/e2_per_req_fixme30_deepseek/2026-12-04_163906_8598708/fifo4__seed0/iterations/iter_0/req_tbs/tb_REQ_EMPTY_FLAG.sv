`timescale 1ns / 1ps

module tb_REQ_EMPTY_FLAG;
    parameter dw = 8;
    
    // DUT signals
    reg clk;
    reg rst;
    reg clr;
    reg [dw:1] din;
    reg we;
    reg re;
    wire [dw:1] dout;
    wire full;
    wire empty;
    
    // Testbench control
    integer error_count;
    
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
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to apply reset
    task apply_reset;
        begin
            rst = 0;
            clr = 0;
            we = 0;
            re = 0;
            din = 0;
            @(negedge clk);
            rst = 1;
            @(negedge clk);
        end
    endtask
    
    // Task to apply clear
    task apply_clear;
        begin
            clr = 1;
            @(negedge clk);
            clr = 0;
            @(negedge clk);
        end
    endtask
    
    // Task to write data
    task write_data;
        input [dw:1] data;
        begin
            @(negedge clk);
            din = data;
            we = 1;
            @(negedge clk);
            we = 0;
            din = 0;
        end
    endtask
    
    // Task to read data
    task read_data;
        begin
            @(negedge clk);
            re = 1;
            @(negedge clk);
            re = 0;
        end
    endtask
    
    // Task to check empty flag
    task check_empty;
        input expected_empty;
        input [255:0] test_name;
        begin
            if (empty !== expected_empty) begin
                $fatal(1, "FAIL: [REQ_EMPTY_FLAG] %0s - empty = %b, expected %b", test_name, empty, expected_empty);
            end
        end
    endtask
    
    // Task to check full flag (for context)
    task check_full;
        input expected_full;
        input [255:0] test_name;
        begin
            if (full !== expected_full) begin
                $fatal(1, "FAIL: [REQ_EMPTY_FLAG] %0s - full = %b, expected %b", test_name, full, expected_full);
            end
        end
    endtask
    
    // Task to check dout
    task check_dout;
        input [dw:1] expected_data;
        input [255:0] test_name;
        begin
            if (dout !== expected_data) begin
                $fatal(1, "FAIL: [REQ_EMPTY_FLAG] %0s - dout = %0d, expected %0d", test_name, dout, expected_data);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        error_count = 0;
        
        // Test 1: fifo_is_empty - Check empty flag after reset
        apply_reset();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_is_empty_after_reset");
        check_full(0, "fifo_is_empty_after_reset_full_check");
        
        // Test 2: fifo_is_empty - Check empty flag after clear
        // First write some data
        write_data(8'hA5);
        @(posedge clk);
        #1;
        check_empty(0, "fifo_not_empty_after_write");
        
        // Now clear
        apply_clear();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_is_empty_after_clear");
        check_full(0, "fifo_is_empty_after_clear_full_check");
        
        // Test 3: fifo_empty_with_read_attempt - Read from empty FIFO
        // FIFO should still be empty after clear
        read_data();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_empty_with_read_attempt_after_read");
        check_full(0, "fifo_empty_with_read_attempt_full_check");
        
        // Test 4: fifo_is_empty - Write then read all data
        // Write 4 items to fill FIFO
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        
        @(posedge clk);
        #1;
        check_empty(0, "fifo_not_empty_when_full");
        check_full(1, "fifo_full_check");
        
        // Read all 4 items
        read_data();
        @(posedge clk);
        #1;
        check_dout(8'h11, "fifo_read_data_1");
        check_empty(0, "fifo_not_empty_after_read_1");
        
        read_data();
        @(posedge clk);
        #1;
        check_dout(8'h22, "fifo_read_data_2");
        check_empty(0, "fifo_not_empty_after_read_2");
        
        read_data();
        @(posedge clk);
        #1;
        check_dout(8'h33, "fifo_read_data_3");
        check_empty(0, "fifo_not_empty_after_read_3");
        
        read_data();
        @(posedge clk);
        #1;
        check_dout(8'h44, "fifo_read_data_4");
        check_empty(1, "fifo_is_empty_after_read_all");
        check_full(0, "fifo_not_full_after_read_all");
        
        // Test 5: fifo_empty_with_read_attempt - Read from empty after full cycle
        read_data();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_empty_with_read_attempt_after_full_cycle");
        check_full(0, "fifo_empty_with_read_attempt_after_full_cycle_full_check");
        
        // Test 6: fifo_is_empty - Write one, read one, check empty
        write_data(8'h5A);
        @(posedge clk);
        #1;
        check_empty(0, "fifo_not_empty_after_single_write");
        
        read_data();
        @(posedge clk);
        #1;
        check_dout(8'h5A, "fifo_read_single_data");
        check_empty(1, "fifo_is_empty_after_single_read");
        check_full(0, "fifo_not_full_after_single_read");
        
        // Test 7: fifo_empty_with_read_attempt - Multiple reads from empty
        read_data();
        read_data();
        read_data();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_empty_with_multiple_read_attempts");
        check_full(0, "fifo_empty_with_multiple_read_attempts_full_check");
        
        // Test 8: fifo_is_empty - Write 3, read 3, check empty
        write_data(8'h01);
        write_data(8'h02);
        write_data(8'h03);
        @(posedge clk);
        #1;
        check_empty(0, "fifo_not_empty_after_three_writes");
        
        read_data();
        read_data();
        read_data();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_is_empty_after_three_reads");
        check_full(0, "fifo_not_full_after_three_reads");
        
        // Test 9: fifo_empty_with_read_attempt - Read with we=0, re=1 on empty
        // Ensure FIFO is empty
        apply_clear();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_empty_before_read_attempt");
        
        // Attempt read with re=1, we=0
        @(negedge clk);
        re = 1;
        we = 0;
        @(negedge clk);
        re = 0;
        @(posedge clk);
        #1;
        check_empty(1, "fifo_empty_with_read_attempt_no_write");
        check_full(0, "fifo_empty_with_read_attempt_no_write_full_check");
        
        // Test 10: fifo_is_empty - Write after empty read attempt
        write_data(8'hDE);
        @(posedge clk);
        #1;
        check_empty(0, "fifo_not_empty_after_write_following_read_attempt");
        
        read_data();
        @(posedge clk);
        #1;
        check_dout(8'hDE, "fifo_read_data_after_read_attempt");
        check_empty(1, "fifo_is_empty_after_final_read");
        check_full(0, "fifo_not_full_after_final_read");
        
        // Test 11: fifo_empty_with_read_attempt - Simultaneous write and read on empty
        // Write and read at same time on empty FIFO
        @(negedge clk);
        din = 8'h77;
        we = 1;
        re = 1;
        @(negedge clk);
        we = 0;
        re = 0;
        din = 0;
        @(posedge clk);
        #1;
        // After simultaneous write and read on empty, FIFO should be empty
        check_empty(1, "fifo_empty_after_simultaneous_write_read_on_empty");
        check_full(0, "fifo_not_full_after_simultaneous_write_read_on_empty");
        
        // Test 12: fifo_is_empty - Verify empty after reset with data in FIFO
        // Fill FIFO first
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        @(posedge clk);
        #1;
        check_empty(0, "fifo_not_empty_before_reset");
        
        // Reset
        apply_reset();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_is_empty_after_reset_with_data");
        check_full(0, "fifo_not_full_after_reset_with_data");
        
        // Test 13: fifo_empty_with_read_attempt - Read after reset
        read_data();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_empty_with_read_attempt_after_reset");
        check_full(0, "fifo_empty_with_read_attempt_after_reset_full_check");
        
        // Test 14: fifo_is_empty - Write after reset
        write_data(8'h99);
        @(posedge clk);
        #1;
        check_empty(0, "fifo_not_empty_after_write_post_reset");
        
        read_data();
        @(posedge clk);
        #1;
        check_dout(8'h99, "fifo_read_data_post_reset");
        check_empty(1, "fifo_is_empty_after_read_post_reset");
        check_full(0, "fifo_not_full_after_read_post_reset");
        
        // Test 15: fifo_empty_with_read_attempt - Multiple read attempts on empty
        // Ensure empty
        apply_clear();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_empty_before_multiple_read_attempts");
        
        // Multiple read attempts
        repeat(5) begin
            read_data();
        end
        @(posedge clk);
        #1;
        check_empty(1, "fifo_empty_after_multiple_read_attempts");
        check_full(0, "fifo_not_full_after_multiple_read_attempts");
        
        // Test 16: fifo_is_empty - Write 2, read 1, write 1, read 2
        write_data(8'hAA);
        write_data(8'hBB);
        @(posedge clk);
        #1;
        check_empty(0, "fifo_not_empty_after_two_writes");
        
        read_data();
        @(posedge clk);
        #1;
        check_dout(8'hAA, "fifo_read_data_AA");
        check_empty(0, "fifo_not_empty_after_one_read");
        
        write_data(8'hCC);
        @(posedge clk);
        #1;
        check_empty(0, "fifo_not_empty_after_write_CC");
        
        read_data();
        @(posedge clk);
        #1;
        check_dout(8'hBB, "fifo_read_data_BB");
        check_empty(0, "fifo_not_empty_after_read_BB");
        
        read_data();
        @(posedge clk);
        #1;
        check_dout(8'hCC, "fifo_read_data_CC");
        check_empty(1, "fifo_is_empty_after_final_read_CC");
        check_full(0, "fifo_not_full_after_final_read_CC");
        
        // Test 17: fifo_empty_with_read_attempt - Read with re=1, we=1 on empty
        // Ensure empty
        apply_clear();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_empty_before_simultaneous_operation");
        
        // Simultaneous read and write on empty
        @(negedge clk);
        din = 8'h5E;
        we = 1;
        re = 1;
        @(negedge clk);
        we = 0;
        re = 0;
        din = 0;
        @(posedge clk);
        #1;
        // After simultaneous write and read on empty, FIFO should be empty
        check_empty(1, "fifo_empty_after_simultaneous_operation");
        check_full(0, "fifo_not_full_after_simultaneous_operation");
        
        // Test 18: fifo_is_empty - Verify empty flag with data width boundary
        // Write max value
        write_data({dw{1'b1}});
        @(posedge clk);
        #1;
        check_empty(0, "fifo_not_empty_after_max_write");
        
        read_data();
        @(posedge clk);
        #1;
        check_dout({dw{1'b1}}, "fifo_read_max_data");
        check_empty(1, "fifo_is_empty_after_max_read");
        check_full(0, "fifo_not_full_after_max_read");
        
        // Test 19: fifo_empty_with_read_attempt - Read with re=1 on empty after various operations
        // Write and read to create empty state
        write_data(8'h12);
        read_data();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_empty_after_write_read_cycle");
        
        // Read attempt
        read_data();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_empty_with_read_attempt_after_cycle");
        check_full(0, "fifo_not_full_after_read_attempt_after_cycle");
        
        // Test 20: fifo_is_empty - Final check with empty FIFO
        apply_clear();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_is_empty_final_check");
        check_full(0, "fifo_not_full_final_check");
        
        // All tests passed
        $display("PASS: [REQ_EMPTY_FLAG]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Testbench timeout");
    end

endmodule
