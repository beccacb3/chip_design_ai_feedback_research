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
    
    // Testbench control
    integer errors = 0;
    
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
            rst = 0;
            @(negedge clk);
            @(posedge clk);
            #1;
            rst = 1;
        end
    endtask
    
    // Task to write data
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
        end
    endtask
    
    // Task to read data
    task read_data;
        begin
            @(negedge clk);
            re = 1;
            @(posedge clk);
            #1;
            re = 0;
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
        // First fill FIFO to non-empty state
        write_data(8'hAA);
        write_data(8'hBB);
        write_data(8'hCC);
        write_data(8'hDD);
        
        // Verify FIFO is full
        if (full !== 1) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_asserted - FIFO should be full before reset");
        end
        
        // Perform reset
        perform_reset();
        
        // Check reset state
        check_reset_state("reset_asserted");
        
        // Test 2: reset_asserted_with_we - Reset with write enable active
        $display("Test: reset_asserted_with_we");
        // Fill FIFO again
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        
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
        
        // Check reset state
        check_reset_state("reset_asserted_with_we");
        
        // Test 3: reset_asserted_with_re - Reset with read enable active
        $display("Test: reset_asserted_with_re");
        // Fill FIFO again
        write_data(8'h55);
        write_data(8'h66);
        write_data(8'h77);
        write_data(8'h88);
        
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
        
        // Test 4: Verify FIFO works after reset
        $display("Test: FIFO operation after reset");
        // Write and read to verify functionality
        write_data(8'hA5);
        if (empty !== 0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] FIFO should not be empty after write");
        end
        
        @(negedge clk);
        re = 1;
        @(posedge clk);
        #1;
        re = 0;
        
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
