`timescale 1ns/1ps

module tb_REQ_READ_OPERATION;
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
    
    // Task to reset FIFO
    task reset_fifo();
        rst = 0;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;
        @(negedge clk);
        rst = 1;
        @(negedge clk);
        #1; // Allow outputs to settle
    endtask
    
    // Task to write data - drives at negedge, DUT samples at posedge
    task write_data(input [DW-1:0] data);
        @(negedge clk);
        we = 1;
        din = data;
        @(posedge clk);  // DUT samples write
        #1; // Allow internal state to update
        @(negedge clk);
        we = 0;
        din = 0;
        #1; // Allow outputs to settle
    endtask
    
    // Task to read data and check - properly synchronized
    task read_and_check(input [DW-1:0] expected_data, input string scenario);
        @(negedge clk);
        re = 1;
        @(posedge clk);  // DUT samples re and performs read
        #1; // Allow dout to update after read
        @(negedge clk);
        re = 0;
        #1; // Allow outputs to settle
        if (dout !== expected_data) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Expected %0d, got %0d", scenario, expected_data, dout);
        end
    endtask
    
    // Task to check empty flag
    task check_empty(input string scenario);
        @(negedge clk);
        #1;
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - FIFO should be empty", scenario);
        end
    endtask
    
    // Task to check not empty flag
    task check_not_empty(input string scenario);
        @(negedge clk);
        #1;
        if (empty) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - FIFO should not be empty", scenario);
        end
    endtask
    
    // Task to check full flag
    task check_full(input string scenario);
        @(negedge clk);
        #1;
        if (!full) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - FIFO should be full", scenario);
        end
    endtask
    
    // Task to check not full flag
    task check_not_full(input string scenario);
        @(negedge clk);
        #1;
        if (full) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - FIFO should not be full", scenario);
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
        
        // Reset the FIFO
        reset_fifo();
        check_empty("After reset");
        
        // Test 1: read_when_not_empty
        begin
            // Write one element
            write_data(8'hA5);
            check_not_empty("After write");
            check_not_full("After single write");
            
            // Read and verify
            read_and_check(8'hA5, "read_when_not_empty");
            check_empty("After read");
        end
        
        // Test 2: read_from_first_slot
        begin
            // Write multiple elements
            write_data(8'h11);
            write_data(8'h22);
            write_data(8'h33);
            check_not_empty("After multiple writes");
            
            // Read first element
            read_and_check(8'h11, "read_from_first_slot");
            check_not_empty("After first read");
        end
        
        // Test 3: read_from_last_slot
        begin
            // Write to fill FIFO
            write_data(8'h44);
            write_data(8'h55);
            write_data(8'h66);
            check_full("FIFO should be full");
            
            // Read all elements to empty
            read_and_check(8'h22, "read_from_last_slot - first");
            read_and_check(8'h33, "read_from_last_slot - second");
            read_and_check(8'h44, "read_from_last_slot - third");
            read_and_check(8'h55, "read_from_last_slot - fourth");
            read_and_check(8'h66, "read_from_last_slot - fifth");
            check_empty("After reading all");
        end
        
        // Test 4: read_when_full
        begin
            // Fill FIFO completely
            write_data(8'hAA);
            write_data(8'hBB);
            write_data(8'hCC);
            write_data(8'hDD);
            check_full("FIFO should be full");
            
            // Read when full
            read_and_check(8'hAA, "read_when_full - first");
            check_not_full("After read from full");
            check_not_empty("Should not be empty after read");
            
            // Read remaining
            read_and_check(8'hBB, "read_when_full - second");
            read_and_check(8'hCC, "read_when_full - third");
            read_and_check(8'hDD, "read_when_full - fourth");
            check_empty("After reading all from full");
        end
        
        // Test wrap-around behavior
        begin
            // Fill and empty multiple times to test wrap-around
            write_data(8'h01);
            write_data(8'h02);
            write_data(8'h03);
            write_data(8'h04);
            check_full("Wrap test - full");
            
            read_and_check(8'h01, "wrap_around - first");
            read_and_check(8'h02, "wrap_around - second");
            read_and_check(8'h03, "wrap_around - third");
            read_and_check(8'h04, "wrap_around - fourth");
            check_empty("Wrap test - empty");
            
            // Write again to test pointer wrap
            write_data(8'h05);
            write_data(8'h06);
            read_and_check(8'h05, "wrap_around - fifth");
            read_and_check(8'h06, "wrap_around - sixth");
            check_empty("After wrap test");
        end
        
        // Test read when empty (should not change state)
        begin
            check_empty("Before read when empty");
            @(negedge clk);
            re = 1;
            @(posedge clk);  // DUT samples re
            #1;
            @(negedge clk);
            re = 0;
            #1;
            check_empty("After read when empty");
        end
        
        // All tests passed
        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_READ_OPERATION] Testbench timeout");
    end

endmodule
