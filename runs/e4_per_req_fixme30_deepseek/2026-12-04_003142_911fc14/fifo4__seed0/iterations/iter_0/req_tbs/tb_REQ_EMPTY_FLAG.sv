`timescale 1ns/1ps

module tb_REQ_EMPTY_FLAG;
    parameter dw = 8;
    
    // DUT signals
    logic clk, rst, clr, we, re;
    logic [dw:1] din;
    logic [dw:1] dout;
    logic full, empty;
    
    // Testbench control
    int error_count = 0;
    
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
        we = 0;
        re = 0;
        din = '0;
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
        din = '0;
    endtask
    
    // Task to read data
    task read_data();
        @(negedge clk);
        re = 1;
        we = 0;
        din = '0;
        @(negedge clk);
        re = 0;
    endtask
    
    // Task to check empty flag
    task check_empty(input string scenario);
        if (empty !== 1) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] %s - empty flag not asserted when FIFO is empty", scenario);
        end
    endtask
    
    // Task to check not empty flag
    task check_not_empty(input string scenario);
        if (empty !== 0) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] %s - empty flag asserted when FIFO is not empty", scenario);
        end
    endtask
    
    // Task to check dout unchanged on empty read
    task check_dout_unchanged(input [dw:1] expected_dout, input string scenario);
        if (dout !== expected_dout) begin
            $fatal(1, "FAIL: [REQ_EMPTY_FLAG] %s - dout changed on empty read attempt", scenario);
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
        
        // Test 1: fifo_is_empty - Check empty flag after reset
        apply_reset();
        @(negedge clk);
        check_empty("after reset");
        
        // Test 2: fifo_is_empty - Check empty flag after clear
        apply_reset();
        // Write one item first
        write_data(8'hAA);
        @(negedge clk);
        check_not_empty("after write");
        // Now clear
        apply_clear();
        @(negedge clk);
        check_empty("after clear");
        
        // Test 3: fifo_is_empty - Check empty flag after writing and reading all items
        apply_reset();
        // Write 4 items to fill FIFO
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        @(negedge clk);
        check_not_empty("after filling FIFO");
        
        // Read all 4 items
        read_data();
        read_data();
        read_data();
        read_data();
        @(negedge clk);
        check_empty("after reading all items");
        
        // Test 4: fifo_empty_with_read_attempt - Read attempt on empty FIFO
        apply_reset();
        @(negedge clk);
        check_empty("before empty read attempt");
        
        // Capture dout before read attempt
        logic [dw:1] dout_before;
        dout_before = dout;
        
        // Attempt read on empty FIFO
        read_data();
        @(negedge clk);
        check_empty("after empty read attempt");
        check_dout_unchanged(dout_before, "empty read attempt");
        
        // Test 5: fifo_empty_with_read_attempt - Multiple read attempts on empty FIFO
        apply_reset();
        @(negedge clk);
        check_empty("before multiple empty read attempts");
        
        dout_before = dout;
        // Multiple read attempts
        read_data();
        read_data();
        read_data();
        @(negedge clk);
        check_empty("after multiple empty read attempts");
        check_dout_unchanged(dout_before, "multiple empty read attempts");
        
        // Test 6: fifo_is_empty - Empty flag after write then read cycle
        apply_reset();
        // Write one item
        write_data(8'h55);
        @(negedge clk);
        check_not_empty("after single write");
        
        // Read it back
        read_data();
        @(negedge clk);
        check_empty("after write-read cycle");
        
        // Test 7: fifo_is_empty - Empty flag after partial fill and drain
        apply_reset();
        // Write 2 items
        write_data(8'h66);
        write_data(8'h77);
        @(negedge clk);
        check_not_empty("after writing 2 items");
        
        // Read 1 item
        read_data();
        @(negedge clk);
        check_not_empty("after reading 1 of 2 items");
        
        // Read last item
        read_data();
        @(negedge clk);
        check_empty("after draining FIFO");
        
        // Test 8: fifo_empty_with_read_attempt - Read attempt after clear
        apply_reset();
        // Write and then clear
        write_data(8'h88);
        apply_clear();
        @(negedge clk);
        check_empty("after clear with data");
        
        dout_before = dout;
        read_data();
        @(negedge clk);
        check_empty("after read attempt post-clear");
        check_dout_unchanged(dout_before, "read attempt post-clear");
        
        // Test 9: fifo_is_empty - Empty flag after reset with pending operations
        apply_reset();
        // Write 3 items
        write_data(8'h99);
        write_data(8'hAA);
        write_data(8'hBB);
        @(negedge clk);
        check_not_empty("after writing 3 items");
        
        // Reset while data exists
        apply_reset();
        @(negedge clk);
        check_empty("after reset with data present");
        
        // Test 10: fifo_empty_with_read_attempt - Read attempt after reset
        apply_reset();
        @(negedge clk);
        check_empty("before read attempt after reset");
        
        dout_before = dout;
        read_data();
        @(negedge clk);
        check_empty("after read attempt post-reset");
        check_dout_unchanged(dout_before, "read attempt post-reset");
        
        // Test 11: fifo_is_empty - Empty flag after write, read, write, read pattern
        apply_reset();
        write_data(8'hCC);
        read_data();
        write_data(8'hDD);
        read_data();
        @(negedge clk);
        check_empty("after alternating write-read pattern");
        
        // Test 12: fifo_empty_with_read_attempt - Read attempt when FIFO becomes empty from full
        apply_reset();
        // Fill FIFO completely
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        @(negedge clk);
        check_not_empty("FIFO full but not empty");
        
        // Read all items to empty
        read_data();
        read_data();
        read_data();
        read_data();
        @(negedge clk);
        check_empty("FIFO empty after full drain");
        
        dout_before = dout;
        read_data();
        @(negedge clk);
        check_empty("after read attempt on drained FIFO");
        check_dout_unchanged(dout_before, "read attempt on drained FIFO");
        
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
