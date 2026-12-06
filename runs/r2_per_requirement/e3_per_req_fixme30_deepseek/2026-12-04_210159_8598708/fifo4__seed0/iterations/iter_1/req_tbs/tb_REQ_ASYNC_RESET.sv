`timescale 1ns/1ps

module tb_REQ_ASYNC_RESET;
    parameter dw = 8;
    
    // DUT signals
    logic clk;
    logic rst;
    logic clr;
    logic [dw:1] din;
    logic we;
    logic [dw:1] dout;
    logic re;
    logic full;
    logic empty;
    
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
    
    // Task to check reset state
    task check_reset_state;
        input string scenario;
        begin
            if (full !== 0) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s - full not cleared after reset", scenario);
            end
            if (empty !== 1) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s - empty not set after reset", scenario);
            end
            if (dout !== {dw{1'b0}}) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s - dout not zero after reset", scenario);
            end
        end
    endtask
    
    // Task to perform reset
    task perform_reset;
        begin
            @(negedge clk);
            rst = 0;
            @(posedge clk);
            #1;
            rst = 1;
            @(negedge clk);
        end
    endtask
    
    // Task to write data with verification
    task write_data;
        input [dw:1] data;
        begin
            @(negedge clk);
            din = data;
            we = 1;
            @(posedge clk);
            #1;
            we = 0;
            din = {dw{1'b0}};
            @(negedge clk);
        end
    endtask
    
    // Task to fill FIFO completely
    task fill_fifo;
        input [dw:1] data1, data2, data3, data4;
        begin
            write_data(data1);
            if (full !== 0) $fatal(1, "FAIL: [REQ_ASYNC_RESET] FIFO full after 1st write");
            write_data(data2);
            if (full !== 0) $fatal(1, "FAIL: [REQ_ASYNC_RESET] FIFO full after 2nd write");
            write_data(data3);
            if (full !== 0) $fatal(1, "FAIL: [REQ_ASYNC_RESET] FIFO full after 3rd write");
            write_data(data4);
            if (full !== 1) $fatal(1, "FAIL: [REQ_ASYNC_RESET] FIFO not full after 4th write");
            if (empty !== 0) $fatal(1, "FAIL: [REQ_ASYNC_RESET] FIFO empty when full");
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize signals
        rst = 1;
        clr = 0;
        din = {dw{1'b0}};
        we = 0;
        re = 0;
        
        // Wait for initial stabilization
        @(negedge clk);
        
        // Test 1: reset_asserted - Basic reset
        $display("Test: reset_asserted");
        fill_fifo(8'hAA, 8'hBB, 8'hCC, 8'hDD);
        
        // Perform reset
        perform_reset();
        
        // Check reset state
        check_reset_state("reset_asserted");
        
        // Test 2: reset_asserted_with_we - Reset with write enable active
        $display("Test: reset_asserted_with_we");
        fill_fifo(8'h11, 8'h22, 8'h33, 8'h44);
        
        // Assert reset while we is active
        @(negedge clk);
        rst = 0;
        we = 1;
        din = 8'hFF;
        @(posedge clk);
        #1;
        rst = 1;
        we = 0;
        din = {dw{1'b0}};
        @(negedge clk);
        
        // Check reset state
        check_reset_state("reset_asserted_with_we");
        
        // Test 3: reset_asserted_with_re - Reset with read enable active
        $display("Test: reset_asserted_with_re");
        fill_fifo(8'h55, 8'h66, 8'h77, 8'h88);
        
        // Assert reset while re is active
        @(negedge clk);
        rst = 0;
        re = 1;
        @(posedge clk);
        #1;
        rst = 1;
        re = 0;
        @(negedge clk);
        
        // Check reset state
        check_reset_state("reset_asserted_with_re");
        
        // Test 4: Verify FIFO works after reset
        $display("Test: FIFO operation after reset");
        write_data(8'hA5);
        if (empty !== 0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] FIFO should not be empty after write");
        end
        
        @(negedge clk);
        re = 1;
        @(posedge clk);
        #1;
        re = 0;
        @(negedge clk);
        
        if (dout !== 8'hA5) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] Data read after reset mismatch: expected 0xA5, got %h", dout);
        end
        
        if (empty !== 1) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] FIFO should be empty after read");
        end
        
        // All tests passed
        $display("PASS: [REQ_ASYNC_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] Testbench timeout");
    end
    
endmodule
