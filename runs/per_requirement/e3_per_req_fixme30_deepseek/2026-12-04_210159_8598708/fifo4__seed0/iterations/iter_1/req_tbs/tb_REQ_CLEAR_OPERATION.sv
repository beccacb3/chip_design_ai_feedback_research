`timescale 1ns/1ps

module tb_REQ_CLEAR_OPERATION;
    parameter dw = 8;
    
    // DUT signals
    logic clk, rst, clr, we, re;
    logic [dw:1] din;
    logic [dw:1] dout;
    logic full, empty;
    
    // Expected values
    logic [dw:1] expected_dout;
    logic expected_full, expected_empty;
    
    // Testbench control
    integer test_count = 0;
    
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
    
    // Task to check FIFO state
    task check_state(input string scenario);
        begin
            if (full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: full flag not cleared after clear", scenario);
            end
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: empty flag not set after clear", scenario);
            end
            test_count++;
        end
    endtask
    
    // Task to perform clear operation
    task do_clear();
        begin
            @(negedge clk);
            clr = 1'b1;
            @(negedge clk);
            clr = 1'b0;
        end
    endtask
    
    // Task to write data
    task write_data(input [dw:1] data);
        begin
            @(negedge clk);
            we = 1'b1;
            din = data;
            @(negedge clk);
            we = 1'b0;
            din = '0;
        end
    endtask
    
    // Task to read data
    task read_data();
        begin
            @(negedge clk);
            re = 1'b1;
            @(negedge clk);
            re = 1'b0;
        end
    endtask
    
    // Initial reset
    task reset_fifo();
        begin
            rst = 1'b0;
            clr = 1'b0;
            we = 1'b0;
            re = 1'b0;
            din = '0;
            @(negedge clk);
            rst = 1'b1;
            @(negedge clk);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 1'b1;
        clr = 1'b0;
        we = 1'b0;
        re = 1'b0;
        din = '0;
        
        // Reset the FIFO
        reset_fifo();
        
        // Test 1: clear_asserted - Clear an empty FIFO
        $display("Test 1: clear_asserted - Clear empty FIFO");
        do_clear();
        check_state("clear_asserted_empty");
        
        // Test 2: clear_asserted - Clear a partially filled FIFO
        $display("Test 2: clear_asserted - Clear partially filled FIFO");
        // Fill with 2 entries
        write_data(8'hAA);
        write_data(8'hBB);
        // Verify not empty before clear
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] clear_asserted: FIFO should not be empty before clear");
        end
        do_clear();
        check_state("clear_asserted_partial");
        
        // Test 3: clear_asserted - Clear a full FIFO
        $display("Test 3: clear_asserted - Clear full FIFO");
        // Fill all 4 entries
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        // Verify full before clear
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] clear_asserted: FIFO should be full before clear");
        end
        do_clear();
        check_state("clear_asserted_full");
        
        // Test 4: clear_asserted_with_we - Clear with write enable asserted
        $display("Test 4: clear_asserted_with_we - Clear with WE asserted");
        // Fill some data first
        write_data(8'h55);
        write_data(8'h66);
        // Assert clear and write simultaneously
        @(negedge clk);
        clr = 1'b1;
        we = 1'b1;
        din = 8'h77;
        @(negedge clk);
        clr = 1'b0;
        we = 1'b0;
        din = '0;
        // Check that clear took precedence
        check_state("clear_asserted_with_we");
        // Verify no data was written
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] clear_asserted_with_we: FIFO should be empty after clear with WE");
        end
        
        // Test 5: clear_asserted_with_re - Clear with read enable asserted
        $display("Test 5: clear_asserted_with_re - Clear with RE asserted");
        // Fill some data first
        write_data(8'h88);
        write_data(8'h99);
        // Assert clear and read simultaneously
        @(negedge clk);
        clr = 1'b1;
        re = 1'b1;
        @(negedge clk);
        clr = 1'b0;
        re = 1'b0;
        // Check that clear took precedence
        check_state("clear_asserted_with_re");
        
        // Test 6: Verify FIFO works normally after clear
        $display("Test 6: Verify FIFO operation after clear");
        // Write and read to verify functionality
        write_data(8'hAB);
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] post_clear: FIFO should not be empty after write");
        end
        if (dout !== 8'hAB) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] post_clear: dout mismatch after write, expected %h got %h", 8'hAB, dout);
        end
        read_data();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] post_clear: FIFO should be empty after read");
        end
        
        // Test 7: Multiple clears
        $display("Test 7: Multiple clear operations");
        write_data(8'h01);
        write_data(8'h02);
        do_clear();
        check_state("first_clear");
        do_clear();
        check_state("second_clear");
        
        // Test 8: Clear after reset
        $display("Test 8: Clear after reset");
        reset_fifo();
        do_clear();
        check_state("clear_after_reset");
        
        // Test 9: Clear with data in all positions
        $display("Test 9: Clear with data in all positions");
        write_data(8'h10);
        write_data(8'h20);
        write_data(8'h30);
        write_data(8'h40);
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] full_fifo: FIFO should be full");
        end
        do_clear();
        check_state("clear_full_fifo");
        
        // Test 10: Clear and verify write pointer reset
        $display("Test 10: Clear and verify write pointer reset");
        // Write 3 entries
        write_data(8'hA1);
        write_data(8'hA2);
        write_data(8'hA3);
        do_clear();
        // Write one entry and verify it goes to position 0
        write_data(8'hB1);
        if (dout !== 8'hB1) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] write_after_clear: dout mismatch, expected %h got %h", 8'hB1, dout);
        end
        read_data();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] write_after_clear: FIFO should be empty after read");
        end
        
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
