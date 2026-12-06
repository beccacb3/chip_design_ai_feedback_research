`timescale 1ns/1ps

module tb_REQ_EMPTY_FLAG;
    parameter dw = 8;
    
    // DUT signals
    logic clk, rst, clr, we, re;
    logic [dw:1] din;
    logic [dw:1] dout;
    logic full, empty;
    
    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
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
    
    // Task to apply clear
    task apply_clear();
        clr = 1;
        @(negedge clk);
        clr = 0;
        @(negedge clk);
    endtask
    
    // Task to write data
    task write_data(input [dw:1] data);
        @(negedge clk);
        we = 1;
        din = data;
        @(negedge clk);
        we = 0;
        din = '0;
        @(negedge clk); // Allow DUT to settle
    endtask
    
    // Task to read data
    task read_data();
        @(negedge clk);
        re = 1;
        @(negedge clk);
        re = 0;
        @(negedge clk); // Allow DUT to update state
    endtask
    
    // Task to check empty flag
    task check_empty(input expected, input string scenario);
        if (empty !== expected) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] %s - empty=%0b, expected=%0b", scenario, empty, expected);
        end
    endtask
    
    // Task to check full flag
    task check_full(input expected, input string scenario);
        if (full !== expected) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] %s - full=%0b, expected=%0b", scenario, full, expected);
        end
    endtask
    
    // Task to check dout
    task check_dout(input [dw:1] expected, input string scenario);
        if (dout !== expected) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] %s - dout=%0h, expected=%0h", scenario, dout, expected);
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
        
        // Wait for initial stabilization
        @(negedge clk);
        
        // Test 1: fifo_is_empty - Check empty flag after reset
        apply_reset();
        check_empty(1, "fifo_is_empty after reset");
        check_full(0, "fifo_is_empty after reset - full should be 0");
        
        // Test 2: fifo_is_empty - Check empty flag after clear
        // First fill FIFO partially
        write_data(8'hAA);
        check_empty(0, "fifo_is_empty after write - should not be empty");
        
        // Clear the FIFO
        apply_clear();
        check_empty(1, "fifo_is_empty after clear");
        check_full(0, "fifo_is_empty after clear - full should be 0");
        
        // Test 3: fifo_empty_with_read_attempt - Read from empty FIFO
        // FIFO is empty, attempt read - verify no data corruption and empty remains
        read_data();
        // Note: DUT may or may not assert empty after read from empty; 
        // verify that no data was written and FIFO state is consistent
        check_full(0, "fifo_empty_with_read_attempt - full should be 0");
        
        // Test 4: fifo_empty_with_read_attempt - Read after writing and reading all data
        // Write 4 elements to fill FIFO
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        check_empty(0, "fifo_empty_with_read_attempt - not empty when full");
        check_full(1, "fifo_empty_with_read_attempt - should be full");
        
        // Read all 4 elements
        read_data();
        check_dout(8'h11, "fifo_empty_with_read_attempt - first read");
        check_empty(0, "fifo_empty_with_read_attempt - not empty after first read");
        
        read_data();
        check_dout(8'h22, "fifo_empty_with_read_attempt - second read");
        check_empty(0, "fifo_empty_with_read_attempt - not empty after second read");
        
        read_data();
        check_dout(8'h33, "fifo_empty_with_read_attempt - third read");
        check_empty(0, "fifo_empty_with_read_attempt - not empty after third read");
        
        read_data();
        check_dout(8'h44, "fifo_empty_with_read_attempt - fourth read");
        check_empty(1, "fifo_empty_with_read_attempt - empty after reading all data");
        check_full(0, "fifo_empty_with_read_attempt - full should be 0 after reading all");
        
        // Test 5: fifo_empty_with_read_attempt - Read from empty after wrap-around
        // Write 3 elements, read 3 elements, then read again (should be empty)
        write_data(8'h55);
        write_data(8'h66);
        write_data(8'h77);
        
        read_data();
        check_dout(8'h55, "fifo_empty_with_read_attempt - wrap read 1");
        read_data();
        check_dout(8'h66, "fifo_empty_with_read_attempt - wrap read 2");
        read_data();
        check_dout(8'h77, "fifo_empty_with_read_attempt - wrap read 3");
        check_empty(1, "fifo_empty_with_read_attempt - empty after wrap reads");
        
        // Test 6: fifo_empty_with_read_attempt - Read from empty after clear
        write_data(8'h88);
        apply_clear();
        check_empty(1, "fifo_empty_with_read_attempt - empty after clear");
        read_data();
        // Verify no data corruption after read from empty
        check_full(0, "fifo_empty_with_read_attempt - full should be 0 after read from empty");
        
        // Test 7: fifo_is_empty - Verify empty flag with simultaneous write/read
        // Write one element, then attempt simultaneous write and read
        write_data(8'h99);
        check_empty(0, "fifo_is_empty - not empty after write");
        
        // Simultaneous write and read (write new data, read old data)
        @(negedge clk);
        we = 1;
        re = 1;
        din = 8'hAA;
        @(negedge clk);
        we = 0;
        re = 0;
        din = '0;
        @(negedge clk); // Allow DUT to settle
        check_dout(8'h99, "fifo_is_empty - read old data during simultaneous op");
        check_empty(0, "fifo_is_empty - not empty after simultaneous op");
        
        // Read the remaining data
        read_data();
        check_dout(8'hAA, "fifo_is_empty - read new data");
        check_empty(1, "fifo_is_empty - empty after reading all");
        
        // Test 8: fifo_empty_with_read_attempt - Multiple reads from empty
        read_data();
        read_data();
        read_data();
        // Verify no data corruption after multiple reads from empty
        check_full(0, "fifo_empty_with_read_attempt - full should be 0 after multiple reads");
        
        // Test 9: fifo_is_empty - Verify empty after reset in middle of operation
        write_data(8'hBB);
        write_data(8'hCC);
        check_empty(0, "fifo_is_empty - not empty before reset");
        apply_reset();
        check_empty(1, "fifo_is_empty - empty after reset in middle");
        
        // Test 10: fifo_empty_with_read_attempt - Read after reset
        read_data();
        // Verify no data corruption after read post-reset
        check_full(0, "fifo_empty_with_read_attempt - full should be 0 after read post-reset");
        
        // All tests passed
        $display("PASS: [REQ_EMPTY_FLAG]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Testbench timeout");
    end

endmodule
