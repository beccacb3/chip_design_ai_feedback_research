`timescale 1ns/1ps

module tb_REQ_FULL_FLAG;
    parameter DW = 8;
    
    // DUT signals
    logic clk, rst, clr;
    logic [DW-1:0] din;
    logic we, re;
    logic [DW-1:0] dout;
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
    
    // Task to apply reset
    task apply_reset();
        rst = 0;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;
        @(negedge clk);
        rst = 1;
        @(posedge clk);
        @(negedge clk);
    endtask
    
    // Task to write data
    task write_data(input [DW-1:0] data);
        @(negedge clk);
        din = data;
        we = 1;
        re = 0;
        @(posedge clk);
        @(negedge clk);
        we = 0;
        din = 0;
    endtask
    
    // Task to read data - fixed timing
    task read_data();
        @(negedge clk);
        re = 1;
        we = 0;
        @(posedge clk);
        @(negedge clk);
        re = 0;
    endtask
    
    // Task to check full flag
    task check_full(input logic expected, input string scenario);
        if (full !== expected) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] %s - full flag mismatch. Expected: %0d, Actual: %0d", scenario, expected, full);
        end
    endtask
    
    // Task to check empty flag
    task check_empty(input logic expected, input string scenario);
        if (empty !== expected) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] %s - empty flag mismatch. Expected: %0d, Actual: %0d", scenario, expected, empty);
        end
    endtask
    
    // Task to check data output - fixed to sample after DUT update
    task check_dout(input [DW-1:0] expected, input string scenario);
        // Sample dout at negedge after the read operation has completed
        @(negedge clk);
        if (dout !== expected) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] %s - data output mismatch. Expected: %0h, Actual: %0h", scenario, expected, dout);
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
        
        // Test 1: fifo_is_full - Fill FIFO to full and verify full flag
        $display("Test 1: fifo_is_full - Filling FIFO to full");
        
        // Write 4 elements to fill the FIFO
        write_data(8'h11);
        check_full(0, "After first write");
        check_empty(0, "After first write");
        
        write_data(8'h22);
        check_full(0, "After second write");
        check_empty(0, "After second write");
        
        write_data(8'h33);
        check_full(0, "After third write");
        check_empty(0, "After third write");
        
        write_data(8'h44);
        check_full(1, "After fourth write - FIFO should be full");
        check_empty(0, "After fourth write - FIFO should not be empty");
        
        // Verify data can be read back correctly
        read_data();
        check_dout(8'h11, "First read after full");
        check_full(0, "After first read from full FIFO");
        check_empty(0, "After first read from full FIFO");
        
        read_data();
        check_dout(8'h22, "Second read after full");
        check_full(0, "After second read from full FIFO");
        check_empty(0, "After second read from full FIFO");
        
        read_data();
        check_dout(8'h33, "Third read after full");
        check_full(0, "After third read from full FIFO");
        check_empty(0, "After third read from full FIFO");
        
        read_data();
        check_dout(8'h44, "Fourth read after full");
        check_full(0, "After fourth read from full FIFO");
        check_empty(1, "After fourth read - FIFO should be empty");
        
        // Test 2: fifo_full_with_write_attempt - Attempt write when full
        $display("Test 2: fifo_full_with_write_attempt - Write attempt when full");
        
        // Fill FIFO again
        write_data(8'hAA);
        write_data(8'hBB);
        write_data(8'hCC);
        write_data(8'hDD);
        
        // Verify full flag is set
        check_full(1, "FIFO full before write attempt");
        
        // Attempt write when full - should be ignored
        @(negedge clk);
        din = 8'hEE;
        we = 1;
        re = 0;
        @(posedge clk);
        @(negedge clk);
        we = 0;
        din = 0;
        
        // Full flag should remain set
        check_full(1, "FIFO still full after write attempt");
        
        // Read back data to verify write was ignored
        read_data();
        check_dout(8'hAA, "First data after write attempt");
        check_full(0, "FIFO not full after read");
        
        read_data();
        check_dout(8'hBB, "Second data after write attempt");
        
        read_data();
        check_dout(8'hCC, "Third data after write attempt");
        
        read_data();
        check_dout(8'hDD, "Fourth data after write attempt");
        check_empty(1, "FIFO empty after reading all data");
        
        // Test 3: Verify full flag behavior with simultaneous read/write
        $display("Test 3: Full flag with simultaneous read/write");
        
        // Fill FIFO
        write_data(8'h01);
        write_data(8'h02);
        write_data(8'h03);
        write_data(8'h04);
        check_full(1, "FIFO full before simultaneous operation");
        
        // Simultaneous read and write when full
        @(negedge clk);
        din = 8'h05;
        we = 1;
        re = 1;
        @(posedge clk);
        @(negedge clk);
        we = 0;
        re = 0;
        din = 0;
        
        // Should remain full (one read, one write)
        check_full(1, "FIFO still full after simultaneous read/write");
        
        // Read all data to verify correct order
        read_data();
        check_dout(8'h02, "First read after simultaneous operation");
        
        read_data();
        check_dout(8'h03, "Second read after simultaneous operation");
        
        read_data();
        check_dout(8'h04, "Third read after simultaneous operation");
        
        read_data();
        check_dout(8'h05, "Fourth read after simultaneous operation");
        check_empty(1, "FIFO empty after reading all data");
        
        // Test 4: Verify full flag after clear
        $display("Test 4: Full flag after clear");
        
        // Fill FIFO
        write_data(8'h10);
        write_data(8'h20);
        write_data(8'h30);
        write_data(8'h40);
        check_full(1, "FIFO full before clear");
        
        // Apply clear
        @(negedge clk);
        clr = 1;
        we = 0;
        re = 0;
        @(posedge clk);
        @(negedge clk);
        clr = 0;
        
        // Verify flags after clear
        check_full(0, "FIFO not full after clear");
        check_empty(1, "FIFO empty after clear");
        
        // Test 5: Verify full flag after reset
        $display("Test 5: Full flag after reset");
        
        // Fill FIFO
        write_data(8'h55);
        write_data(8'h66);
        write_data(8'h77);
        write_data(8'h88);
        check_full(1, "FIFO full before reset");
        
        // Apply reset
        apply_reset();
        
        // Verify flags after reset
        check_full(0, "FIFO not full after reset");
        check_empty(1, "FIFO empty after reset");
        
        // Test 6: Verify full flag with partial fill and read
        $display("Test 6: Full flag with partial fill and read");
        
        // Write 2 elements
        write_data(8'hA1);
        write_data(8'hB2);
        check_full(0, "FIFO not full after 2 writes");
        check_empty(0, "FIFO not empty after 2 writes");
        
        // Read 1 element
        read_data();
        check_dout(8'hA1, "Read after partial fill");
        check_full(0, "FIFO not full after read");
        check_empty(0, "FIFO not empty after read");
        
        // Write 3 more elements to fill
        write_data(8'hC3);
        write_data(8'hD4);
        write_data(8'hE5);
        check_full(1, "FIFO full after filling");
        
        // Read all to verify
        read_data();
        check_dout(8'hB2, "First read after fill");
        read_data();
        check_dout(8'hC3, "Second read after fill");
        read_data();
        check_dout(8'hD4, "Third read after fill");
        read_data();
        check_dout(8'hE5, "Fourth read after fill");
        check_empty(1, "FIFO empty after reading all");
        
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
