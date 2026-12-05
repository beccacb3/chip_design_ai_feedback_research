`timescale 1ns/1ps

module tb_REQ_ASYNC_RESET;
    parameter dw = 8;
    
    // DUT signals
    reg clk, rst, clr, we, re;
    reg [dw-1:0] din;
    wire [dw-1:0] dout;
    wire full, empty;
    
    // Expected values
    reg [dw-1:0] expected_dout;
    reg expected_full, expected_empty;
    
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
            #1; // Small delay for combinational logic
            if (full !== 0) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] %0s - full should be 0 after reset, got %0b", scenario_name, full);
            end
            if (empty !== 1) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] %0s - empty should be 1 after reset, got %0b", scenario_name, empty);
            end
            if (dout !== 0) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] %0s - dout should be 0 after reset, got %0h", scenario_name, dout);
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
    
    // Task to perform read operation
    task do_read;
        begin
            @(negedge clk);
            re = 1;
            @(posedge clk);
            #1;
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
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_asserted - FIFO should be full before reset");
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
            // Write data after reset
            do_write(8'h66);
            
            // Check FIFO is not empty
            #1;
            if (empty !== 0) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] post_reset_operation - FIFO should not be empty after write");
            end
            
            // Read data back
            do_read();
            
            // Check data
            #1;
            if (dout !== 8'h66) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] post_reset_operation - Expected dout=0x66, got %0h", dout);
            end
            
            // Check FIFO is empty after read
            if (empty !== 1) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] post_reset_operation - FIFO should be empty after read");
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] Testbench timeout");
    end
    
endmodule
