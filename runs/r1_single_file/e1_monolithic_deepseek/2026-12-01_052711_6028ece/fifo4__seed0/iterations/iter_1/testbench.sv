`timescale 1ns/1ps

module tb_fifo4;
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
    integer errors = 0;
    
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
    
    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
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
    
    // Task to apply clear
    task apply_clear();
        clr = 1;
        @(negedge clk);
        clr = 0;
        @(negedge clk);
    endtask
    
    // Task to write data
    task write_data(input [DW-1:0] data);
        @(negedge clk);
        din = data;
        we = 1;
        re = 0;
        @(negedge clk);
        we = 0;
        din = 0;
    endtask
    
    // Task to read data
    task read_data(output [DW-1:0] data);
        @(negedge clk);
        re = 1;
        we = 0;
        @(negedge clk);
        data = dout;
        re = 0;
    endtask
    
    // Task to check flags only (no dout check)
    task check_flags(input logic expected_full, expected_empty, input string check_name);
        if (full !== expected_full) begin
            $display("FAIL: %s - full expected %0b, got %0b", check_name, expected_full, full);
            $fatal(1, "FAIL: %s - full mismatch", check_name);
        end
        if (empty !== expected_empty) begin
            $display("FAIL: %s - empty expected %0b, got %0b", check_name, expected_empty, empty);
            $fatal(1, "FAIL: %s - empty mismatch", check_name);
        end
    endtask
    
    // Task to check flags and dout
    task check_outputs(input logic expected_full, expected_empty, input [DW-1:0] expected_dout, input string check_name);
        check_flags(expected_full, expected_empty, check_name);
        if (expected_dout !== dout) begin
            $display("FAIL: %s - dout expected %0h, got %0h", check_name, expected_dout, dout);
            $fatal(1, "FAIL: %s - dout mismatch", check_name);
        end
    endtask
    
    // Main test sequence
    initial begin
        logic [DW-1:0] read_data_out;
        logic [DW-1:0] expected_data;
        
        // Initialize signals
        rst = 1;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;
        
        // Test 1: Reset behavior - only check flags, dout is undefined
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        rst = 1;
        @(negedge clk);
        check_flags(0, 1, "Reset - empty");
        
        // Test 2: Write one element
        write_data(8'hA5);
        check_outputs(0, 0, 0, "After first write");
        
        // Test 3: Read back the element
        read_data(read_data_out);
        if (read_data_out !== 8'hA5) begin
            $display("FAIL: Read data mismatch - expected %0h, got %0h", 8'hA5, read_data_out);
            $fatal(1, "FAIL: Read data mismatch");
        end
        check_outputs(0, 1, 8'hA5, "After read - empty");
        
        // Test 4: Fill FIFO completely
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        check_outputs(1, 0, 0, "FIFO full");
        
        // Test 5: Write when full should be ignored
        write_data(8'h55);
        check_outputs(1, 0, 0, "Write when full ignored");
        
        // Test 6: Read all elements in order
        read_data(read_data_out);
        if (read_data_out !== 8'h11) begin
            $fatal(1, "FAIL: First read after full - expected 0x11, got %0h", read_data_out);
        end
        check_outputs(0, 0, 8'h11, "After first read from full");
        
        read_data(read_data_out);
        if (read_data_out !== 8'h22) begin
            $fatal(1, "FAIL: Second read - expected 0x22, got %0h", read_data_out);
        end
        check_outputs(0, 0, 8'h22, "After second read");
        
        read_data(read_data_out);
        if (read_data_out !== 8'h33) begin
            $fatal(1, "FAIL: Third read - expected 0x33, got %0h", read_data_out);
        end
        check_outputs(0, 0, 8'h33, "After third read");
        
        read_data(read_data_out);
        if (read_data_out !== 8'h44) begin
            $fatal(1, "FAIL: Fourth read - expected 0x44, got %0h", read_data_out);
        end
        check_outputs(0, 1, 8'h44, "After fourth read - empty");
        
        // Test 7: Read when empty should not change state
        read_data(read_data_out);
        check_outputs(0, 1, 8'h44, "Read when empty");
        
        // Test 8: Write and read interleaved
        write_data(8'hAA);
        read_data(read_data_out);
        if (read_data_out !== 8'hAA) begin
            $fatal(1, "FAIL: Interleaved write/read - expected 0xAA, got %0h", read_data_out);
        end
        check_outputs(0, 1, 8'hAA, "After interleaved operation");
        
        // Test 9: Fill and drain with wrap-around
        write_data(8'h01);
        write_data(8'h02);
        read_data(read_data_out);
        if (read_data_out !== 8'h01) begin
            $fatal(1, "FAIL: Wrap-around read 1 - expected 0x01, got %0h", read_data_out);
        end
        write_data(8'h03);
        write_data(8'h04);
        write_data(8'h05);
        check_outputs(1, 0, 0, "Full after wrap-around");
        
        read_data(read_data_out);
        if (read_data_out !== 8'h02) begin
            $fatal(1, "FAIL: Wrap-around read 2 - expected 0x02, got %0h", read_data_out);
        end
        read_data(read_data_out);
        if (read_data_out !== 8'h03) begin
            $fatal(1, "FAIL: Wrap-around read 3 - expected 0x03, got %0h", read_data_out);
        end
        read_data(read_data_out);
        if (read_data_out !== 8'h04) begin
            $fatal(1, "FAIL: Wrap-around read 4 - expected 0x04, got %0h", read_data_out);
        end
        read_data(read_data_out);
        if (read_data_out !== 8'h05) begin
            $fatal(1, "FAIL: Wrap-around read 5 - expected 0x05, got %0h", read_data_out);
        end
        check_outputs(0, 1, 8'h05, "Empty after wrap-around");
        
        // Test 10: Clear operation - only check flags, dout is undefined
        write_data(8'hFF);
        write_data(8'hEE);
        apply_clear();
        check_flags(0, 1, "After clear - empty");
        
        // Test 11: Reset after data - only check flags, dout is undefined
        write_data(8'h12);
        write_data(8'h34);
        apply_reset();
        check_flags(0, 1, "After reset - empty");
        
        // Test 12: Simultaneous write and read when empty
        @(negedge clk);
        we = 1;
        re = 1;
        din = 8'h77;
        @(negedge clk);
        we = 0;
        re = 0;
        din = 0;
        // Should have written one element
        check_outputs(0, 0, 0, "After simultaneous write/read from empty");
        
        // Test 13: Simultaneous write and read when full
        write_data(8'h88);
        write_data(8'h99);
        write_data(8'hAA);
        write_data(8'hBB);
        check_outputs(1, 0, 0, "Full before simultaneous op");
        
        @(negedge clk);
        we = 1;
        re = 1;
        din = 8'hCC;
        @(negedge clk);
        we = 0;
        re = 0;
        din = 0;
        // Should have written one and read one, still full
        check_outputs(1, 0, 8'h88, "After simultaneous write/read from full");
        
        // Test 14: Verify data integrity after simultaneous operations
        read_data(read_data_out);
        if (read_data_out !== 8'h99) begin
            $fatal(1, "FAIL: Data integrity after simultaneous - expected 0x99, got %0h", read_data_out);
        end
        read_data(read_data_out);
        if (read_data_out !== 8'hAA) begin
            $fatal(1, "FAIL: Data integrity after simultaneous - expected 0xAA, got %0h", read_data_out);
        end
        read_data(read_data_out);
        if (read_data_out !== 8'hBB) begin
            $fatal(1, "FAIL: Data integrity after simultaneous - expected 0xBB, got %0h", read_data_out);
        end
        read_data(read_data_out);
        if (read_data_out !== 8'hCC) begin
            $fatal(1, "FAIL: Data integrity after simultaneous - expected 0xCC, got %0h", read_data_out);
        end
        check_outputs(0, 1, 8'hCC, "Empty after draining");
        
        // Test 15: Edge case - write then read same cycle
        @(negedge clk);
        we = 1;
        re = 0;
        din = 8'h5A;
        @(negedge clk);
        we = 0;
        re = 1;
        @(negedge clk);
        read_data_out = dout;
        re = 0;
        if (read_data_out !== 8'h5A) begin
            $fatal(1, "FAIL: Write then read - expected 0x5A, got %0h", read_data_out);
        end
        check_outputs(0, 1, 8'h5A, "After write then read");
        
        // Test 16: Multiple writes without reads
        write_data(8'h10);
        write_data(8'h20);
        write_data(8'h30);
        check_outputs(0, 0, 0, "Three writes");
        
        // Test 17: Multiple reads without writes
        read_data(read_data_out);
        if (read_data_out !== 8'h10) begin
            $fatal(1, "FAIL: Multi-read 1 - expected 0x10, got %0h", read_data_out);
        end
        read_data(read_data_out);
        if (read_data_out !== 8'h20) begin
            $fatal(1, "FAIL: Multi-read 2 - expected 0x20, got %0h", read_data_out);
        end
        read_data(read_data_out);
        if (read_data_out !== 8'h30) begin
            $fatal(1, "FAIL: Multi-read 3 - expected 0x30, got %0h", read_data_out);
        end
        check_outputs(0, 1, 8'h30, "Empty after multi-read");
        
        // Test 18: Verify full flag behavior with alternating operations
        write_data(8'h01);
        write_data(8'h02);
        write_data(8'h03);
        read_data(read_data_out);
        if (read_data_out !== 8'h01) begin
            $fatal(1, "FAIL: Alternating op 1 - expected 0x01, got %0h", read_data_out);
        end
        write_data(8'h04);
        check_outputs(0, 0, 8'h01, "After alternating ops");
        
        // Test 19: Verify empty flag behavior
        read_data(read_data_out);
        read_data(read_data_out);
        read_data(read_data_out);
        check_outputs(0, 1, 8'h04, "Empty after draining");
        
        // Test 20: Reset during operation - only check flags, dout is undefined
        write_data(8'hDE);
        write_data(8'hAD);
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        rst = 1;
        @(negedge clk);
        check_flags(0, 1, "Reset during operation");
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
endmodule
