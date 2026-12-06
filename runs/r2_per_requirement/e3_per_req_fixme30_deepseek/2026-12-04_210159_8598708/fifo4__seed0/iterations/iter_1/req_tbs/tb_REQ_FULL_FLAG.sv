`timescale 1ns/1ps

module tb_REQ_FULL_FLAG;
    parameter dw = 8;
    
    // DUT signals
    logic clk, rst, clr, we, re;
    logic [dw-1:0] din;
    logic [dw-1:0] dout;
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
    
    // Task to reset DUT
    task reset_dut();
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
    
    // Task to write data (only if not full)
    task write_data(input [dw-1:0] data);
        begin
            @(negedge clk);
            if (!full) begin
                we = 1;
                din = data;
                @(negedge clk);
                we = 0;
                din = 0;
            end else begin
                // Attempt write when full - should be ignored
                we = 1;
                din = data;
                @(negedge clk);
                we = 0;
                din = 0;
            end
        end
    endtask
    
    // Task to read data
    task read_data();
        begin
            @(negedge clk);
            re = 1;
            @(negedge clk);
            re = 0;
        end
    endtask
    
    // Task to check full flag
    task check_full(input expected, input string scenario);
        begin
            @(posedge clk);
            #1;
            if (full !== expected) begin
                $fatal(1, "FAIL: [REQ_FULL_FLAG] %s: full = %b, expected %b", scenario, full, expected);
            end
        end
    endtask
    
    // Task to check empty flag
    task check_empty(input expected, input string scenario);
        begin
            @(posedge clk);
            #1;
            if (empty !== expected) begin
                $fatal(1, "FAIL: [REQ_FULL_FLAG] %s: empty = %b, expected %b", scenario, empty, expected);
            end
        end
    endtask
    
    // Task to check data output
    task check_dout(input [dw-1:0] expected, input string scenario);
        begin
            @(posedge clk);
            #1;
            if (dout !== expected) begin
                $fatal(1, "FAIL: [REQ_FULL_FLAG] %s: dout = %h, expected %h", scenario, dout, expected);
            end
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
        
        // Reset DUT
        reset_dut();
        
        // Test 1: fifo_is_full - Fill FIFO completely and verify full flag
        $display("Test 1: fifo_is_full - Fill FIFO and check full flag");
        
        // Write 4 elements to fill FIFO
        write_data(8'h11);
        check_empty(0, "After first write");
        check_full(0, "After first write");
        
        write_data(8'h22);
        check_full(0, "After second write");
        
        write_data(8'h33);
        check_full(0, "After third write");
        
        write_data(8'h44);
        check_full(1, "After fourth write - FIFO should be full");
        check_empty(0, "FIFO full but not empty");
        
        // Test 2: fifo_full_with_write_attempt - Attempt write when full
        $display("Test 2: fifo_full_with_write_attempt - Attempt write when full");
        
        // Try to write when full - should not affect FIFO
        write_data(8'h55);
        check_full(1, "After write attempt when full - should remain full");
        
        // Read one element to make space
        read_data();
        check_dout(8'h11, "First read data");
        check_full(0, "After read - FIFO no longer full");
        check_empty(0, "FIFO not empty after read");
        
        // Write one element to fill again
        write_data(8'h66);
        check_full(1, "After write - FIFO full again");
        
        // Read all elements to empty
        read_data();
        check_dout(8'h22, "Second read data");
        read_data();
        check_dout(8'h33, "Third read data");
        read_data();
        check_dout(8'h44, "Fourth read data");
        read_data();
        check_dout(8'h66, "Fifth read data");
        check_empty(1, "After reading all - FIFO empty");
        check_full(0, "Empty FIFO not full");
        
        // Test 3: Verify full flag behavior with mixed operations
        $display("Test 3: Mixed operations - verify full flag transitions");
        
        // Fill FIFO
        write_data(8'hAA);
        write_data(8'hBB);
        write_data(8'hCC);
        write_data(8'hDD);
        check_full(1, "FIFO full after 4 writes");
        
        // Read one, write one - should remain full
        read_data();
        check_dout(8'hAA, "Read after fill");
        check_full(0, "After read - not full");
        write_data(8'hEE);
        check_full(1, "After write - full again");
        
        // Read two, write one - should not be full
        read_data();
        check_dout(8'hBB, "Read after write");
        read_data();
        check_dout(8'hCC, "Read after write 2");
        check_full(0, "After two reads - not full");
        write_data(8'hFF);
        check_full(0, "After one write - not full");
        
        // Test 4: Verify full flag after clear
        $display("Test 4: Clear operation resets full flag");
        
        // Clear the FIFO
        @(negedge clk);
        clr = 1;
        @(negedge clk);
        clr = 0;
        check_full(0, "After clear - not full");
        check_empty(1, "After clear - empty");
        
        // Test 5: Verify full flag after reset
        $display("Test 5: Reset operation resets full flag");
        
        // Fill FIFO again
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        check_full(1, "FIFO full before reset");
        
        // Reset
        reset_dut();
        check_full(0, "After reset - not full");
        check_empty(1, "After reset - empty");
        
        // Test 6: Edge case - write when full should not change full flag
        $display("Test 6: Write when full - full flag remains asserted");
        
        // Fill FIFO
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        check_full(1, "FIFO full");
        
        // Attempt write when full
        write_data(8'h55);
        check_full(1, "Full flag remains set after write attempt when full");
        
        // Verify data integrity - read all and check
        read_data();
        check_dout(8'h11, "Data integrity check 1");
        read_data();
        check_dout(8'h22, "Data integrity check 2");
        read_data();
        check_dout(8'h33, "Data integrity check 3");
        read_data();
        check_dout(8'h44, "Data integrity check 4");
        
        // Test 7: Verify full flag with simultaneous read/write
        $display("Test 7: Simultaneous read/write when full");
        
        // Fill FIFO
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        check_full(1, "FIFO full");
        
        // Simultaneous read and write when full
        @(negedge clk);
        we = 1;
        re = 1;
        din = 8'h55;
        @(negedge clk);
        we = 0;
        re = 0;
        din = 0;
        check_full(1, "Full flag remains set after simultaneous read/write when full");
        
        // Read remaining data
        read_data();
        check_dout(8'h22, "Data after simultaneous op 1");
        read_data();
        check_dout(8'h33, "Data after simultaneous op 2");
        read_data();
        check_dout(8'h44, "Data after simultaneous op 3");
        read_data();
        check_dout(8'h55, "Data after simultaneous op 4");
        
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
