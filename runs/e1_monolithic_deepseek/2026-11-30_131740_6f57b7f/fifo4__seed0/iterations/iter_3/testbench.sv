`timescale 1ns/1ps

module tb_fifo4;
    parameter DW = 8;
    
    // DUT signals
    reg clk, rst, clr, we, re;
    reg [DW:1] din;
    wire [DW:1] dout;
    wire full, empty;
    
    // Testbench variables
    reg [DW:1] expected_mem [0:3];
    reg [1:0] expected_wp, expected_rp;
    reg expected_gb;
    reg [DW:1] expected_dout;
    integer i, test_count;
    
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
    
    // Task to check FIFO state
    task check_state;
        input [DW:1] expected_dout_val;
        input expected_full;
        input expected_empty;
        input [1:0] expected_wp_val;
        input [1:0] expected_rp_val;
        input expected_gb_val;
        input check_dout;
        input [127:0] test_name;
        begin
            if (check_dout && (dout !== expected_dout_val)) begin
                $display("Time=%0t: dout mismatch. Expected=%0h, Got=%0h", $time, expected_dout_val, dout);
                $fatal(1, "FAIL: dout mismatch in %0s", test_name);
            end
            if (full !== expected_full) begin
                $display("Time=%0t: full mismatch. Expected=%0b, Got=%0b", $time, expected_full, full);
                $fatal(1, "FAIL: full mismatch in %0s", test_name);
            end
            if (empty !== expected_empty) begin
                $display("Time=%0t: empty mismatch. Expected=%0b, Got=%0b", $time, expected_empty, empty);
                $fatal(1, "FAIL: empty mismatch in %0s", test_name);
            end
            if (expected_wp_val !== expected_wp || expected_rp_val !== expected_rp || expected_gb_val !== expected_gb) begin
                $display("Time=%0t: Internal state mismatch. Expected wp=%0d rp=%0d gb=%0b, Got wp=%0d rp=%0d gb=%0b", 
                         $time, expected_wp_val, expected_rp_val, expected_gb_val, expected_wp, expected_rp, expected_gb);
                $fatal(1, "FAIL: internal state mismatch in %0s", test_name);
            end
        end
    endtask
    
    // Task to perform write operation
    task do_write;
        input [DW:1] data;
        begin
            @(negedge clk);
            we = 1;
            din = data;
            re = 0;
            @(posedge clk);
            @(negedge clk); // Wait for DUT to settle
            // Update expected state
            if (!full) begin
                expected_mem[expected_wp] = data;
                expected_wp = expected_wp + 1;
                if (expected_wp == expected_rp) begin
                    expected_gb = 1;
                end
            end
            we = 0;
        end
    endtask
    
    // Task to perform read operation
    task do_read;
        begin
            @(negedge clk);
            re = 1;
            we = 0;
            @(posedge clk);
            @(negedge clk); // Wait for DUT to settle
            // Update expected state
            if (!empty) begin
                expected_dout = expected_mem[expected_rp];
                expected_rp = expected_rp + 1;
                if (expected_rp == expected_wp) begin
                    expected_gb = 0;
                end
            end
            re = 0;
        end
    endtask
    
    // Task to perform reset
    task do_reset;
        begin
            @(negedge clk);
            rst = 0;
            clr = 0;
            we = 0;
            re = 0;
            @(posedge clk);
            @(negedge clk); // Wait for DUT to settle
            rst = 1;
            expected_wp = 0;
            expected_rp = 0;
            expected_gb = 0;
            expected_dout = {DW{1'bx}}; // Don't care after reset
        end
    endtask
    
    // Task to perform clear
    task do_clear;
        begin
            @(negedge clk);
            clr = 1;
            we = 0;
            re = 0;
            @(posedge clk);
            @(negedge clk); // Wait for DUT to settle
            clr = 0;
            expected_wp = 0;
            expected_rp = 0;
            expected_gb = 0;
            expected_dout = {DW{1'bx}}; // Don't care after clear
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
        expected_wp = 0;
        expected_rp = 0;
        expected_gb = 0;
        expected_dout = {DW{1'bx}};
        test_count = 0;
        
        // Wait for initial stabilization
        #20;
        
        // Test 1: Reset state
        do_reset;
        check_state({DW{1'bx}}, 0, 1, 0, 0, 0, 0, "Reset state");
        test_count++;
        
        // Test 2: Write one element
        do_write(8'hA5);
        check_state(8'hA5, 0, 0, 1, 0, 0, 1, "Write one element");
        test_count++;
        
        // Test 3: Read back the element
        do_read;
        check_state(8'hA5, 0, 1, 1, 1, 0, 1, "Read back element");
        test_count++;
        
        // Test 4: Fill FIFO completely
        do_write(8'h11);
        do_write(8'h22);
        do_write(8'h33);
        do_write(8'h44);
        check_state(8'h11, 1, 0, 0, 0, 1, 1, "Fill FIFO completely");
        test_count++;
        
        // Test 5: Write when full (should be ignored)
        do_write(8'hFF);
        check_state(8'h11, 1, 0, 0, 0, 1, 1, "Write when full");
        test_count++;
        
        // Test 6: Read all elements
        do_read;
        check_state(8'h11, 0, 0, 0, 1, 1, 1, "Read first element");
        do_read;
        check_state(8'h22, 0, 0, 0, 2, 1, 1, "Read second element");
        do_read;
        check_state(8'h33, 0, 0, 0, 3, 1, 1, "Read third element");
        do_read;
        check_state(8'h44, 0, 1, 0, 0, 0, 1, "Read fourth element");
        test_count++;
        
        // Test 7: Read when empty (should be ignored)
        do_read;
        check_state({DW{1'bx}}, 0, 1, 0, 0, 0, 0, "Read when empty");
        test_count++;
        
        // Test 8: Write and read interleaved
        do_write(8'hAA);
        do_read;
        check_state(8'hAA, 0, 1, 1, 1, 0, 1, "Interleaved write/read");
        test_count++;
        
        // Test 9: Fill and drain with wrap-around
        do_write(8'h01);
        do_write(8'h02);
        do_write(8'h03);
        do_read;
        do_read;
        do_write(8'h04);
        do_write(8'h05);
        check_state(8'h03, 0, 0, 1, 3, 0, 1, "Wrap-around test");
        test_count++;
        
        // Test 10: Clear operation
        do_clear;
        check_state({DW{1'bx}}, 0, 1, 0, 0, 0, 0, "Clear operation");
        test_count++;
        
        // Test 11: Write after clear
        do_write(8'h77);
        check_state(8'h77, 0, 0, 1, 0, 0, 1, "Write after clear");
        test_count++;
        
        // Test 12: Fill to full, then clear
        do_write(8'h88);
        do_write(8'h99);
        do_write(8'hAA);
        check_state(8'h77, 1, 0, 0, 0, 1, 1, "Fill to full");
        do_clear;
        check_state({DW{1'bx}}, 0, 1, 0, 0, 0, 0, "Clear after full");
        test_count++;
        
        // Test 13: Simultaneous write and read when empty
        @(negedge clk);
        we = 1;
        din = 8'h55;
        re = 1;
        @(posedge clk);
        @(negedge clk); // Wait for DUT to settle
        // Write should succeed, read should be ignored (empty)
        expected_mem[0] = 8'h55;
        expected_wp = 1;
        expected_rp = 0;
        expected_gb = 0;
        check_state({DW{1'bx}}, 0, 0, 1, 0, 0, 0, "Simultaneous write/read when empty");
        we = 0;
        re = 0;
        test_count++;
        
        // Test 14: Simultaneous write and read when full
        do_write(8'h66);
        do_write(8'h77);
        do_write(8'h88);
        check_state(8'h55, 1, 0, 0, 0, 1, 1, "Fill to full for simultaneous test");
        @(negedge clk);
        we = 1;
        din = 8'h99;
        re = 1;
        @(posedge clk);
        @(negedge clk); // Wait for DUT to settle
        // Read should succeed, write should be ignored (full)
        expected_dout = 8'h55;
        expected_rp = 1;
        expected_gb = 1;
        check_state(8'h55, 1, 0, 0, 1, 1, 1, "Simultaneous write/read when full");
        we = 0;
        re = 0;
        test_count++;
        
        // Test 15: Reset during operation
        do_write(8'h11);
        do_write(8'h22);
        do_reset;
        check_state({DW{1'bx}}, 0, 1, 0, 0, 0, 0, "Reset during operation");
        test_count++;
        
        // Test 16: Data integrity with different values
        do_write(8'hDE);
        do_write(8'hAD);
        do_write(8'hBE);
        do_write(8'hEF);
        do_read;
        check_state(8'hDE, 0, 0, 0, 1, 1, 1, "Data integrity check 1");
        do_read;
        check_state(8'hAD, 0, 0, 0, 2, 1, 1, "Data integrity check 2");
        do_read;
        check_state(8'hBE, 0, 0, 0, 3, 1, 1, "Data integrity check 3");
        do_read;
        check_state(8'hEF, 0, 1, 0, 0, 0, 1, "Data integrity check 4");
        test_count++;
        
        // Test 17: Multiple wrap-arounds
        for (i = 0; i < 8; i = i + 1) begin
            do_write(i);
        end
        for (i = 0; i < 8; i = i + 1) begin
            do_read;
        end
        check_state({DW{1'bx}}, 0, 1, 0, 0, 0, 0, "Multiple wrap-arounds");
        test_count++;
        
        // Test 18: Write after reset
        do_reset;
        do_write(8'h5A);
        check_state(8'h5A, 0, 0, 1, 0, 0, 1, "Write after reset");
        test_count++;
        
        // Test 19: Read after clear
        do_clear;
        do_read;
        check_state({DW{1'bx}}, 0, 1, 0, 0, 0, 0, "Read after clear");
        test_count++;
        
        // Test 20: Full flag behavior
        do_write(8'h01);
        do_write(8'h02);
        do_write(8'h03);
        do_write(8'h04);
        check_state(8'h01, 1, 0, 0, 0, 1, 1, "Full flag set");
        do_read;
        check_state(8'h01, 0, 0, 0, 1, 1, 1, "Full flag cleared after read");
        test_count++;
        
        $display("ALL TESTS PASSED");
        $display("Total tests executed: %0d", test_count);
        $finish;
    end
    
    // Monitor internal signals for debugging
    initial begin
        $monitor("Time=%0t rst=%b clr=%b we=%b re=%b din=%h dout=%h full=%b empty=%b wp=%0d rp=%0d gb=%b",
                 $time, rst, clr, we, re, din, dout, full, empty, dut.wp, dut.rp, dut.gb);
    end

endmodule
