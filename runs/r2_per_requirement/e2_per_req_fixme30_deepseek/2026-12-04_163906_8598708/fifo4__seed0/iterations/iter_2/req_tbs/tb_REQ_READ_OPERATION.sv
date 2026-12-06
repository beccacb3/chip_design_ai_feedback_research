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
    endtask
    
    // Task to write data - properly synchronized
    task write_data(input [DW-1:0] data);
        @(negedge clk);
        we = 1;
        din = data;
        @(posedge clk);  // DUT samples on this edge
        @(negedge clk);
        we = 0;
        din = 0;
    endtask
    
    // Task to read data and check - properly synchronized
    task read_and_check(input [DW-1:0] expected_data, input string scenario);
        logic [DW-1:0] sampled_data;
        @(negedge clk);
        re = 1;
        @(posedge clk);  // DUT samples read on this edge
        sampled_data = dout;  // Sample dout at the same edge
        @(negedge clk);
        re = 0;
        if (sampled_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Expected %0h, got %0h", scenario, expected_data, sampled_data);
        end
    endtask
    
    // Task to check empty flag
    task check_empty(input string scenario);
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - FIFO should be empty", scenario);
        end
    endtask
    
    // Task to check full flag
    task check_full(input string scenario);
        if (!full) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - FIFO should be full", scenario);
        end
    endtask
    
    // Task to check not empty
    task check_not_empty(input string scenario);
        if (empty) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - FIFO should not be empty", scenario);
        end
    endtask
    
    // Task to check not full
    task check_not_full(input string scenario);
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
        check_empty("after reset");
        
        // Test 1: read_when_not_empty
        $display("Testing read_when_not_empty...");
        write_data(8'hA5);
        check_not_empty("after first write");
        check_not_full("after first write");
        read_and_check(8'hA5, "read_when_not_empty");
        check_empty("after reading only element");
        
        // Test 2: read_from_first_slot
        $display("Testing read_from_first_slot...");
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        check_not_empty("before first read");
        read_and_check(8'h11, "read_from_first_slot");
        check_not_empty("after first read");
        
        // Test 3: read_from_last_slot
        $display("Testing read_from_last_slot...");
        // Fill FIFO completely
        write_data(8'h44);
        write_data(8'h55);
        write_data(8'h66);
        check_full("after filling FIFO");
        
        // Read all elements to empty
        read_and_check(8'h22, "read second element");
        read_and_check(8'h33, "read third element");
        read_and_check(8'h44, "read fourth element");
        read_and_check(8'h55, "read fifth element");
        read_and_check(8'h66, "read sixth element");
        check_empty("after reading all elements");
        
        // Test 4: read_when_full
        $display("Testing read_when_full...");
        // Fill FIFO completely
        write_data(8'hAA);
        write_data(8'hBB);
        write_data(8'hCC);
        write_data(8'hDD);
        check_full("before read when full");
        
        // Read from full FIFO
        read_and_check(8'hAA, "read_when_full first");
        check_not_full("after read from full");
        check_not_empty("after read from full");
        
        // Read remaining elements
        read_and_check(8'hBB, "read_when_full second");
        read_and_check(8'hCC, "read_when_full third");
        read_and_check(8'hDD, "read_when_full fourth");
        check_empty("after reading all from full");
        
        // Test wrap-around behavior
        $display("Testing wrap-around behavior...");
        // Write 4 elements to fill
        write_data(8'h01);
        write_data(8'h02);
        write_data(8'h03);
        write_data(8'h04);
        check_full("before wrap-around test");
        
        // Read all 4 elements
        read_and_check(8'h01, "wrap-around read 1");
        read_and_check(8'h02, "wrap-around read 2");
        read_and_check(8'h03, "wrap-around read 3");
        read_and_check(8'h04, "wrap-around read 4");
        check_empty("after wrap-around reads");
        
        // Test read when empty (should not change dout)
        $display("Testing read when empty...");
        @(negedge clk);
        re = 1;
        @(posedge clk);
        @(negedge clk);
        re = 0;
        check_empty("after read when empty");
        
        // Test simultaneous write and read
        $display("Testing simultaneous write and read...");
        @(negedge clk);
        we = 1;
        din = 8'h77;
        re = 1;
        @(posedge clk);
        @(negedge clk);
        we = 0;
        re = 0;
        din = 0;
        check_not_empty("after simultaneous write/read");
        check_not_full("after simultaneous write/read");
        
        // Read the data back
        read_and_check(8'h77, "read after simultaneous write/read");
        check_empty("after final read");
        
        // Test clear operation
        $display("Testing clear operation...");
        write_data(8'h88);
        write_data(8'h99);
        check_not_empty("before clear");
        @(negedge clk);
        clr = 1;
        @(posedge clk);
        @(negedge clk);
        clr = 0;
        check_empty("after clear");
        
        // Final check - verify all tests passed
        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_READ_OPERATION] Testbench timeout");
    end

endmodule
