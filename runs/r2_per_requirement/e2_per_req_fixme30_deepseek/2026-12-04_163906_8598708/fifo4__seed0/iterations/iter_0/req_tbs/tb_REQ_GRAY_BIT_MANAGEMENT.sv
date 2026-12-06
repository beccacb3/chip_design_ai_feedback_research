`timescale 1ns/1ps

module tb_REQ_GRAY_BIT_MANAGEMENT;
    // Parameters
    parameter DW = 8;
    
    // DUT signals
    logic clk, rst, clr, we, re;
    logic [DW-1:0] din, dout;
    logic full, empty;
    
    // Testbench control
    int error_count = 0;
    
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
    
    // Task to apply clear
    task apply_clear();
        rst = 1;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;
        @(negedge clk);
        clr = 1;
        @(posedge clk);
        @(negedge clk);
        clr = 0;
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
    endtask
    
    // Task to read data
    task read_data();
        @(negedge clk);
        re = 1;
        we = 0;
        @(posedge clk);
        @(negedge clk);
        re = 0;
    endtask
    
    // Test 1: gray_bit_cleared_on_read
    task test_gray_bit_cleared_on_read();
        logic [DW-1:0] expected_dout;
        
        $display("Starting test: gray_bit_cleared_on_read");
        apply_reset();
        
        // Fill FIFO to make it full (write 4 elements)
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        
        // Check FIFO is full
        @(negedge clk);
        if (!full) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be full after 4 writes");
        end
        
        // Read one element - this should clear the gray bit
        expected_dout = 8'h11;
        read_data();
        
        // Check dout
        @(negedge clk);
        if (dout !== expected_dout) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Read data mismatch. Expected %h, got %h", expected_dout, dout);
        end
        
        // After reading, FIFO should not be full and not empty
        if (full) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after read");
        end
        if (empty) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after read");
        end
        
        // Read remaining elements to empty the FIFO
        read_data(); // reads 0x22
        read_data(); // reads 0x33
        read_data(); // reads 0x44
        
        // Check FIFO is empty
        @(negedge clk);
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after reading all elements");
        end
        
        $display("PASS: gray_bit_cleared_on_read");
    endtask
    
    // Test 2: gray_bit_cleared_on_reset
    task test_gray_bit_cleared_on_reset();
        $display("Starting test: gray_bit_cleared_on_reset");
        apply_reset();
        
        // Fill FIFO partially
        write_data(8'hAA);
        write_data(8'hBB);
        
        // Apply reset
        apply_reset();
        
        // Check FIFO is empty after reset
        @(negedge clk);
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after reset");
        end
        if (full) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after reset");
        end
        
        // Verify we can write after reset
        write_data(8'hCC);
        @(negedge clk);
        if (empty) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after write post-reset");
        end
        
        $display("PASS: gray_bit_cleared_on_reset");
    endtask
    
    // Test 3: gray_bit_cleared_on_clear
    task test_gray_bit_cleared_on_clear();
        $display("Starting test: gray_bit_cleared_on_clear");
        apply_reset();
        
        // Fill FIFO to make it full
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        
        // Check FIFO is full
        @(negedge clk);
        if (!full) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be full before clear");
        end
        
        // Apply clear
        apply_clear();
        
        // Check FIFO is empty after clear
        @(negedge clk);
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after clear");
        end
        if (full) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after clear");
        end
        
        // Verify we can write after clear
        write_data(8'h55);
        @(negedge clk);
        if (empty) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after write post-clear");
        end
        
        $display("PASS: gray_bit_cleared_on_clear");
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 1;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;
        
        // Wait for initial clock
        @(negedge clk);
        
        // Run tests
        test_gray_bit_cleared_on_read();
        test_gray_bit_cleared_on_reset();
        test_gray_bit_cleared_on_clear();
        
        // All tests passed
        $display("PASS: [REQ_GRAY_BIT_MANAGEMENT]");
        $finish;
    end
    
    // Timeout protection
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Testbench timeout");
    end

endmodule
