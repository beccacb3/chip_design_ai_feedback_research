`timescale 1ns/1ps

module tb_REQ_CLEAR_OPERATION;
    parameter DW = 8;
    
    // DUT signals
    logic clk;
    logic rst;
    logic clr;
    logic [DW-1:0] din;
    logic we;
    logic [DW-1:0] dout;
    logic re;
    logic full;
    logic empty;
    
    // Testbench control
    integer test_count;
    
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
        begin
            rst = 0;
            clr = 0;
            we = 0;
            re = 0;
            din = 0;
            @(posedge clk);
            #1;
            rst = 1;
            @(posedge clk);
            #1;
        end
    endtask
    
    // Task to write data
    task write_data(input [DW-1:0] data);
        begin
            @(posedge clk);
            #1;
            we = 1;
            din = data;
            @(posedge clk);
            #1;
            we = 0;
            din = 0;
        end
    endtask
    
    // Task to read data and check value
    task read_and_check(input [DW-1:0] expected_data, input string scenario);
        begin
            @(posedge clk);
            #1;
            re = 1;
            @(posedge clk);
            #1;
            re = 0;
            if (dout !== expected_data) begin
                $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: Data read mismatch. Expected %h, got %h", scenario, expected_data, dout);
            end
        end
    endtask
    
    // Task to check empty state
    task check_empty_state(input string scenario);
        begin
            if (empty !== 1) begin
                $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: FIFO should be empty after clear", scenario);
            end
            if (full !== 0) begin
                $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: FIFO should not be full after clear", scenario);
            end
        end
    endtask
    
    // Task to apply clear
    task apply_clear();
        begin
            @(posedge clk);
            #1;
            clr = 1;
            @(posedge clk);
            #1;
            clr = 0;
        end
    endtask
    
    // Task to verify clear operation
    task check_clear_operation(input string scenario);
        begin
            // Apply clear
            apply_clear();
            
            // Check empty state
            check_empty_state(scenario);
            
            // Verify we can write after clear
            write_data(8'hA5);
            if (empty !== 0) begin
                $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: FIFO should not be empty after write", scenario);
            end
            
            // Read and verify data
            read_and_check(8'hA5, scenario);
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Initialize signals
        rst = 1;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;
        
        // Apply reset
        apply_reset();
        
        // Test 1: clear_asserted - Clear when FIFO is empty
        test_count++;
        $display("Test %0d: clear_asserted", test_count);
        check_clear_operation("clear_asserted");
        
        // Test 2: clear_asserted_with_we - Clear when write is asserted
        test_count++;
        $display("Test %0d: clear_asserted_with_we", test_count);
        
        // Fill FIFO partially
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        
        // Apply clear with write enable
        @(posedge clk);
        #1;
        clr = 1;
        we = 1;
        din = 8'hFF;
        @(posedge clk);
        #1;
        clr = 0;
        we = 0;
        din = 0;
        
        // Check empty state
        check_empty_state("clear_asserted_with_we");
        
        // Verify we can write after clear
        write_data(8'h44);
        if (empty !== 0) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] clear_asserted_with_we: FIFO should not be empty after write");
        end
        
        // Read and verify data
        read_and_check(8'h44, "clear_asserted_with_we");
        
        // Test 3: clear_asserted_with_re - Clear when read is asserted
        test_count++;
        $display("Test %0d: clear_asserted_with_re", test_count);
        
        // Fill FIFO partially
        write_data(8'h55);
        write_data(8'h66);
        write_data(8'h77);
        
        // Apply clear with read enable
        @(posedge clk);
        #1;
        clr = 1;
        re = 1;
        @(posedge clk);
        #1;
        clr = 0;
        re = 0;
        
        // Check empty state
        check_empty_state("clear_asserted_with_re");
        
        // Verify we can write after clear
        write_data(8'h88);
        if (empty !== 0) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] clear_asserted_with_re: FIFO should not be empty after write");
        end
        
        // Read and verify data
        read_and_check(8'h88, "clear_asserted_with_re");
        
        // Additional test: Clear when FIFO is full
        test_count++;
        $display("Test %0d: clear_when_full", test_count);
        
        // Fill FIFO completely
        write_data(8'h01);
        write_data(8'h02);
        write_data(8'h03);
        write_data(8'h04);
        
        if (full !== 1) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] clear_when_full: FIFO should be full before clear");
        end
        
        // Apply clear
        apply_clear();
        
        // Check empty state
        check_empty_state("clear_when_full");
        
        // Verify we can write after clear
        write_data(8'h99);
        if (empty !== 0) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] clear_when_full: FIFO should not be empty after write");
        end
        
        // Read and verify data
        read_and_check(8'h99, "clear_when_full");
        
        // Additional test: Clear with both we and re asserted
        test_count++;
        $display("Test %0d: clear_with_we_re", test_count);
        
        // Fill FIFO partially
        write_data(8'hAA);
        write_data(8'hBB);
        
        // Apply clear with both we and re
        @(posedge clk);
        #1;
        clr = 1;
        we = 1;
        re = 1;
        din = 8'hCC;
        @(posedge clk);
        #1;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;
        
        // Check empty state
        check_empty_state("clear_with_we_re");
        
        // Verify we can write after clear
        write_data(8'hDD);
        if (empty !== 0) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] clear_with_we_re: FIFO should not be empty after write");
        end
        
        // Read and verify data
        read_and_check(8'hDD, "clear_with_we_re");
        
        // All tests passed
        $display("PASS: [REQ_CLEAR_OPERATION]");
        $finish;
    end
    
endmodule
