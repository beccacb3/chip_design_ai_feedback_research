`timescale 1ns/1ps

module tb_REQ_WRITE_OPERATION;
    parameter DW = 8;
    
    // DUT signals
    logic clk, rst, clr, we, re;
    logic [DW-1:0] din;
    logic [DW-1:0] dout;
    logic full, empty;
    
    // Testbench control
    int error_count = 0;
    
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
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to reset DUT
    task reset_dut();
        rst = 0;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;
        @(negedge clk);
        rst = 1;
        @(negedge clk);
    endtask
    
    // Task to clear DUT
    task clear_dut();
        clr = 1;
        @(negedge clk);
        clr = 0;
        @(negedge clk);
    endtask
    
    // Task to perform write operation
    task write_data(input [DW-1:0] data);
        @(negedge clk);
        din = data;
        we = 1;
        @(negedge clk);
        we = 0;
        din = 0;
    endtask
    
    // Task to perform read operation
    task read_data();
        @(negedge clk);
        re = 1;
        @(negedge clk);
        re = 0;
    endtask
    
    // Task to check write operation
    task check_write(input [DW-1:0] expected_data, input int slot, input string scenario);
        // Check that data was written correctly by reading it back
        // First, we need to read from the FIFO to verify the data
        // Since we're testing write operations, we'll read back and verify
        logic [DW-1:0] read_data;
        
        // Read the data back
        @(negedge clk);
        re = 1;
        @(negedge clk);
        read_data = dout;
        re = 0;
        
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s: Data mismatch at slot %0d. Expected %0h, got %0h", 
                   scenario, slot, expected_data, read_data);
        end
    endtask
    
    // Task to check full flag
    task check_full(input logic expected_full, input string scenario);
        if (full !== expected_full) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s: Full flag mismatch. Expected %0b, got %0b", 
                   scenario, expected_full, full);
        end
    endtask
    
    // Task to check empty flag
    task check_empty(input logic expected_empty, input string scenario);
        if (empty !== expected_empty) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s: Empty flag mismatch. Expected %0b, got %0b", 
                   scenario, expected_empty, empty);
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
        
        // Test 1: write_when_empty
        reset_dut();
        check_empty(1, "write_when_empty initial");
        check_full(0, "write_when_empty initial");
        
        // Write first data when empty
        write_data(8'hA5);
        check_empty(0, "write_when_empty after write");
        check_full(0, "write_when_empty after write");
        check_write(8'hA5, 0, "write_when_empty");
        
        // Test 2: write_to_first_slot
        reset_dut();
        // Write to first slot (slot 0)
        write_data(8'h11);
        check_write(8'h11, 0, "write_to_first_slot");
        check_empty(0, "write_to_first_slot after write");
        check_full(0, "write_to_first_slot after write");
        
        // Test 3: write_to_last_slot
        reset_dut();
        // Fill FIFO with 3 elements, then write to last slot (slot 3)
        write_data(8'h01);
        write_data(8'h02);
        write_data(8'h03);
        check_full(0, "write_to_last_slot before last write");
        
        // Write to last slot
        write_data(8'h04);
        check_full(1, "write_to_last_slot after last write");
        check_empty(0, "write_to_last_slot after last write");
        
        // Verify all data by reading back
        check_write(8'h01, 0, "write_to_last_slot data0");
        check_write(8'h02, 1, "write_to_last_slot data1");
        check_write(8'h03, 2, "write_to_last_slot data2");
        check_write(8'h04, 3, "write_to_last_slot data3");
        
        // Test 4: write_when_not_full
        reset_dut();
        // Write when not full (empty FIFO)
        write_data(8'hDE);
        check_write(8'hDE, 0, "write_when_not_full first");
        check_full(0, "write_when_not_full after first write");
        
        // Write when not full (1 element in FIFO)
        write_data(8'hAD);
        check_write(8'hAD, 1, "write_when_not_full second");
        check_full(0, "write_when_not_full after second write");
        
        // Write when not full (2 elements in FIFO)
        write_data(8'hBE);
        check_write(8'hBE, 2, "write_when_not_full third");
        check_full(0, "write_when_not_full after third write");
        
        // Test write pointer wrap-around
        reset_dut();
        // Fill FIFO completely
        write_data(8'hF1);
        write_data(8'hF2);
        write_data(8'hF3);
        write_data(8'hF4);
        check_full(1, "write_when_not_full full check");
        
        // Read one element to make space
        read_data();
        check_full(0, "write_when_not_full after read");
        
        // Write new data - should wrap around to slot 0
        write_data(8'hF5);
        check_full(1, "write_when_not_full after wrap write");
        
        // Verify wrap-around write
        // Read remaining 3 old elements
        check_write(8'hF2, 1, "write_when_not_full wrap data1");
        check_write(8'hF3, 2, "write_when_not_full wrap data2");
        check_write(8'hF4, 3, "write_when_not_full wrap data3");
        // Read the new wrapped data
        check_write(8'hF5, 0, "write_when_not_full wrap data0");
        
        // Test clear operation
        reset_dut();
        write_data(8'hAA);
        write_data(8'hBB);
        clear_dut();
        check_empty(1, "clear operation");
        check_full(0, "clear operation");
        
        // Test write after clear
        write_data(8'hCC);
        check_write(8'hCC, 0, "write after clear");
        check_empty(0, "write after clear");
        
        // Test write when full (should not write)
        reset_dut();
        // Fill FIFO
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        check_full(1, "write when full check");
        
        // Attempt to write when full
        @(negedge clk);
        din = 8'hFF;
        we = 1;
        @(negedge clk);
        we = 0;
        din = 0;
        
        // Verify data unchanged by reading all
        check_write(8'h11, 0, "write when full data0");
        check_write(8'h22, 1, "write when full data1");
        check_write(8'h33, 2, "write when full data2");
        check_write(8'h44, 3, "write when full data3");
        
        // Test write pointer increment with multiple writes
        reset_dut();
        // Write 4 different values and verify each
        write_data(8'h01);
        check_write(8'h01, 0, "multi write 0");
        
        write_data(8'h02);
        check_write(8'h02, 1, "multi write 1");
        
        write_data(8'h03);
        check_write(8'h03, 2, "multi write 2");
        
        write_data(8'h04);
        check_write(8'h04, 3, "multi write 3");
        
        // Test write pointer wrap with multiple cycles
        reset_dut();
        // Fill and drain multiple times
        for (int cycle = 0; cycle < 3; cycle++) begin
            // Fill FIFO
            write_data(8'h10 + cycle*4);
            write_data(8'h11 + cycle*4);
            write_data(8'h12 + cycle*4);
            write_data(8'h13 + cycle*4);
            check_full(1, $sformatf("cycle %0d full", cycle));
            
            // Drain FIFO
            check_write(8'h10 + cycle*4, 0, $sformatf("cycle %0d data0", cycle));
            check_write(8'h11 + cycle*4, 1, $sformatf("cycle %0d data1", cycle));
            check_write(8'h12 + cycle*4, 2, $sformatf("cycle %0d data2", cycle));
            check_write(8'h13 + cycle*4, 3, $sformatf("cycle %0d data3", cycle));
            check_empty(1, $sformatf("cycle %0d empty", cycle));
        end
        
        // Test write with different data widths
        reset_dut();
        write_data(8'h00);
        check_write(8'h00, 0, "data width 0");
        
        write_data(8'hFF);
        check_write(8'hFF, 1, "data width FF");
        
        write_data(8'h55);
        check_write(8'h55, 2, "data width 55");
        
        write_data(8'hAA);
        check_write(8'hAA, 3, "data width AA");
        
        // Test write after reset
        reset_dut();
        write_data(8'h77);
        check_write(8'h77, 0, "write after reset");
        
        // Test write after clear
        clear_dut();
        write_data(8'h88);
        check_write(8'h88, 0, "write after clear");
        
        // All tests passed
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Testbench timeout");
    end

endmodule
