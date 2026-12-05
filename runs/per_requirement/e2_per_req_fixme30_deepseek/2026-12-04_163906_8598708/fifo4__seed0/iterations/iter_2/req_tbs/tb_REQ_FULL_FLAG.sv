`timescale 1ns/1ps

module tb_REQ_FULL_FLAG;
    parameter DW = 8;
    
    // DUT signals
    logic clk;
    logic rst;
    logic clr;
    logic [DW-1:0] din;
    logic we;
    logic [DW-1:0] dout;
    logic re;
    logic full;
    logic empty;
    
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
    
    // Task to apply reset
    task apply_reset();
        rst = 0;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;
        @(negedge clk);
        rst = 1;
        @(negedge clk);
    endtask
    
    // Task to write data - drives at negedge, samples at posedge
    task write_data(input [DW-1:0] data);
        @(negedge clk);
        din = data;
        we = 1;
        re = 0;
        @(posedge clk);  // DUT samples
        #1;  // Small delay for combinational outputs to settle
        @(negedge clk);
        we = 0;
        din = 0;
    endtask
    
    // Task to read data - drives at negedge, samples at posedge
    task read_data();
        @(negedge clk);
        re = 1;
        we = 0;
        @(posedge clk);  // DUT samples
        #1;  // Small delay for combinational outputs to settle
        @(negedge clk);
        re = 0;
    endtask
    
    // Task to check full flag
    task check_full(input expected, input string scenario);
        if (full !== expected) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] %s: full = %b, expected %b", scenario, full, expected);
        end
    endtask
    
    // Task to check empty flag
    task check_empty(input expected, input string scenario);
        if (empty !== expected) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] %s: empty = %b, expected %b", scenario, empty, expected);
        end
    endtask
    
    // Task to check dout
    task check_dout(input [DW-1:0] expected, input string scenario);
        if (dout !== expected) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] %s: dout = %h, expected %h", scenario, dout, expected);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 1;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;
        
        // Apply reset
        apply_reset();
        
        // Test 1: fifo_is_full - Fill FIFO completely and verify full flag
        $display("Test 1: fifo_is_full - Fill FIFO to full state");
        
        // Initially empty
        check_empty(1, "initial state");
        check_full(0, "initial state");
        
        // Write 4 elements to fill FIFO
        write_data(8'h11);
        check_empty(0, "after first write");
        check_full(0, "after first write");
        
        write_data(8'h22);
        check_empty(0, "after second write");
        check_full(0, "after second write");
        
        write_data(8'h33);
        check_empty(0, "after third write");
        check_full(0, "after third write");
        
        write_data(8'h44);
        check_empty(0, "after fourth write");
        check_full(1, "fifo_is_full - after filling 4 elements");
        
        // Verify data can be read back correctly
        read_data();
        check_dout(8'h11, "read first element");
        check_full(0, "after first read from full");
        
        read_data();
        check_dout(8'h22, "read second element");
        check_full(0, "after second read from full");
        
        read_data();
        check_dout(8'h33, "read third element");
        check_full(0, "after third read from full");
        
        read_data();
        check_dout(8'h44, "read fourth element");
        check_empty(1, "after reading all elements");
        check_full(0, "after reading all elements");
        
        // Test 2: fifo_full_with_write_attempt - Attempt write when full
        $display("Test 2: fifo_full_with_write_attempt - Write attempt when full");
        
        // Fill FIFO again
        write_data(8'hAA);
        write_data(8'hBB);
        write_data(8'hCC);
        write_data(8'hDD);
        
        // Verify full
        check_full(1, "fifo_full_with_write_attempt - FIFO is full");
        
        // Attempt write when full - should be ignored
        @(negedge clk);
        din = 8'hEE;
        we = 1;
        re = 0;
        @(posedge clk);  // DUT samples, but should ignore due to full
        #1;
        @(negedge clk);
        we = 0;
        din = 0;
        
        // Full flag should remain asserted
        check_full(1, "fifo_full_with_write_attempt - after write attempt when full");
        
        // Read one element to verify data integrity
        read_data();
        check_dout(8'hAA, "fifo_full_with_write_attempt - first element after write attempt");
        check_full(0, "fifo_full_with_write_attempt - after read");
        
        // Read remaining elements
        read_data();
        check_dout(8'hBB, "fifo_full_with_write_attempt - second element");
        
        read_data();
        check_dout(8'hCC, "fifo_full_with_write_attempt - third element");
        
        read_data();
        check_dout(8'hDD, "fifo_full_with_write_attempt - fourth element");
        check_empty(1, "fifo_full_with_write_attempt - FIFO empty after reads");
        
        // Test 3: Verify full flag behavior with mixed operations
        $display("Test 3: Mixed operations - verify full flag transitions");
        
        // Write 3 elements
        write_data(8'h01);
        write_data(8'h02);
        write_data(8'h03);
        check_full(0, "mixed - after 3 writes");
        
        // Read 1 element
        read_data();
        check_dout(8'h01, "mixed - read first");
        check_full(0, "mixed - after 1 read");
        
        // Write 2 more elements to fill
        write_data(8'h04);
        write_data(8'h05);
        check_full(1, "mixed - FIFO full after filling");
        
        // Read 2 elements
        read_data();
        check_dout(8'h02, "mixed - read second");
        read_data();
        check_dout(8'h03, "mixed - read third");
        check_full(0, "mixed - after reading 2");
        
        // Write 1 more to fill again
        write_data(8'h06);
        check_full(1, "mixed - full again");
        
        // Read all remaining
        read_data();
        check_dout(8'h04, "mixed - read fourth");
        read_data();
        check_dout(8'h05, "mixed - read fifth");
        read_data();
        check_dout(8'h06, "mixed - read sixth");
        check_empty(1, "mixed - empty after all reads");
        
        // Test 4: Verify full flag with clear operation
        $display("Test 4: Clear operation resets full flag");
        
        // Fill FIFO
        write_data(8'h10);
        write_data(8'h20);
        write_data(8'h30);
        write_data(8'h40);
        check_full(1, "clear test - FIFO full");
        
        // Apply clear
        @(negedge clk);
        clr = 1;
        we = 0;
        re = 0;
        @(posedge clk);  // DUT samples clear
        #1;
        @(negedge clk);
        clr = 0;
        
        // Verify flags after clear
        check_full(0, "clear test - full flag cleared");
        check_empty(1, "clear test - empty flag set");
        
        // Test 5: Verify full flag with reset operation
        $display("Test 5: Reset operation resets full flag");
        
        // Fill FIFO
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        check_full(1, "reset test - FIFO full");
        
        // Apply reset
        apply_reset();
        
        // Verify flags after reset
        check_full(0, "reset test - full flag cleared");
        check_empty(1, "reset test - empty flag set");
        
        // Test 6: Verify full flag with simultaneous read/write when full
        $display("Test 6: Simultaneous read/write when full");
        
        // Fill FIFO
        write_data(8'h55);
        write_data(8'h66);
        write_data(8'h77);
        write_data(8'h88);
        check_full(1, "simultaneous - FIFO full");
        
        // Simultaneous read and write when full
        @(negedge clk);
        din = 8'h99;
        we = 1;
        re = 1;
        @(posedge clk);  // DUT samples both
        #1;
        @(negedge clk);
        we = 0;
        re = 0;
        din = 0;
        
        // After simultaneous read/write, FIFO should still be full
        check_full(1, "simultaneous - still full after read/write");
        
        // Read all elements to verify data
        read_data();
        check_dout(8'h66, "simultaneous - first element");
        read_data();
        check_dout(8'h77, "simultaneous - second element");
        read_data();
        check_dout(8'h88, "simultaneous - third element");
        read_data();
        check_dout(8'h99, "simultaneous - fourth element (new data)");
        check_empty(1, "simultaneous - empty after all reads");
        
        // All tests passed
        $display("PASS: [REQ_FULL_FLAG]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_FULL_FLAG] Testbench timeout");
    end

endmodule
