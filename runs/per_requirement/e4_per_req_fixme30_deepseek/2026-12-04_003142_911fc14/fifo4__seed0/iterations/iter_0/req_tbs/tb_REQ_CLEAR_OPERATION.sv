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
    
    // Task to read data
    task read_data();
        begin
            @(posedge clk);
            #1;
            re = 1;
            @(posedge clk);
            #1;
            re = 0;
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
    
    // Task to check clear operation
    task check_clear_operation(input string scenario);
        begin
            // Apply clear
            @(posedge clk);
            #1;
            clr = 1;
            @(posedge clk);
            #1;
            clr = 0;
            
            // Check empty state
            check_empty_state(scenario);
            
            // Verify we can write after clear
            write_data(8'hA5);
            if (empty !== 0) begin
                $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: FIFO should not be empty after write", scenario);
            end
            if (dout !== 8'hA5) begin
                $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: Data read mismatch after clear and write", scenario);
            end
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
        if (dout !== 8'h44) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] clear_asserted_with_we: Data read mismatch after clear and write");
        end
        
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
        if (dout !== 8'h88) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] clear_asserted_with_re: Data read mismatch after clear and write");
        end
        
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
        @(posedge clk);
        #1;
        clr = 1;
        @(posedge clk);
        #1;
        clr = 0;
        
        // Check empty state
        check_empty_state("clear_when_full");
        
        // Verify we can write after clear
        write_data(8'h99);
        if (empty !== 0) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] clear_when_full: FIFO should not be empty after write");
        end
        if (dout !== 8'h99) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] clear_when_full: Data read mismatch after clear and write");
        end
        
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
        if (dout !== 8'hDD) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] clear_with_we_re: Data read mismatch after clear and write");
        end
        
        // All tests passed
        $display("PASS: [REQ_CLEAR_OPERATION]");
        $finish;
    end
    
endmodule
