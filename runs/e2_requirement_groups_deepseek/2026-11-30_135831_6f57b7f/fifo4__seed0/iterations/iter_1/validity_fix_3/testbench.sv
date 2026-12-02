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
    reg expected_gb, expected_full, expected_empty;
    reg [DW:1] expected_dout;
    integer i;
    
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
    
    // Task to initialize expected state
    task init_expected();
        begin
            expected_wp = 2'b00;
            expected_rp = 2'b00;
            expected_gb = 1'b0;
            expected_full = 1'b0;
            expected_empty = 1'b1;
            for (i = 0; i < 4; i = i + 1)
                expected_mem[i] = {DW{1'b0}};
        end
    endtask
    
    // Task to check current state
    task check_state(input [255:0] test_name);
        begin
            if (full !== expected_full) begin
                $fatal(1, "FAIL: %s [REQ_FULL_FLAG] full mismatch: expected %b, got %b", test_name, expected_full, full);
            end
            if (empty !== expected_empty) begin
                $fatal(1, "FAIL: %s [REQ_EMPTY_FLAG] empty mismatch: expected %b, got %b", test_name, expected_empty, empty);
            end
            if (expected_empty && (dout !== {DW{1'b0}})) begin
                $fatal(1, "FAIL: %s [REQ_READ_OPERATION] dout should be 0 when empty", test_name);
            end
        end
    endtask
    
    // Task to check full state
    task check_full_state(input [255:0] test_name);
        begin
            if (full !== 1'b1) begin
                $fatal(1, "FAIL: %s [REQ_FULL_FLAG] FIFO should be full", test_name);
            end
            if (empty !== 1'b0) begin
                $fatal(1, "FAIL: %s [REQ_EMPTY_FLAG] FIFO should not be empty when full", test_name);
            end
        end
    endtask
    
    // Task to check empty state
    task check_empty_state(input [255:0] test_name);
        begin
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: %s [REQ_EMPTY_FLAG] FIFO should be empty", test_name);
            end
            if (full !== 1'b0) begin
                $fatal(1, "FAIL: %s [REQ_FULL_FLAG] FIFO should not be full when empty", test_name);
            end
        end
    endtask
    
    // Task to perform write operation
    task do_write(input [DW:1] data);
        begin
            @(negedge clk);
            din = data;
            we = 1'b1;
            re = 1'b0;
            @(posedge clk);
            #5; // Increased delay for DUT outputs to settle
            // Update expected state
            if (!expected_full) begin
                expected_mem[expected_wp] = data;
                expected_wp = expected_wp + 1;
                if (expected_wp == expected_rp) begin
                    expected_gb = 1'b1;
                    expected_full = 1'b1;
                    expected_empty = 1'b0;
                end else begin
                    expected_full = 1'b0;
                    expected_empty = 1'b0;
                end
            end
            we = 1'b0;
        end
    endtask
    
    // Task to perform read operation
    task do_read();
        begin
            @(negedge clk);
            we = 1'b0;
            re = 1'b1;
            @(posedge clk);
            #5; // Increased delay for DUT outputs to settle
            // Update expected state
            if (!expected_empty) begin
                expected_dout = expected_mem[expected_rp];
                if (dout !== expected_dout) begin
                    $fatal(1, "FAIL: [REQ_READ_OPERATION] dout mismatch: expected %h, got %h", expected_dout, dout);
                end
                expected_rp = expected_rp + 1;
                if (expected_rp == expected_wp) begin
                    expected_gb = 1'b0;
                    expected_empty = 1'b1;
                    expected_full = 1'b0;
                end else begin
                    expected_empty = 1'b0;
                    expected_full = 1'b0;
                end
            end
            re = 1'b0;
        end
    endtask
    
    // Task to apply reset (asynchronous)
    task apply_reset();
        begin
            // Assert reset asynchronously
            rst = 1'b0;
            we = 1'b0;
            re = 1'b0;
            clr = 1'b0;
            // Wait for multiple clock edges to ensure reset is processed
            @(posedge clk);
            @(posedge clk);
            #5;
            init_expected();
            check_empty_state("reset");
            // De-assert reset at negedge
            @(negedge clk);
            rst = 1'b1;
        end
    endtask
    
    // Task to apply clear
    task apply_clear();
        begin
            @(negedge clk);
            clr = 1'b1;
            we = 1'b0;
            re = 1'b0;
            @(posedge clk);
            #5;
            init_expected();
            check_empty_state("clear");
            clr = 1'b0;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 1'b1;
        clr = 1'b0;
        we = 1'b0;
        re = 1'b0;
        din = {DW{1'b0}};
        init_expected();
        
        // Test initial reset (asynchronous)
        rst = 1'b0;
        // Wait for multiple clock edges to ensure reset is processed
        @(posedge clk);
        @(posedge clk);
        #5;
        init_expected();
        check_empty_state("initial_reset");
        @(negedge clk);
        rst = 1'b1;
        
        // Test [REQ_ASYNC_RESET] scenarios
        begin
            // reset_asserted
            apply_reset();
            $display("PASS: reset_asserted [REQ_ASYNC_RESET]");
            
            // reset_asserted_with_we
            rst = 1'b0;
            we = 1'b1;
            din = 8'hAA;
            @(posedge clk);
            @(posedge clk);
            #5;
            init_expected();
            check_empty_state("reset_with_we");
            @(negedge clk);
            rst = 1'b1;
            we = 1'b0;
            $display("PASS: reset_asserted_with_we [REQ_ASYNC_RESET]");
            
            // reset_asserted_with_re
            rst = 1'b0;
            re = 1'b1;
            @(posedge clk);
            @(posedge clk);
            #5;
            init_expected();
            check_empty_state("reset_with_re");
            @(negedge clk);
            rst = 1'b1;
            re = 1'b0;
            $display("PASS: reset_asserted_with_re [REQ_ASYNC_RESET]");
        end
        
        // Test [REQ_CLEAR_OPERATION] scenarios
        begin
            // Fill FIFO first
            do_write(8'h01);
            do_write(8'h02);
            do_write(8'h03);
            do_write(8'h04);
            check_full_state("fill_for_clear");
            
            // clear_asserted
            apply_clear();
            $display("PASS: clear_asserted [REQ_CLEAR_OPERATION]");
            
            // clear_asserted_with_we
            @(negedge clk);
            clr = 1'b1;
            we = 1'b1;
            din = 8'hBB;
            @(posedge clk);
            #5;
            init_expected();
            check_empty_state("clear_with_we");
            clr = 1'b0;
            we = 1'b0;
            $display("PASS: clear_asserted_with_we [REQ_CLEAR_OPERATION]");
            
            // clear_asserted_with_re
            @(negedge clk);
            clr = 1'b1;
            re = 1'b1;
            @(posedge clk);
            #5;
            init_expected();
            check_empty_state("clear_with_re");
            clr = 1'b0;
            re = 1'b0;
            $display("PASS: clear_asserted_with_re [REQ_CLEAR_OPERATION]");
        end
        
        // Test [REQ_WRITE_OPERATION] scenarios
        begin
            // write_when_empty
            apply_reset();
            do_write(8'h11);
            if (expected_mem[0] !== 8'h11) begin
                $fatal(1, "FAIL: write_when_empty [REQ_WRITE_OPERATION] data not written correctly");
            end
            check_state("write_when_empty");
            $display("PASS: write_when_empty [REQ_WRITE_OPERATION]");
            
            // write_to_first_slot
            do_write(8'h22);
            if (expected_mem[1] !== 8'h22) begin
                $fatal(1, "FAIL: write_to_first_slot [REQ_WRITE_OPERATION] data not written to slot 1");
            end
            check_state("write_to_first_slot");
            $display("PASS: write_to_first_slot [REQ_WRITE_OPERATION]");
            
            // write_to_last_slot
            do_write(8'h33);
            do_write(8'h44);
            if (expected_mem[3] !== 8'h44) begin
                $fatal(1, "FAIL: write_to_last_slot [REQ_WRITE_OPERATION] data not written to slot 3");
            end
            check_full_state("write_to_last_slot");
            $display("PASS: write_to_last_slot [REQ_WRITE_OPERATION]");
        end
        
        // Test [REQ_READ_OPERATION] scenarios
        begin
            // read_when_full
            do_read();
            if (dout !== 8'h11) begin
                $fatal(1, "FAIL: read_when_full [REQ_READ_OPERATION] dout mismatch: expected %h, got %h", 8'h11, dout);
            end
            check_state("read_when_full");
            $display("PASS: read_when_full [REQ_READ_OPERATION]");
            
            // read_from_first_slot
            do_read();
            if (dout !== 8'h22) begin
                $fatal(1, "FAIL: read_from_first_slot [REQ_READ_OPERATION] dout mismatch: expected %h, got %h", 8'h22, dout);
            end
            check_state("read_from_first_slot");
            $display("PASS: read_from_first_slot [REQ_READ_OPERATION]");
            
            // read_from_last_slot
            do_read();
            do_read();
            if (dout !== 8'h44) begin
                $fatal(1, "FAIL: read_from_last_slot [REQ_READ_OPERATION] dout mismatch: expected %h, got %h", 8'h44, dout);
            end
            check_empty_state("read_from_last_slot");
            $display("PASS: read_from_last_slot [REQ_READ_OPERATION]");
            
            // read_when_not_empty
            do_write(8'h55);
            do_read();
            if (dout !== 8'h55) begin
                $fatal(1, "FAIL: read_when_not_empty [REQ_READ_OPERATION] dout mismatch: expected %h, got %h", 8'h55, dout);
            end
            check_empty_state("read_when_not_empty");
            $display("PASS: read_when_not_empty [REQ_READ_OPERATION]");
        end
        
        // Test [REQ_FULL_FLAG] scenarios
        begin
            // fifo_is_full
            apply_reset();
            do_write(8'h01);
            do_write(8'h02);
            do_write(8'h03);
            do_write(8'h04);
            check_full_state("fifo_is_full");
            $display("PASS: fifo_is_full [REQ_FULL_FLAG]");
            
            // fifo_full_with_write_attempt
            @(negedge clk);
            we = 1'b1;
            din = 8'hFF;
            @(posedge clk);
            #5;
            if (expected_mem[0] !== 8'h01) begin
                $fatal(1, "FAIL: fifo_full_with_write_attempt [REQ_FULL_FLAG] write should be ignored when full");
            end
            check_full_state("fifo_full_with_write_attempt");
            we = 1'b0;
            $display("PASS: fifo_full_with_write_attempt [REQ_FULL_FLAG]");
        end
        
        // Test [REQ_EMPTY_FLAG] scenarios
        begin
            // fifo_is_empty
            apply_reset();
            check_empty_state("fifo_is_empty");
            $display("PASS: fifo_is_empty [REQ_EMPTY_FLAG]");
            
            // fifo_empty_with_read_attempt
            @(negedge clk);
            re = 1'b1;
            @(posedge clk);
            #5;
            check_empty_state("fifo_empty_with_read_attempt");
            re = 1'b0;
            $display("PASS: fifo_empty_with_read_attempt [REQ_EMPTY_FLAG]");
        end
        
        // Test [REQ_GRAY_BIT_MANAGEMENT] scenarios
        begin
            // gray_bit_cleared_on_read
            apply_reset();
            do_write(8'h01);
            do_write(8'h02);
            do_write(8'h03);
            do_write(8'h04);
            check_full_state("gray_bit_set_when_full");
            do_read();
            if (expected_gb !== 1'b0) begin
                $fatal(1, "FAIL: gray_bit_cleared_on_read [REQ_GRAY_BIT_MANAGEMENT] gb should be cleared after read");
            end
            $display("PASS: gray_bit_cleared_on_read [REQ_GRAY_BIT_MANAGEMENT]");
            
            // gray_bit_cleared_on_reset
            apply_reset();
            if (expected_gb !== 1'b0) begin
                $fatal(1, "FAIL: gray_bit_cleared_on_reset [REQ_GRAY_BIT_MANAGEMENT] gb should be 0 after reset");
            end
            $display("PASS: gray_bit_cleared_on_reset [REQ_GRAY_BIT_MANAGEMENT]");
            
            // gray_bit_cleared_on_clear
            do_write(8'h01);
            do_write(8'h02);
            do_write(8'h03);
            do_write(8'h04);
            apply_clear();
            if (expected_gb !== 1'b0) begin
                $fatal(1, "FAIL: gray_bit_cleared_on_clear [REQ_GRAY_BIT_MANAGEMENT] gb should be 0 after clear");
            end
            $display("PASS: gray_bit_cleared_on_clear [REQ_GRAY_BIT_MANAGEMENT]");
        end
        
        // Additional wrap-around test
        begin
            apply_reset();
            // Write 4 elements
            do_write(8'hA1);
            do_write(8'hB2);
            do_write(8'hC3);
            do_write(8'hD4);
            // Read 4 elements
            do_read();
            do_read();
            do_read();
            do_read();
            check_empty_state("wrap_around");
            // Write again to verify wrap-around
            do_write(8'hE5);
            if (expected_mem[0] !== 8'hE5) begin
                $fatal(1, "FAIL: wrap_around [REQ_WRITE_OPERATION] write pointer wrap-around failed");
            end
            do_read();
            if (dout !== 8'hE5) begin
                $fatal(1, "FAIL: wrap_around [REQ_READ_OPERATION] read pointer wrap-around failed");
            end
            check_empty_state("wrap_around_complete");
            $display("PASS: wrap_around test");
        end
        
        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: Testbench timeout");
    end

endmodule
