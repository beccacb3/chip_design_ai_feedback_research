`timescale 1ns/1ps

module tb_REQ_CLEAR_OPERATION;
    parameter DW = 8;
    
    // DUT signals
    logic clk, rst, clr, we, re;
    logic [DW-1:0] din;
    logic [DW-1:0] dout;
    logic full, empty;
    
    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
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
        @(negedge clk);
    endtask
    
    // Task to check FIFO state after clear
    task check_clear_state(input string scenario);
        // Wait for clear to propagate through DUT sequential logic
        @(negedge clk);
        @(negedge clk);
        
        // Check empty and full flags after clear has fully propagated
        if (empty !== 1'b1)
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: empty not asserted after clear", scenario);
        if (full !== 1'b0)
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: full not deasserted after clear", scenario);
        
        // Verify FIFO is ready for new operations by writing and reading
        we = 1;
        din = 8'hA5;
        @(negedge clk);
        we = 0;
        
        // Check write was accepted
        if (empty !== 1'b0)
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: FIFO not writable after clear", scenario);
        
        // Read back the data
        re = 1;
        @(negedge clk);
        re = 0;
        
        // Check data readback
        if (dout !== 8'hA5)
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: data readback mismatch after clear (expected 0xA5, got 0x%02h)", scenario, dout);
        
        // Check FIFO is empty after read
        if (empty !== 1'b1)
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: FIFO not empty after read", scenario);
    endtask
    
    // Test scenario: clear_asserted
    task test_clear_asserted();
        $display("Testing clear_asserted scenario");
        apply_reset();
        
        // Fill FIFO with some data
        we = 1;
        din = 8'h11;
        @(negedge clk);
        din = 8'h22;
        @(negedge clk);
        din = 8'h33;
        @(negedge clk);
        din = 8'h44;
        @(negedge clk);
        we = 0;
        
        if (full !== 1'b1)
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] clear_asserted: FIFO not full before clear");
        
        // Assert clear
        clr = 1;
        @(negedge clk);
        clr = 0;
        
        check_clear_state("clear_asserted");
    endtask
    
    // Test scenario: clear_asserted_with_we
    task test_clear_asserted_with_we();
        $display("Testing clear_asserted_with_we scenario");
        apply_reset();
        
        // Fill FIFO partially
        we = 1;
        din = 8'h55;
        @(negedge clk);
        din = 8'h66;
        @(negedge clk);
        we = 0;
        
        // Assert clear and write simultaneously
        clr = 1;
        we = 1;
        din = 8'h77;
        @(negedge clk);
        clr = 0;
        we = 0;
        
        check_clear_state("clear_asserted_with_we");
    endtask
    
    // Test scenario: clear_asserted_with_re
    task test_clear_asserted_with_re();
        $display("Testing clear_asserted_with_re scenario");
        apply_reset();
        
        // Fill FIFO with data
        we = 1;
        din = 8'h88;
        @(negedge clk);
        din = 8'h99;
        @(negedge clk);
        we = 0;
        
        // Assert clear and read simultaneously
        clr = 1;
        re = 1;
        @(negedge clk);
        clr = 0;
        re = 0;
        
        check_clear_state("clear_asserted_with_re");
    endtask
    
    // Main test flow
    initial begin
        // Initialize signals
        rst = 1;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;
        
        // Run all test scenarios
        test_clear_asserted();
        test_clear_asserted_with_we();
        test_clear_asserted_with_re();
        
        // All tests passed
        $display("PASS: [REQ_CLEAR_OPERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] Testbench timeout");
    end

endmodule
