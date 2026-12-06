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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %0s - full should be 0 after reset, got %0b", scenario_name, full); end
            end
            if (empty !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %0s - empty should be 1 after reset, got %0b", scenario_name, empty); end
            end
            if (dout !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %0s - dout should be 0 after reset, got %0h", scenario_name, dout); end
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
            // Write data after reset
            do_write(8'h66);
            
            // Check FIFO is not empty
            #1;
            if (empty !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] post_reset_operation - FIFO should not be empty after write"); end
            end
            
            // Read data back
            do_read();
            
            // Check data
            #1;
            if (dout !== 8'h66) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] post_reset_operation - Expected dout=0x66, got %0h", dout); end
            end
            
            // Check FIFO is empty after read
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

// ===== Requirement Group: REQ_CLEAR_OPERATION =====
module tb_REQ_CLEAR_OPERATION;
    reg __req_done = 1'b0;
    parameter DW = 8;
    
    // DUT signals
    logic clk, rst, clr, we, re;
    logic [DW-1:0] din;
    logic [DW-1:0] dout;
    logic full, empty;
    
    // Testbench control
    int error_count = 0;
    
    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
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
        @(negedge clk);
    endtask
    
    // Task to check FIFO state after clear
    task check_clear_state(input string scenario);
        @(negedge clk);
        if (empty !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: empty not asserted after clear", scenario); end
        if (full !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: full not deasserted after clear", scenario); end
        // Verify FIFO is ready for new operations by writing and reading
        we = 1;
        din = 8'hA5;
        @(negedge clk);
        we = 0;
        if (empty !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: FIFO not writable after clear", scenario); end
        re = 1;
        @(negedge clk);
        re = 0;
        if (dout !== 8'hA5)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: data readback mismatch after clear", scenario); end
        if (empty !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: FIFO not empty after read", scenario); end
    endtask
    
    // Test scenario: clear_asserted
    task test_clear_asserted();
        $display("Testing clear_asserted scenario");
        apply_reset();
        
        // Fill FIFO with some data
        we = 1;
        din = 8'h11;
        @(negedge clk);
        din = 8'h22;
        @(negedge clk);
        din = 8'h33;
        @(negedge clk);
        din = 8'h44;
        @(negedge clk);
        we = 0;
        
        if (full !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] clear_asserted: FIFO not full before clear"); end
        
        // Assert clear
        clr = 1;
        @(negedge clk);
        clr = 0;
        
        check_clear_state("clear_asserted");
    endtask
    
    // Test scenario: clear_asserted_with_we
    task test_clear_asserted_with_we();
        $display("Testing clear_asserted_with_we scenario");
        apply_reset();
        
        // Fill FIFO partially
        we = 1;
        din = 8'h55;
        @(negedge clk);
        din = 8'h66;
        @(negedge clk);
        we = 0;
        
        // Assert clear and write simultaneously
        clr = 1;
        we = 1;
        din = 8'h77;
        @(negedge clk);
        clr = 0;
        we = 0;
        
        check_clear_state("clear_asserted_with_we");
    endtask
    
    // Test scenario: clear_asserted_with_re
    task test_clear_asserted_with_re();
        $display("Testing clear_asserted_with_re scenario");
        apply_reset();
        
        // Fill FIFO with data
        we = 1;
        din = 8'h88;
        @(negedge clk);
        din = 8'h99;
        @(negedge clk);
        we = 0;
        
        // Assert clear and read simultaneously
        clr = 1;
        re = 1;
        @(negedge clk);
        clr = 0;
        re = 0;
        
        check_clear_state("clear_asserted_with_re");
    endtask
    
    // Main test flow
    initial begin
        // Initialize signals
        rst = 1;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;
        
        // Run all test scenarios
        test_clear_asserted();
        test_clear_asserted_with_we();
        test_clear_asserted_with_re();
        
        // All tests passed
        $display("PASS: [REQ_CLEAR_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_WRITE_OPERATION =====
module tb_REQ_WRITE_OPERATION;
    reg __req_done = 1'b0;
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s: Data mismatch at slot %0d. Expected %0h, got %0h", 
                   scenario, slot, expected_data, read_data); end
        end
    endtask
    
    // Task to check full flag
    task check_full(input logic expected_full, input string scenario);
        if (full !== expected_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s: Full flag mismatch. Expected %0b, got %0b", 
                   scenario, expected_full, full); end
        end
    endtask
    
    // Task to check empty flag
    task check_empty(input logic expected_empty, input string scenario);
        if (empty !== expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s: Empty flag mismatch. Expected %0b, got %0b", 
                   scenario, expected_empty, empty); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_READ_OPERATION =====
module tb_REQ_READ_OPERATION;
    reg __req_done = 1'b0;
    parameter DW = 8;
    
    // DUT signals
    logic clk, rst, clr, we, re;
    logic [DW-1:0] din, dout;
    logic full, empty;
    
    // Testbench control
    integer errors = 0;
    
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
    
    // Task to reset FIFO
    task reset_fifo();
        rst = 0;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;
        @(negedge clk);
        rst = 1;
        @(negedge clk);
    endtask
    
    // Task to write data
    task write_data(input [DW-1:0] data);
        @(negedge clk);
        we = 1;
        din = data;
        @(negedge clk);
        we = 0;
        din = 0;
    endtask
    
    // Task to read data and check
    task read_and_check(input [DW-1:0] expected_data, input string scenario);
        @(negedge clk);
        re = 1;
        @(negedge clk);
        re = 0;
        if (dout !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Expected %0h, got %0h", scenario, expected_data, dout); end
        end
    endtask
    
    // Task to check empty flag
    task check_empty(input string scenario);
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - FIFO should be empty", scenario); end
        end
    endtask
    
    // Task to check full flag
    task check_full(input string scenario);
        if (!full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - FIFO should be full", scenario); end
        end
    endtask
    
    // Task to check not empty
    task check_not_empty(input string scenario);
        if (empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - FIFO should not be empty", scenario); end
        end
    endtask
    
    // Task to check not full
    task check_not_full(input string scenario);
        if (full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - FIFO should not be full", scenario); end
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
        
        // Reset the FIFO
        reset_fifo();
        check_empty("after reset");
        
        // Test 1: read_when_not_empty
        $display("Testing read_when_not_empty...");
        write_data(8'hA5);
        check_not_empty("after first write");
        check_not_full("after first write");
        read_and_check(8'hA5, "read_when_not_empty");
        check_empty("after reading only element");
        
        // Test 2: read_from_first_slot
        $display("Testing read_from_first_slot...");
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        check_not_empty("before first read");
        read_and_check(8'h11, "read_from_first_slot");
        check_not_empty("after first read");
        
        // Test 3: read_from_last_slot
        $display("Testing read_from_last_slot...");
        // Fill FIFO completely
        write_data(8'h44);
        write_data(8'h55);
        write_data(8'h66);
        check_full("after filling FIFO");
        
        // Read all elements to empty
        read_and_check(8'h22, "read second element");
        read_and_check(8'h33, "read third element");
        read_and_check(8'h44, "read fourth element");
        read_and_check(8'h55, "read fifth element");
        read_and_check(8'h66, "read sixth element");
        check_empty("after reading all elements");
        
        // Test 4: read_when_full
        $display("Testing read_when_full...");
        // Fill FIFO completely
        write_data(8'hAA);
        write_data(8'hBB);
        write_data(8'hCC);
        write_data(8'hDD);
        check_full("before read when full");
        
        // Read from full FIFO
        read_and_check(8'hAA, "read_when_full first");
        check_not_full("after read from full");
        check_not_empty("after read from full");
        
        // Read remaining elements
        read_and_check(8'hBB, "read_when_full second");
        read_and_check(8'hCC, "read_when_full third");
        read_and_check(8'hDD, "read_when_full fourth");
        check_empty("after reading all from full");
        
        // Test wrap-around behavior
        $display("Testing wrap-around behavior...");
        // Write 4 elements to fill
        write_data(8'h01);
        write_data(8'h02);
        write_data(8'h03);
        write_data(8'h04);
        check_full("before wrap-around test");
        
        // Read all 4 elements
        read_and_check(8'h01, "wrap-around read 1");
        read_and_check(8'h02, "wrap-around read 2");
        read_and_check(8'h03, "wrap-around read 3");
        read_and_check(8'h04, "wrap-around read 4");
        check_empty("after wrap-around reads");
        
        // Test read when empty (should not change dout)
        $display("Testing read when empty...");
        @(negedge clk);
        re = 1;
        @(negedge clk);
        re = 0;
        check_empty("after read when empty");
        
        // Test simultaneous write and read
        $display("Testing simultaneous write and read...");
        @(negedge clk);
        we = 1;
        din = 8'h77;
        re = 1;
        @(negedge clk);
        we = 0;
        re = 0;
        din = 0;
        check_not_empty("after simultaneous write/read");
        check_not_full("after simultaneous write/read");
        
        // Read the data back
        read_and_check(8'h77, "read after simultaneous write/read");
        check_empty("after final read");
        
        // Test clear operation
        $display("Testing clear operation...");
        write_data(8'h88);
        write_data(8'h99);
        check_not_empty("before clear");
        @(negedge clk);
        clr = 1;
        @(negedge clk);
        clr = 0;
        check_empty("after clear");
        
        // Final check - verify all tests passed
        $display("PASS: [REQ_READ_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_FULL_FLAG =====
module tb_REQ_FULL_FLAG;
    reg __req_done = 1'b0;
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
    initial clk = 0;
    always #5 clk = ~clk;
    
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
    task read_data();
        @(negedge clk);
        re = 1;
        we = 0;
        @(negedge clk);
        re = 0;
    endtask
    
    // Task to check full flag
    task check_full(input expected, input string scenario);
        if (full !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] %s: full = %b, expected %b", scenario, full, expected); end
        end
    endtask
    
    // Task to check empty flag
    task check_empty(input expected, input string scenario);
        if (empty !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] %s: empty = %b, expected %b", scenario, empty, expected); end
        end
    endtask
    
    // Task to check dout
    task check_dout(input [DW-1:0] expected, input string scenario);
        if (dout !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] %s: dout = %h, expected %h", scenario, dout, expected); end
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
        
        // Apply reset
        apply_reset();
        
        // Test 1: fifo_is_full - Fill FIFO completely and verify full flag
        $display("Test 1: fifo_is_full - Fill FIFO to full state");
        
        // Initially empty
        check_empty(1, "initial state");
        check_full(0, "initial state");
        
        // Write 4 elements to fill FIFO
        write_data(8'h11);
        check_empty(0, "after first write");
        check_full(0, "after first write");
        
        write_data(8'h22);
        check_empty(0, "after second write");
        check_full(0, "after second write");
        
        write_data(8'h33);
        check_empty(0, "after third write");
        check_full(0, "after third write");
        
        write_data(8'h44);
        check_empty(0, "after fourth write");
        check_full(1, "fifo_is_full - after filling 4 elements");
        
        // Verify data can be read back correctly
        read_data();
        check_dout(8'h11, "read first element");
        check_full(0, "after first read from full");
        
        read_data();
        check_dout(8'h22, "read second element");
        check_full(0, "after second read from full");
        
        read_data();
        check_dout(8'h33, "read third element");
        check_full(0, "after third read from full");
        
        read_data();
        check_dout(8'h44, "read fourth element");
        check_empty(1, "after reading all elements");
        check_full(0, "after reading all elements");
        
        // Test 2: fifo_full_with_write_attempt - Attempt write when full
        $display("Test 2: fifo_full_with_write_attempt - Write attempt when full");
        
        // Fill FIFO again
        write_data(8'hAA);
        write_data(8'hBB);
        write_data(8'hCC);
        write_data(8'hDD);
        
        // Verify full
        check_full(1, "fifo_full_with_write_attempt - FIFO is full");
        
        // Attempt write when full - should be ignored
        @(negedge clk);
        din = 8'hEE;
        we = 1;
        re = 0;
        @(negedge clk);
        we = 0;
        din = 0;
        
        // Full flag should remain asserted
        check_full(1, "fifo_full_with_write_attempt - after write attempt when full");
        
        // Read one element to verify data integrity
        read_data();
        check_dout(8'hAA, "fifo_full_with_write_attempt - first element after write attempt");
        check_full(0, "fifo_full_with_write_attempt - after read");
        
        // Read remaining elements
        read_data();
        check_dout(8'hBB, "fifo_full_with_write_attempt - second element");
        
        read_data();
        check_dout(8'hCC, "fifo_full_with_write_attempt - third element");
        
        read_data();
        check_dout(8'hDD, "fifo_full_with_write_attempt - fourth element");
        check_empty(1, "fifo_full_with_write_attempt - FIFO empty after reads");
        
        // Test 3: Verify full flag behavior with mixed operations
        $display("Test 3: Mixed operations - verify full flag transitions");
        
        // Write 3 elements
        write_data(8'h01);
        write_data(8'h02);
        write_data(8'h03);
        check_full(0, "mixed - after 3 writes");
        
        // Read 1 element
        read_data();
        check_dout(8'h01, "mixed - read first");
        check_full(0, "mixed - after 1 read");
        
        // Write 2 more elements to fill
        write_data(8'h04);
        write_data(8'h05);
        check_full(1, "mixed - FIFO full after filling");
        
        // Read 2 elements
        read_data();
        check_dout(8'h02, "mixed - read second");
        read_data();
        check_dout(8'h03, "mixed - read third");
        check_full(0, "mixed - after reading 2");
        
        // Write 1 more to fill again
        write_data(8'h06);
        check_full(1, "mixed - full again");
        
        // Read all remaining
        read_data();
        check_dout(8'h04, "mixed - read fourth");
        read_data();
        check_dout(8'h05, "mixed - read fifth");
        read_data();
        check_dout(8'h06, "mixed - read sixth");
        check_empty(1, "mixed - empty after all reads");
        
        // Test 4: Verify full flag with clear operation
        $display("Test 4: Clear operation resets full flag");
        
        // Fill FIFO
        write_data(8'h10);
        write_data(8'h20);
        write_data(8'h30);
        write_data(8'h40);
        check_full(1, "clear test - FIFO full");
        
        // Apply clear
        @(negedge clk);
        clr = 1;
        we = 0;
        re = 0;
        @(negedge clk);
        clr = 0;
        
        // Verify flags after clear
        check_full(0, "clear test - full flag cleared");
        check_empty(1, "clear test - empty flag set");
        
        // Test 5: Verify full flag with reset operation
        $display("Test 5: Reset operation resets full flag");
        
        // Fill FIFO
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        check_full(1, "reset test - FIFO full");
        
        // Apply reset
        apply_reset();
        
        // Verify flags after reset
        check_full(0, "reset test - full flag cleared");
        check_empty(1, "reset test - empty flag set");
        
        // Test 6: Verify full flag with simultaneous read/write when full
        $display("Test 6: Simultaneous read/write when full");
        
        // Fill FIFO
        write_data(8'h55);
        write_data(8'h66);
        write_data(8'h77);
        write_data(8'h88);
        check_full(1, "simultaneous - FIFO full");
        
        // Simultaneous read and write when full
        @(negedge clk);
        din = 8'h99;
        we = 1;
        re = 1;
        @(negedge clk);
        we = 0;
        re = 0;
        din = 0;
        
        // After simultaneous read/write, FIFO should still be full
        check_full(1, "simultaneous - still full after read/write");
        
        // Read all elements to verify data
        read_data();
        check_dout(8'h66, "simultaneous - first element");
        read_data();
        check_dout(8'h77, "simultaneous - second element");
        read_data();
        check_dout(8'h88, "simultaneous - third element");
        read_data();
        check_dout(8'h99, "simultaneous - fourth element (new data)");
        check_empty(1, "simultaneous - empty after all reads");
        
        // All tests passed
        $display("PASS: [REQ_FULL_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FULL_FLAG] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_EMPTY_FLAG =====
module tb_REQ_EMPTY_FLAG;
    reg __req_done = 1'b0;
    parameter dw = 8;
    
    // DUT signals
    reg clk;
    reg rst;
    reg clr;
    reg [dw:1] din;
    reg we;
    reg re;
    wire [dw:1] dout;
    wire full;
    wire empty;
    
    // Testbench control
    integer error_count;
    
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
    
    // Task to apply reset
    task apply_reset;
        begin
            rst = 0;
            clr = 0;
            we = 0;
            re = 0;
            din = 0;
            @(negedge clk);
            rst = 1;
            @(negedge clk);
        end
    endtask
    
    // Task to apply clear
    task apply_clear;
        begin
            clr = 1;
            @(negedge clk);
            clr = 0;
            @(negedge clk);
        end
    endtask
    
    // Task to write data
    task write_data;
        input [dw:1] data;
        begin
            @(negedge clk);
            din = data;
            we = 1;
            @(negedge clk);
            we = 0;
            din = 0;
        end
    endtask
    
    // Task to read data
    task read_data;
        begin
            @(negedge clk);
            re = 1;
            @(negedge clk);
            re = 0;
        end
    endtask
    
    // Task to check empty flag
    task check_empty;
        input expected_empty;
        input [255:0] test_name;
        begin
            if (empty !== expected_empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] %0s - empty = %b, expected %b", test_name, empty, expected_empty); end
            end
        end
    endtask
    
    // Task to check full flag (for context)
    task check_full;
        input expected_full;
        input [255:0] test_name;
        begin
            if (full !== expected_full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] %0s - full = %b, expected %b", test_name, full, expected_full); end
            end
        end
    endtask
    
    // Task to check dout
    task check_dout;
        input [dw:1] expected_data;
        input [255:0] test_name;
        begin
            if (dout !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] %0s - dout = %0d, expected %0d", test_name, dout, expected_data); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        error_count = 0;
        
        // Test 1: fifo_is_empty - Check empty flag after reset
        apply_reset();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_is_empty_after_reset");
        check_full(0, "fifo_is_empty_after_reset_full_check");
        
        // Test 2: fifo_is_empty - Check empty flag after clear
        // First write some data
        write_data(8'hA5);
        @(posedge clk);
        #1;
        check_empty(0, "fifo_not_empty_after_write");
        
        // Now clear
        apply_clear();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_is_empty_after_clear");
        check_full(0, "fifo_is_empty_after_clear_full_check");
        
        // Test 3: fifo_empty_with_read_attempt - Read from empty FIFO
        // FIFO should still be empty after clear
        read_data();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_empty_with_read_attempt_after_read");
        check_full(0, "fifo_empty_with_read_attempt_full_check");
        
        // Test 4: fifo_is_empty - Write then read all data
        // Write 4 items to fill FIFO
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        
        @(posedge clk);
        #1;
        check_empty(0, "fifo_not_empty_when_full");
        check_full(1, "fifo_full_check");
        
        // Read all 4 items
        read_data();
        @(posedge clk);
        #1;
        check_dout(8'h11, "fifo_read_data_1");
        check_empty(0, "fifo_not_empty_after_read_1");
        
        read_data();
        @(posedge clk);
        #1;
        check_dout(8'h22, "fifo_read_data_2");
        check_empty(0, "fifo_not_empty_after_read_2");
        
        read_data();
        @(posedge clk);
        #1;
        check_dout(8'h33, "fifo_read_data_3");
        check_empty(0, "fifo_not_empty_after_read_3");
        
        read_data();
        @(posedge clk);
        #1;
        check_dout(8'h44, "fifo_read_data_4");
        check_empty(1, "fifo_is_empty_after_read_all");
        check_full(0, "fifo_not_full_after_read_all");
        
        // Test 5: fifo_empty_with_read_attempt - Read from empty after full cycle
        read_data();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_empty_with_read_attempt_after_full_cycle");
        check_full(0, "fifo_empty_with_read_attempt_after_full_cycle_full_check");
        
        // Test 6: fifo_is_empty - Write one, read one, check empty
        write_data(8'h5A);
        @(posedge clk);
        #1;
        check_empty(0, "fifo_not_empty_after_single_write");
        
        read_data();
        @(posedge clk);
        #1;
        check_dout(8'h5A, "fifo_read_single_data");
        check_empty(1, "fifo_is_empty_after_single_read");
        check_full(0, "fifo_not_full_after_single_read");
        
        // Test 7: fifo_empty_with_read_attempt - Multiple reads from empty
        read_data();
        read_data();
        read_data();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_empty_with_multiple_read_attempts");
        check_full(0, "fifo_empty_with_multiple_read_attempts_full_check");
        
        // Test 8: fifo_is_empty - Write 3, read 3, check empty
        write_data(8'h01);
        write_data(8'h02);
        write_data(8'h03);
        @(posedge clk);
        #1;
        check_empty(0, "fifo_not_empty_after_three_writes");
        
        read_data();
        read_data();
        read_data();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_is_empty_after_three_reads");
        check_full(0, "fifo_not_full_after_three_reads");
        
        // Test 9: fifo_empty_with_read_attempt - Read with we=0, re=1 on empty
        // Ensure FIFO is empty
        apply_clear();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_empty_before_read_attempt");
        
        // Attempt read with re=1, we=0
        @(negedge clk);
        re = 1;
        we = 0;
        @(negedge clk);
        re = 0;
        @(posedge clk);
        #1;
        check_empty(1, "fifo_empty_with_read_attempt_no_write");
        check_full(0, "fifo_empty_with_read_attempt_no_write_full_check");
        
        // Test 10: fifo_is_empty - Write after empty read attempt
        write_data(8'hDE);
        @(posedge clk);
        #1;
        check_empty(0, "fifo_not_empty_after_write_following_read_attempt");
        
        read_data();
        @(posedge clk);
        #1;
        check_dout(8'hDE, "fifo_read_data_after_read_attempt");
        check_empty(1, "fifo_is_empty_after_final_read");
        check_full(0, "fifo_not_full_after_final_read");
        
        // Test 11: fifo_empty_with_read_attempt - Simultaneous write and read on empty
        // Write and read at same time on empty FIFO
        @(negedge clk);
        din = 8'h77;
        we = 1;
        re = 1;
        @(negedge clk);
        we = 0;
        re = 0;
        din = 0;
        @(posedge clk);
        #1;
        // After simultaneous write and read on empty, FIFO should be empty
        check_empty(1, "fifo_empty_after_simultaneous_write_read_on_empty");
        check_full(0, "fifo_not_full_after_simultaneous_write_read_on_empty");
        
        // Test 12: fifo_is_empty - Verify empty after reset with data in FIFO
        // Fill FIFO first
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        @(posedge clk);
        #1;
        check_empty(0, "fifo_not_empty_before_reset");
        
        // Reset
        apply_reset();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_is_empty_after_reset_with_data");
        check_full(0, "fifo_not_full_after_reset_with_data");
        
        // Test 13: fifo_empty_with_read_attempt - Read after reset
        read_data();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_empty_with_read_attempt_after_reset");
        check_full(0, "fifo_empty_with_read_attempt_after_reset_full_check");
        
        // Test 14: fifo_is_empty - Write after reset
        write_data(8'h99);
        @(posedge clk);
        #1;
        check_empty(0, "fifo_not_empty_after_write_post_reset");
        
        read_data();
        @(posedge clk);
        #1;
        check_dout(8'h99, "fifo_read_data_post_reset");
        check_empty(1, "fifo_is_empty_after_read_post_reset");
        check_full(0, "fifo_not_full_after_read_post_reset");
        
        // Test 15: fifo_empty_with_read_attempt - Multiple read attempts on empty
        // Ensure empty
        apply_clear();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_empty_before_multiple_read_attempts");
        
        // Multiple read attempts
        repeat(5) begin
            read_data();
        end
        @(posedge clk);
        #1;
        check_empty(1, "fifo_empty_after_multiple_read_attempts");
        check_full(0, "fifo_not_full_after_multiple_read_attempts");
        
        // Test 16: fifo_is_empty - Write 2, read 1, write 1, read 2
        write_data(8'hAA);
        write_data(8'hBB);
        @(posedge clk);
        #1;
        check_empty(0, "fifo_not_empty_after_two_writes");
        
        read_data();
        @(posedge clk);
        #1;
        check_dout(8'hAA, "fifo_read_data_AA");
        check_empty(0, "fifo_not_empty_after_one_read");
        
        write_data(8'hCC);
        @(posedge clk);
        #1;
        check_empty(0, "fifo_not_empty_after_write_CC");
        
        read_data();
        @(posedge clk);
        #1;
        check_dout(8'hBB, "fifo_read_data_BB");
        check_empty(0, "fifo_not_empty_after_read_BB");
        
        read_data();
        @(posedge clk);
        #1;
        check_dout(8'hCC, "fifo_read_data_CC");
        check_empty(1, "fifo_is_empty_after_final_read_CC");
        check_full(0, "fifo_not_full_after_final_read_CC");
        
        // Test 17: fifo_empty_with_read_attempt - Read with re=1, we=1 on empty
        // Ensure empty
        apply_clear();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_empty_before_simultaneous_operation");
        
        // Simultaneous read and write on empty
        @(negedge clk);
        din = 8'h5E;
        we = 1;
        re = 1;
        @(negedge clk);
        we = 0;
        re = 0;
        din = 0;
        @(posedge clk);
        #1;
        // After simultaneous write and read on empty, FIFO should be empty
        check_empty(1, "fifo_empty_after_simultaneous_operation");
        check_full(0, "fifo_not_full_after_simultaneous_operation");
        
        // Test 18: fifo_is_empty - Verify empty flag with data width boundary
        // Write max value
        write_data({dw{1'b1}});
        @(posedge clk);
        #1;
        check_empty(0, "fifo_not_empty_after_max_write");
        
        read_data();
        @(posedge clk);
        #1;
        check_dout({dw{1'b1}}, "fifo_read_max_data");
        check_empty(1, "fifo_is_empty_after_max_read");
        check_full(0, "fifo_not_full_after_max_read");
        
        // Test 19: fifo_empty_with_read_attempt - Read with re=1 on empty after various operations
        // Write and read to create empty state
        write_data(8'h12);
        read_data();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_empty_after_write_read_cycle");
        
        // Read attempt
        read_data();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_empty_with_read_attempt_after_cycle");
        check_full(0, "fifo_not_full_after_read_attempt_after_cycle");
        
        // Test 20: fifo_is_empty - Final check with empty FIFO
        apply_clear();
        @(posedge clk);
        #1;
        check_empty(1, "fifo_is_empty_final_check");
        check_full(0, "fifo_not_full_final_check");
        
        // All tests passed
        $display("PASS: [REQ_EMPTY_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_GRAY_BIT_MANAGEMENT =====
module tb_REQ_GRAY_BIT_MANAGEMENT;
    reg __req_done = 1'b0;
    // Parameters
    parameter DW = 8;
    
    // DUT signals
    logic clk, rst, clr, we, re;
    logic [DW-1:0] din, dout;
    logic full, empty;
    
    // Testbench control
    int error_count = 0;
    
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
    
    // Task to read data
    task read_data();
        @(negedge clk);
        re = 1;
        we = 0;
        @(posedge clk);
        @(negedge clk);
        re = 0;
    endtask
    
    // Test 1: gray_bit_cleared_on_read
    task test_gray_bit_cleared_on_read();
        logic [DW-1:0] expected_dout;
        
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
        expected_dout = 8'h11;
        read_data();
        
        // Check dout
        @(negedge clk);
        if (dout !== expected_dout) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Read data mismatch. Expected %h, got %h", expected_dout, dout); end
        end
        
        // After reading, FIFO should not be full and not empty
        if (full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after read"); end
        end
        if (empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after read"); end
        end
        
        // Read remaining elements to empty the FIFO
        read_data(); // reads 0x22
        read_data(); // reads 0x33
        read_data(); // reads 0x44
        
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
    tb_REQ_CLEAR_OPERATION u_REQ_CLEAR_OPERATION();
    tb_REQ_WRITE_OPERATION u_REQ_WRITE_OPERATION();
    tb_REQ_READ_OPERATION u_REQ_READ_OPERATION();
    tb_REQ_FULL_FLAG u_REQ_FULL_FLAG();
    tb_REQ_EMPTY_FLAG u_REQ_EMPTY_FLAG();
    tb_REQ_GRAY_BIT_MANAGEMENT u_REQ_GRAY_BIT_MANAGEMENT();

    initial begin
        wait (u_REQ_ASYNC_RESET.__req_done && u_REQ_CLEAR_OPERATION.__req_done && u_REQ_WRITE_OPERATION.__req_done && u_REQ_READ_OPERATION.__req_done && u_REQ_FULL_FLAG.__req_done && u_REQ_EMPTY_FLAG.__req_done && u_REQ_GRAY_BIT_MANAGEMENT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
