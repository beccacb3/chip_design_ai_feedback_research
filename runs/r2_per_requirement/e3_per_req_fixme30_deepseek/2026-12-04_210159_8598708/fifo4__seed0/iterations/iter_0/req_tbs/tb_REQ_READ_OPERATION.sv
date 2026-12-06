`timescale 1ns/1ps

module tb_REQ_READ_OPERATION;
    parameter DW = 8;
    
    // DUT signals
    logic clk, rst, clr, we, re;
    logic [DW-1:0] din, dout;
    logic full, empty;
    
    // Testbench control
    integer errors = 0;
    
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
        @(posedge clk);
        #1;
        if (dout !== expected_data) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Expected dout=0x%0h, got 0x%0h", scenario, expected_data, dout);
        end
        @(negedge clk);
        re = 0;
    endtask
    
    // Task to check empty flag
    task check_empty(input string scenario);
        if (empty !== 1) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Expected empty=1, got %0b", scenario, empty);
        end
    endtask
    
    // Task to check full flag
    task check_full(input string scenario);
        if (full !== 1) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Expected full=1, got %0b", scenario, full);
        end
    endtask
    
    // Task to check not empty
    task check_not_empty(input string scenario);
        if (empty !== 0) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Expected empty=0, got %0b", scenario, empty);
        end
    endtask
    
    // Task to check not full
    task check_not_full(input string scenario);
        if (full !== 0) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Expected full=0, got %0b", scenario, full);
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
        
        // Test 1: read_when_not_empty
        reset_fifo();
        write_data(8'hA5);
        check_not_empty("read_when_not_empty");
        read_and_check(8'hA5, "read_when_not_empty");
        check_empty("read_when_not_empty");
        
        // Test 2: read_from_first_slot
        reset_fifo();
        write_data(8'h11);
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        check_full("read_from_first_slot");
        read_and_check(8'h11, "read_from_first_slot");
        check_not_full("read_from_first_slot");
        read_and_check(8'h22, "read_from_first_slot");
        read_and_check(8'h33, "read_from_first_slot");
        read_and_check(8'h44, "read_from_first_slot");
        check_empty("read_from_first_slot");
        
        // Test 3: read_from_last_slot
        reset_fifo();
        write_data(8'hAA);
        write_data(8'hBB);
        write_data(8'hCC);
        write_data(8'hDD);
        check_full("read_from_last_slot");
        read_and_check(8'hAA, "read_from_last_slot");
        read_and_check(8'hBB, "read_from_last_slot");
        read_and_check(8'hCC, "read_from_last_slot");
        read_and_check(8'hDD, "read_from_last_slot");
        check_empty("read_from_last_slot");
        
        // Test 4: read_when_full
        reset_fifo();
        write_data(8'h01);
        write_data(8'h02);
        write_data(8'h03);
        write_data(8'h04);
        check_full("read_when_full");
        read_and_check(8'h01, "read_when_full");
        check_not_full("read_when_full");
        check_not_empty("read_when_full");
        
        // Test wrap-around behavior
        // Fill FIFO, read all, then write and read again to test pointer wrap
        reset_fifo();
        write_data(8'h10);
        write_data(8'h20);
        write_data(8'h30);
        write_data(8'h40);
        read_and_check(8'h10, "wrap_around");
        read_and_check(8'h20, "wrap_around");
        read_and_check(8'h30, "wrap_around");
        read_and_check(8'h40, "wrap_around");
        check_empty("wrap_around");
        
        // Write again to test wrap-around of write pointer
        write_data(8'h50);
        write_data(8'h60);
        write_data(8'h70);
        write_data(8'h80);
        check_full("wrap_around");
        read_and_check(8'h50, "wrap_around");
        read_and_check(8'h60, "wrap_around");
        read_and_check(8'h70, "wrap_around");
        read_and_check(8'h80, "wrap_around");
        check_empty("wrap_around");
        
        // Test read when empty (should not change dout)
        reset_fifo();
        check_empty("read_when_empty");
        @(negedge clk);
        re = 1;
        @(posedge clk);
        #1;
        if (empty !== 1) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] read_when_empty - Expected empty=1");
        end
        @(negedge clk);
        re = 0;
        
        // Test clear operation
        reset_fifo();
        write_data(8'h99);
        write_data(8'h88);
        @(negedge clk);
        clr = 1;
        @(negedge clk);
        clr = 0;
        check_empty("clear_operation");
        
        // Test simultaneous read and write
        reset_fifo();
        write_data(8'h12);
        write_data(8'h34);
        @(negedge clk);
        we = 1;
        re = 1;
        din = 8'h56;
        @(posedge clk);
        #1;
        if (dout !== 8'h12) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] simultaneous_rw - Expected dout=0x12, got 0x%0h", dout);
        end
        @(negedge clk);
        we = 0;
        re = 0;
        din = 0;
        
        // Verify remaining data
        read_and_check(8'h34, "simultaneous_rw");
        read_and_check(8'h56, "simultaneous_rw");
        check_empty("simultaneous_rw");
        
        // Test read pointer increment with wrap
        reset_fifo();
        write_data(8'h01);
        write_data(8'h02);
        write_data(8'h03);
        write_data(8'h04);
        // Read all 4 elements
        read_and_check(8'h01, "pointer_wrap");
        read_and_check(8'h02, "pointer_wrap");
        read_and_check(8'h03, "pointer_wrap");
        read_and_check(8'h04, "pointer_wrap");
        check_empty("pointer_wrap");
        
        // Write new data to verify read pointer wrapped correctly
        write_data(8'h05);
        write_data(8'h06);
        read_and_check(8'h05, "pointer_wrap");
        read_and_check(8'h06, "pointer_wrap");
        check_empty("pointer_wrap");
        
        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_READ_OPERATION] Simulation timeout");
    end

endmodule
