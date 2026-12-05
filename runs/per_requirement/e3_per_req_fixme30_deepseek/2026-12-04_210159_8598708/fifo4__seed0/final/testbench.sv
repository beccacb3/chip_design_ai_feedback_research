`timescale 1ns/1ps

// ===== Requirement Group: REQ_CLEAR_OPERATION =====
module tb_REQ_CLEAR_OPERATION;
    reg __req_done = 1'b0;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: full flag not cleared after clear", scenario); end
            end
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] %s: empty flag not set after clear", scenario); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] clear_asserted: FIFO should not be empty before clear"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] clear_asserted: FIFO should be full before clear"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] clear_asserted_with_we: FIFO should be empty after clear with WE"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] post_clear: FIFO should not be empty after write"); end
        end
        if (dout !== 8'hAB) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] post_clear: dout mismatch after write, expected %h got %h", 8'hAB, dout); end
        end
        read_data();
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] post_clear: FIFO should be empty after read"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] full_fifo: FIFO should be full"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] write_after_clear: dout mismatch, expected %h got %h", 8'hB1, dout); end
        end
        read_data();
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLEAR_OPERATION] write_after_clear: FIFO should be empty after read"); end
        end
        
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

// ===== Requirement Group: REQ_READ_OPERATION =====
module tb_REQ_READ_OPERATION;
    reg __req_done = 1'b0;
    parameter DW = 8;
    
    // DUT signals
    logic clk, rst, clr, we, re;
    logic [DW-1:0] din, dout;
    logic full, empty;
    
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Expected dout=0x%0h, got 0x%0h", scenario, expected_data, dout); end
        end
        re = 0;
        @(negedge clk); // Wait for combinational outputs to settle
    endtask
    
    // Task to check empty flag
    task check_empty(input string scenario);
        if (empty !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Expected empty=1, got %0b", scenario, empty); end
        end
    endtask
    
    // Task to check full flag
    task check_full(input string scenario);
        if (full !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Expected full=1, got %0b", scenario, full); end
        end
    endtask
    
    // Task to check not empty
    task check_not_empty(input string scenario);
        if (empty !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Expected empty=0, got %0b", scenario, empty); end
        end
    endtask
    
    // Task to check not full
    task check_not_full(input string scenario);
        if (full !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Expected full=0, got %0b", scenario, full); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_when_empty - Expected empty=1"); end
        end
        re = 0;
        @(negedge clk);
        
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] simultaneous_rw - Expected dout=0x12, got 0x%0h", dout); end
        end
        we = 0;
        re = 0;
        din = 0;
        @(negedge clk);
        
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_GRAY_BIT_MANAGEMENT =====
module tb_REQ_GRAY_BIT_MANAGEMENT;
    reg __req_done = 1'b0;
    parameter dw = 8;
    
    // DUT signals
    reg clk, rst, clr, we, re;
    reg [dw:1] din;
    wire [dw:1] dout;
    wire full, empty;
    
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
    task write_data(input [dw:1] data);
        begin
            @(negedge clk);
            we = 1;
            din = data;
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
    
    // Task to fill FIFO completely
    task fill_fifo;
        begin
            write_data(8'h11);
            write_data(8'h22);
            write_data(8'h33);
            write_data(8'h44);
        end
    endtask
    
    // Test 1: gray_bit_cleared_on_read
    task test_gray_bit_cleared_on_read;
        begin
            $display("  [TEST] gray_bit_cleared_on_read");
            apply_reset();
            
            // Fill FIFO to make it full (gb should be set)
            fill_fifo();
            
            // Verify full
            if (!full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be full after filling 4 entries"); end
            end
            
            // Read one entry - this should clear gb
            read_data();
            
            // After read, FIFO should not be full and not empty
            if (full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after one read"); end
            end
            if (empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after one read from full state"); end
            end
            
            // Read remaining 3 entries to empty the FIFO
            read_data();
            read_data();
            read_data();
            
            // Verify empty
            if (!empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after reading all entries"); end
            end
            
            // Write one entry and verify it's not full (gb was cleared)
            write_data(8'h55);
            if (full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after writing one entry to empty FIFO"); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: gray_bit_cleared_on_reset
    task test_gray_bit_cleared_on_reset;
        begin
            $display("  [TEST] gray_bit_cleared_on_reset");
            apply_reset();
            
            // Fill FIFO to make it full
            fill_fifo();
            
            // Verify full
            if (!full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be full before reset"); end
            end
            
            // Apply reset
            apply_reset();
            
            // After reset, FIFO should be empty and not full
            if (!empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after reset"); end
            end
            if (full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after reset"); end
            end
            
            // Write one entry and verify it's not full (gb was cleared by reset)
            write_data(8'h66);
            if (full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after writing to reset FIFO"); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: gray_bit_cleared_on_clear
    task test_gray_bit_cleared_on_clear;
        begin
            $display("  [TEST] gray_bit_cleared_on_clear");
            apply_reset();
            
            // Fill FIFO to make it full
            fill_fifo();
            
            // Verify full
            if (!full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be full before clear"); end
            end
            
            // Apply clear
            apply_clear();
            
            // After clear, FIFO should be empty and not full
            if (!empty) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after clear"); end
            end
            if (full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after clear"); end
            end
            
            // Write one entry and verify it's not full (gb was cleared by clear)
            write_data(8'h77);
            if (full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after writing to cleared FIFO"); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_GRAY_BIT_MANAGEMENT tests...");
        
        // Initialize signals
        rst = 1;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;
        
        // Wait for initial stabilization
        @(negedge clk);
        
        // Run tests
        test_gray_bit_cleared_on_read();
        test_gray_bit_cleared_on_reset();
        test_gray_bit_cleared_on_clear();
        
        // All tests passed
        $display("PASS: [REQ_GRAY_BIT_MANAGEMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Testbench timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module fifo4_combined_tb;
    tb_REQ_CLEAR_OPERATION u_REQ_CLEAR_OPERATION();
    tb_REQ_READ_OPERATION u_REQ_READ_OPERATION();
    tb_REQ_GRAY_BIT_MANAGEMENT u_REQ_GRAY_BIT_MANAGEMENT();

    initial begin
        wait (u_REQ_CLEAR_OPERATION.__req_done && u_REQ_READ_OPERATION.__req_done && u_REQ_GRAY_BIT_MANAGEMENT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
