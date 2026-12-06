`timescale 1ns/1ps

// ===== Requirement Group: REQ_ASYNC_RESET =====
module tb_REQ_ASYNC_RESET;
    reg __req_done = 1'b0;
    parameter dw = 8;
    
    // DUT signals
    reg clk, rst, clr, we, re;
    reg [dw-1:0] din;
    wire [dw-1:0] dout;
    wire full, empty;
    
    // Test control
    integer test_count;
    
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
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to check reset state
    task check_reset_state;
        input [127:0] scenario_name;
        begin
            #1;
            if (full !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %0s - full should be 0 after reset, got %0b", scenario_name, full); end
            end
            if (empty !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %0s - empty should be 1 after reset, got %0b", scenario_name, empty); end
            end
        end
    endtask
    
    // Task to perform write operation
    task do_write;
        input [dw-1:0] data;
        begin
            @(negedge clk);
            we = 1;
            din = data;
            @(posedge clk);
            #1;
            we = 0;
            din = 0;
        end
    endtask
    
    // Task to perform read operation and return data
    task do_read;
        output [dw-1:0] read_data;
        begin
            @(negedge clk);
            re = 1;
            @(posedge clk);
            #1;
            read_data = dout;  // Capture data during read cycle
            re = 0;
        end
    endtask
    
    // Task to assert reset
    task assert_reset;
        begin
            @(negedge clk);
            rst = 0;
            @(posedge clk);
            #1;
            rst = 1;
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
        test_count = 0;
        
        // Wait for initial reset
        @(negedge clk);
        rst = 0;
        @(posedge clk);
        #1;
        rst = 1;
        
        // Test 1: reset_asserted - Basic reset check
        begin
            // Fill FIFO with some data first
            do_write(8'hAA);
            do_write(8'hBB);
            do_write(8'hCC);
            do_write(8'hDD);
            
            // Check FIFO is full
            #1;
            if (full !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_asserted - FIFO should be full before reset"); end
            end
            
            // Assert reset
            assert_reset();
            
            // Check reset state
            check_reset_state("reset_asserted");
            test_count = test_count + 1;
        end
        
        // Test 2: reset_asserted_with_we - Reset with write enable active
        begin
            // Fill FIFO partially
            do_write(8'h11);
            do_write(8'h22);
            
            // Assert reset while we is active
            @(negedge clk);
            rst = 0;
            we = 1;
            din = 8'hFF;
            @(posedge clk);
            #1;
            rst = 1;
            we = 0;
            din = 0;
            
            // Check reset state
            check_reset_state("reset_asserted_with_we");
            test_count = test_count + 1;
        end
        
        // Test 3: reset_asserted_with_re - Reset with read enable active
        begin
            // Fill FIFO with data
            do_write(8'h33);
            do_write(8'h44);
            do_write(8'h55);
            
            // Assert reset while re is active
            @(negedge clk);
            rst = 0;
            re = 1;
            @(posedge clk);
            #1;
            rst = 1;
            re = 0;
            
            // Check reset state
            check_reset_state("reset_asserted_with_re");
            test_count = test_count + 1;
        end
        
        // Test 4: Verify FIFO works correctly after reset
        begin
            reg [dw-1:0] read_data;
            
            // Write data after reset
            do_write(8'h66);
            
            // Check FIFO is not empty
            #1;
            if (empty !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] post_reset_operation - FIFO should not be empty after write"); end
            end
            
            // Read data back and capture during read
            do_read(read_data);
            
            // Check data
            if (read_data !== 8'h66) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] post_reset_operation - Expected dout=0x66, got %0h", read_data); end
            end
            
            // Check FIFO is empty after read
            #1;
            if (empty !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] post_reset_operation - FIFO should be empty after read"); end
            end
            test_count = test_count + 1;
        end
        
        // Test 5: Multiple resets
        begin
            // Fill FIFO
            do_write(8'h77);
            do_write(8'h88);
            
            // First reset
            assert_reset();
            check_reset_state("multiple_reset_1");
            
            // Write some data
            do_write(8'h99);
            
            // Second reset
            assert_reset();
            check_reset_state("multiple_reset_2");
            
            test_count = test_count + 1;
        end
        
        // Test 6: Reset during simultaneous read and write
        begin
            // Fill FIFO
            do_write(8'hAA);
            do_write(8'hBB);
            
            // Assert reset during simultaneous read/write
            @(negedge clk);
            rst = 0;
            we = 1;
            re = 1;
            din = 8'hCC;
            @(posedge clk);
            #1;
            rst = 1;
            we = 0;
            re = 0;
            din = 0;
            
            // Check reset state
            check_reset_state("reset_with_rd_wr");
            test_count = test_count + 1;
        end
        
        // Test 7: Reset with clr also active
        begin
            // Fill FIFO
            do_write(8'hDD);
            do_write(8'hEE);
            
            // Assert both reset and clear
            @(negedge clk);
            rst = 0;
            clr = 1;
            @(posedge clk);
            #1;
            rst = 1;
            clr = 0;
            
            // Check reset state
            check_reset_state("reset_with_clr");
            test_count = test_count + 1;
        end
        
        // Test 8: Reset timing - check at different clock edges
        begin
            // Fill FIFO
            do_write(8'hFF);
            do_write(8'h00);
            
            // Assert reset for multiple cycles
            @(negedge clk);
            rst = 0;
            repeat(3) @(posedge clk);
            #1;
            rst = 1;
            
            // Check reset state
            check_reset_state("reset_multiple_cycles");
            test_count = test_count + 1;
        end
        
        // All tests passed
        $display("PASS: [REQ_ASYNC_RESET]");
        $display("Total tests executed: %0d", test_count);
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_GRAY_BIT_MANAGEMENT =====
module tb_REQ_GRAY_BIT_MANAGEMENT;
    reg __req_done = 1'b0;
    parameter DW = 8;
    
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
    
    // Task to read data and check output
    task read_data_and_check(input [DW-1:0] expected);
        @(negedge clk);
        re = 1;
        we = 0;
        // Sample dout at the posedge while re is active
        @(posedge clk);
        if (dout !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Read data mismatch. Expected %h, got %h", expected, dout); end
        end
        @(negedge clk);
        re = 0;
    endtask
    
    // Test 1: gray_bit_cleared_on_read
    task test_gray_bit_cleared_on_read();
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be full after 4 writes"); end
        end
        
        // Read one element - this should clear the gray bit
        read_data_and_check(8'h11);
        
        // After reading, FIFO should not be full and not empty
        @(negedge clk);
        if (full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after read"); end
        end
        if (empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after read"); end
        end
        
        // Read remaining elements to empty the FIFO
        read_data_and_check(8'h22);
        read_data_and_check(8'h33);
        read_data_and_check(8'h44);
        
        // Check FIFO is empty
        @(negedge clk);
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after reading all elements"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after reset"); end
        end
        if (full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after reset"); end
        end
        
        // Verify we can write after reset
        write_data(8'hCC);
        @(negedge clk);
        if (empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after write post-reset"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be full before clear"); end
        end
        
        // Apply clear
        apply_clear();
        
        // Check FIFO is empty after clear
        @(negedge clk);
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after clear"); end
        end
        if (full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after clear"); end
        end
        
        // Verify we can write after clear
        write_data(8'h55);
        @(negedge clk);
        if (empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after write post-clear"); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout protection
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Testbench timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module fifo4_combined_tb;
    tb_REQ_ASYNC_RESET u_REQ_ASYNC_RESET();
    tb_REQ_GRAY_BIT_MANAGEMENT u_REQ_GRAY_BIT_MANAGEMENT();

    initial begin
        wait (u_REQ_ASYNC_RESET.__req_done && u_REQ_GRAY_BIT_MANAGEMENT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
