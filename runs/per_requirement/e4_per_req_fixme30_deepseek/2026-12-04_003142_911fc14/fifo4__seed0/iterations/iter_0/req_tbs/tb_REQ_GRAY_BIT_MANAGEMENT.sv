`timescale 1ns/1ps

module tb_REQ_GRAY_BIT_MANAGEMENT;
    parameter dw = 8;
    
    // DUT signals
    logic clk, rst, clr;
    logic [dw:1] din;
    logic we, re;
    logic [dw:1] dout;
    logic full, empty;
    
    // Test control
    int error_count = 0;
    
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
        re = 0;
        @(negedge clk);
        we = 0;
        din = 0;
    endtask
    
    // Task to read data
    task read_data();
        @(negedge clk);
        re = 1;
        we = 0;
        @(negedge clk);
        re = 0;
    endtask
    
    // Task to fill FIFO completely
    task fill_fifo();
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
    endtask
    
    // Test: gray_bit_cleared_on_read
    task test_gray_bit_cleared_on_read();
        $display("Testing gray_bit_cleared_on_read...");
        
        apply_reset();
        
        // Fill FIFO to make it full (gb should be set)
        fill_fifo();
        
        // Check FIFO is full
        @(negedge clk);
        if (!full) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be full after filling 4 entries");
        end
        
        // Read one entry - this should clear gb
        read_data();
        
        // After read, FIFO should not be full and not empty
        @(negedge clk);
        if (full) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after read");
        end
        if (empty) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after read from full state");
        end
        
        // Read remaining entries to empty the FIFO
        read_data();
        read_data();
        read_data();
        
        // FIFO should be empty now
        @(negedge clk);
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after reading all entries");
        end
        
        $display("PASS: gray_bit_cleared_on_read");
    endtask
    
    // Test: gray_bit_cleared_on_reset
    task test_gray_bit_cleared_on_reset();
        $display("Testing gray_bit_cleared_on_reset...");
        
        apply_reset();
        
        // Fill FIFO to make it full (gb should be set)
        fill_fifo();
        
        // Check FIFO is full
        @(negedge clk);
        if (!full) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be full before reset test");
        end
        
        // Apply reset
        apply_reset();
        
        // After reset, FIFO should be empty and gb cleared
        @(negedge clk);
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after reset");
        end
        if (full) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after reset");
        end
        
        // Verify we can write after reset
        write_data(8'hAA);
        @(negedge clk);
        if (empty) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after write following reset");
        end
        
        $display("PASS: gray_bit_cleared_on_reset");
    endtask
    
    // Test: gray_bit_cleared_on_clear
    task test_gray_bit_cleared_on_clear();
        $display("Testing gray_bit_cleared_on_clear...");
        
        apply_reset();
        
        // Fill FIFO to make it full (gb should be set)
        fill_fifo();
        
        // Check FIFO is full
        @(negedge clk);
        if (!full) begin
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be full before clear test");
        end
        
        // Apply clear
        apply_clear();
        
        // After clear, FIFO should be empty and gb cleared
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
            $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after write following clear");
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
        
        // Wait for initial reset
        @(negedge clk);
        apply_reset();
        
        // Run all tests
        test_gray_bit_cleared_on_read();
        test_gray_bit_cleared_on_reset();
        test_gray_bit_cleared_on_clear();
        
        // All tests passed
        $display("PASS: [REQ_GRAY_BIT_MANAGEMENT]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Testbench timeout");
    end

endmodule
