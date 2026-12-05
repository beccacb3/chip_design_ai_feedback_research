`timescale 1ns/1ps

module tb_fifo4;
    parameter dw = 8;
    
    // DUT signals
    reg clk, rst, clr, we, re;
    reg [dw:1] din;
    wire [dw:1] dout;
    wire full, empty;
    
    // Testbench control
    integer test_count = 0;
    
    // Expected values
    reg [dw:1] expected_mem [0:3];
    reg [1:0] expected_wp, expected_rp;
    reg expected_gb, expected_full, expected_empty;
    reg [dw:1] expected_dout;
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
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
    
    // Task to initialize expected state
    task init_expected();
        begin
            expected_wp = 0;
            expected_rp = 0;
            expected_gb = 0;
            expected_full = 0;
            expected_empty = 1;
            expected_dout = 0;
            for (int i = 0; i < 4; i++) expected_mem[i] = 0;
        end
    endtask
    
    // Task to check current state
    task check_state(input [127:0] test_name);
        begin
            test_count++;
            #1; // Allow combinational logic to settle
            if (full !== expected_full) begin
                $fatal(1, "FAIL [%0s]: full mismatch. Expected %0b, got %0b", test_name, expected_full, full);
            end
            if (empty !== expected_empty) begin
                $fatal(1, "FAIL [%0s]: empty mismatch. Expected %0b, got %0b", test_name, expected_empty, empty);
            end
            // Only check dout when FIFO is not empty (specification only defines dout during read)
            if (!expected_empty && dout !== expected_dout) begin
                $fatal(1, "FAIL [%0s]: dout mismatch. Expected %0h, got %0h", test_name, expected_dout, dout);
            end
        end
    endtask
    
    // Task to apply asynchronous reset
    task apply_reset();
        begin
            // Assert reset asynchronously
            rst = 0;
            clr = 0;
            we = 0;
            re = 0;
            din = 0;
            #1; // Hold reset for a short time
            // Wait for a clock edge while reset is asserted
            @(posedge clk);
            #1;
            // Release reset
            rst = 1;
            // Wait for the next clock edge to ensure DUT settles
            @(posedge clk);
            #1;
            init_expected();
            check_state("reset");
        end
    endtask
    
    // Task to apply clear
    task apply_clear();
        begin
            clr = 1;
            we = 0;
            re = 0;
            din = 0;
            #1;
            @(posedge clk);
            #1;
            clr = 0;
            @(posedge clk);
            #1;
            init_expected();
            check_state("clear");
        end
    endtask
    
    // Task to perform write
    task do_write(input [dw:1] data);
        begin
            we = 1;
            din = data;
            @(posedge clk);
            #1;
            we = 0;
            din = 0;
            
            // Update expected state after clock edge
            if (!expected_full) begin
                expected_mem[expected_wp] = data;
                expected_wp = expected_wp + 1;
                if (expected_wp == expected_rp) begin
                    expected_gb = 1;
                    expected_full = 1;
                    expected_empty = 0;
                end else begin
                    expected_full = 0;
                    expected_empty = 0;
                end
            end
            #1; // Allow DUT combinational outputs to settle
        end
    endtask
    
    // Task to perform read
    task do_read();
        begin
            re = 1;
            @(posedge clk);
            #1;
            re = 0;
            
            // Update expected state after clock edge
            if (!expected_empty) begin
                expected_dout = expected_mem[expected_rp];
                expected_rp = expected_rp + 1;
                if (expected_rp == expected_wp) begin
                    expected_gb = 0;
                    expected_empty = 1;
                    expected_full = 0;
                end else begin
                    expected_empty = 0;
                    expected_full = 0;
                end
            end
            #1; // Allow DUT combinational outputs to settle
        end
    endtask
    
    // Test 1: [REQ_ASYNC_RESET] reset_asserted
    task test_reset_asserted();
        begin
            // Fill FIFO first
            apply_reset();
            for (int i = 0; i < 4; i++) do_write(i+1);
            check_state("reset_asserted_pre");
            
            // Apply reset asynchronously
            rst = 0;
            #1;
            @(posedge clk);
            #1;
            rst = 1;
            @(posedge clk);
            #1;
            init_expected();
            check_state("reset_asserted");
        end
    endtask
    
    // Test 2: [REQ_ASYNC_RESET] reset_asserted_with_we
    task test_reset_asserted_with_we();
        begin
            apply_reset();
            // Assert reset with write enable
            rst = 0;
            we = 1;
            din = 8'hAA;
            #1;
            @(posedge clk);
            #1;
            rst = 1;
            we = 0;
            din = 0;
            @(posedge clk);
            #1;
            init_expected();
            check_state("reset_asserted_with_we");
        end
    endtask
    
    // Test 3: [REQ_ASYNC_RESET] reset_asserted_with_re
    task test_reset_asserted_with_re();
        begin
            apply_reset();
            // Fill one element
            do_write(8'h55);
            
            // Assert reset with read enable
            rst = 0;
            re = 1;
            #1;
            @(posedge clk);
            #1;
            rst = 1;
            re = 0;
            @(posedge clk);
            #1;
            init_expected();
            check_state("reset_asserted_with_re");
        end
    endtask
    
    // Test 4: [REQ_CLEAR_OPERATION] clear_asserted
    task test_clear_asserted();
        begin
            apply_reset();
            // Fill FIFO
            for (int i = 0; i < 4; i++) do_write(i+1);
            check_state("clear_asserted_pre");
            
            // Apply clear
            apply_clear();
            check_state("clear_asserted");
        end
    endtask
    
    // Test 5: [REQ_CLEAR_OPERATION] clear_asserted_with_we
    task test_clear_asserted_with_we();
        begin
            apply_reset();
            // Fill one element
            do_write(8'h33);
            
            // Assert clear with write enable
            clr = 1;
            we = 1;
            din = 8'hFF;
            #1;
            @(posedge clk);
            #1;
            clr = 0;
            we = 0;
            din = 0;
            @(posedge clk);
            #1;
            init_expected();
            check_state("clear_asserted_with_we");
        end
    endtask
    
    // Test 6: [REQ_CLEAR_OPERATION] clear_asserted_with_re
    task test_clear_asserted_with_re();
        begin
            apply_reset();
            // Fill one element
            do_write(8'h44);
            
            // Assert clear with read enable
            clr = 1;
            re = 1;
            #1;
            @(posedge clk);
            #1;
            clr = 0;
            re = 0;
            @(posedge clk);
            #1;
            init_expected();
            check_state("clear_asserted_with_re");
        end
    endtask
    
    // Test 7: [REQ_WRITE_OPERATION] write_when_not_full
    task test_write_when_not_full();
        begin
            apply_reset();
            do_write(8'h11);
            check_state("write_when_not_full");
            if (expected_mem[0] !== 8'h11) begin
                $fatal(1, "FAIL [REQ_WRITE_OPERATION]: write_when_not_full - memory[0] mismatch");
            end
        end
    endtask
    
    // Test 8: [REQ_WRITE_OPERATION] write_to_first_slot
    task test_write_to_first_slot();
        begin
            apply_reset();
            do_write(8'hAB);
            check_state("write_to_first_slot");
            if (expected_mem[0] !== 8'hAB) begin
                $fatal(1, "FAIL [REQ_WRITE_OPERATION]: write_to_first_slot - memory[0] mismatch");
            end
        end
    endtask
    
    // Test 9: [REQ_WRITE_OPERATION] write_to_last_slot
    task test_write_to_last_slot();
        begin
            apply_reset();
            // Write 3 elements to reach last slot
            do_write(8'h01);
            do_write(8'h02);
            do_write(8'h03);
            // Write to last slot (index 3)
            do_write(8'h04);
            check_state("write_to_last_slot");
            if (expected_mem[3] !== 8'h04) begin
                $fatal(1, "FAIL [REQ_WRITE_OPERATION]: write_to_last_slot - memory[3] mismatch");
            end
        end
    endtask
    
    // Test 10: [REQ_WRITE_OPERATION] write_when_empty
    task test_write_when_empty();
        begin
            apply_reset();
            check_state("write_when_empty_pre");
            do_write(8'h77);
            check_state("write_when_empty");
            if (expected_empty !== 0) begin
                $fatal(1, "FAIL [REQ_WRITE_OPERATION]: write_when_empty - FIFO should not be empty after write");
            end
        end
    endtask
    
    // Test 11: [REQ_READ_OPERATION] read_when_not_empty
    task test_read_when_not_empty();
        begin
            apply_reset();
            do_write(8'h12);
            do_read();
            check_state("read_when_not_empty");
            if (expected_dout !== 8'h12) begin
                $fatal(1, "FAIL [REQ_READ_OPERATION]: read_when_not_empty - dout mismatch");
            end
        end
    endtask
    
    // Test 12: [REQ_READ_OPERATION] read_from_first_slot
    task test_read_from_first_slot();
        begin
            apply_reset();
            do_write(8'h34);
            do_read();
            check_state("read_from_first_slot");
            if (expected_dout !== 8'h34) begin
                $fatal(1, "FAIL [REQ_READ_OPERATION]: read_from_first_slot - dout mismatch");
            end
        end
    endtask
    
    // Test 13: [REQ_READ_OPERATION] read_from_last_slot
    task test_read_from_last_slot();
        begin
            apply_reset();
            // Fill FIFO
            for (int i = 0; i < 4; i++) do_write(i+1);
            // Read 3 elements to reach last slot
            do_read();
            do_read();
            do_read();
            // Read from last slot (index 3)
            do_read();
            check_state("read_from_last_slot");
            if (expected_dout !== 8'h04) begin
                $fatal(1, "FAIL [REQ_READ_OPERATION]: read_from_last_slot - dout mismatch");
            end
        end
    endtask
    
    // Test 14: [REQ_READ_OPERATION] read_when_full
    task test_read_when_full();
        begin
            apply_reset();
            // Fill FIFO to full
            for (int i = 0; i < 4; i++) do_write(i+1);
            check_state("read_when_full_pre");
            do_read();
            check_state("read_when_full");
            if (expected_full !== 0) begin
                $fatal(1, "FAIL [REQ_READ_OPERATION]: read_when_full - FIFO should not be full after read");
            end
        end
    endtask
    
    // Test 15: [REQ_FULL_FLAG] fifo_is_full
    task test_fifo_is_full();
        begin
            apply_reset();
            // Fill FIFO to full
            for (int i = 0; i < 4; i++) do_write(i+1);
            check_state("fifo_is_full");
            if (full !== 1) begin
                $fatal(1, "FAIL [REQ_FULL_FLAG]: fifo_is_full - full flag not asserted");
            end
        end
    endtask
    
    // Test 16: [REQ_FULL_FLAG] fifo_full_with_write_attempt
    task test_fifo_full_with_write_attempt();
        begin
            apply_reset();
            // Fill FIFO to full
            for (int i = 0; i < 4; i++) do_write(i+1);
            check_state("fifo_full_with_write_attempt_pre");
            
            // Attempt write when full
            we = 1;
            din = 8'hFF;
            @(posedge clk);
            #1;
            we = 0;
            din = 0;
            #1; // Allow combinational outputs to settle
            check_state("fifo_full_with_write_attempt");
            if (full !== 1) begin
                $fatal(1, "FAIL [REQ_FULL_FLAG]: fifo_full_with_write_attempt - full flag not maintained");
            end
        end
    endtask
    
    // Test 17: [REQ_EMPTY_FLAG] fifo_is_empty
    task test_fifo_is_empty();
        begin
            apply_reset();
            check_state("fifo_is_empty");
            if (empty !== 1) begin
                $fatal(1, "FAIL [REQ_EMPTY_FLAG]: fifo_is_empty - empty flag not asserted");
            end
        end
    endtask
    
    // Test 18: [REQ_EMPTY_FLAG] fifo_empty_with_read_attempt
    task test_fifo_empty_with_read_attempt();
        begin
            apply_reset();
            check_state("fifo_empty_with_read_attempt_pre");
            
            // Attempt read when empty
            re = 1;
            @(posedge clk);
            #1;
            re = 0;
            #1; // Allow combinational outputs to settle
            check_state("fifo_empty_with_read_attempt");
            if (empty !== 1) begin
                $fatal(1, "FAIL [REQ_EMPTY_FLAG]: fifo_empty_with_read_attempt - empty flag not maintained");
            end
        end
    endtask
    
    // Test 19: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_read
    task test_gray_bit_cleared_on_read();
        begin
            apply_reset();
            // Fill FIFO to full (sets gray bit)
            for (int i = 0; i < 4; i++) do_write(i+1);
            if (expected_gb !== 1) begin
                $fatal(1, "FAIL [REQ_GRAY_BIT_MANAGEMENT]: gray_bit_cleared_on_read - gray bit not set before read");
            end
            
            // Read one element (should clear gray bit)
            do_read();
            if (expected_gb !== 0) begin
                $fatal(1, "FAIL [REQ_GRAY_BIT_MANAGEMENT]: gray_bit_cleared_on_read - gray bit not cleared after read");
            end
        end
    endtask
    
    // Test 20: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_reset
    task test_gray_bit_cleared_on_reset();
        begin
            apply_reset();
            // Fill FIFO to full (sets gray bit)
            for (int i = 0; i < 4; i++) do_write(i+1);
            
            // Reset
            rst = 0;
            #1;
            @(posedge clk);
            #1;
            rst = 1;
            @(posedge clk);
            #1;
            init_expected();
            if (expected_gb !== 0) begin
                $fatal(1, "FAIL [REQ_GRAY_BIT_MANAGEMENT]: gray_bit_cleared_on_reset - gray bit not cleared");
            end
        end
    endtask
    
    // Test 21: [REQ_GRAY_BIT_MANAGEMENT] gray_bit_cleared_on_clear
    task test_gray_bit_cleared_on_clear();
        begin
            apply_reset();
            // Fill FIFO to full (sets gray bit)
            for (int i = 0; i < 4; i++) do_write(i+1);
            
            // Clear
            apply_clear();
            if (expected_gb !== 0) begin
                $fatal(1, "FAIL [REQ_GRAY_BIT_MANAGEMENT]: gray_bit_cleared_on_clear - gray bit not cleared");
            end
        end
    endtask
    
    // Test 22: Wrap-around test
    task test_wrap_around();
        begin
            apply_reset();
            // Write 4 elements (fill FIFO)
            for (int i = 0; i < 4; i++) do_write(i+1);
            
            // Read 2 elements
            do_read();
            do_read();
            
            // Write 2 more elements (wrap around)
            do_write(8'hA1);
            do_write(8'hB2);
            
            // Read all elements to verify order
            do_read(); // Should be 3
            if (expected_dout !== 8'h03) begin
                $fatal(1, "FAIL [REQ_WRITE_OPERATION]: wrap_around - first read mismatch");
            end
            do_read(); // Should be 4
            if (expected_dout !== 8'h04) begin
                $fatal(1, "FAIL [REQ_WRITE_OPERATION]: wrap_around - second read mismatch");
            end
            do_read(); // Should be A1
            if (expected_dout !== 8'hA1) begin
                $fatal(1, "FAIL [REQ_WRITE_OPERATION]: wrap_around - third read mismatch");
            end
            do_read(); // Should be B2
            if (expected_dout !== 8'hB2) begin
                $fatal(1, "FAIL [REQ_WRITE_OPERATION]: wrap_around - fourth read mismatch");
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        rst = 1;
        clr = 0;
        we = 0;
        re = 0;
        din = 0;
        init_expected();
        
        // Wait for initial clock edge
        @(posedge clk);
        #1;
        
        // Run all tests
        test_reset_asserted();
        test_reset_asserted_with_we();
        test_reset_asserted_with_re();
        test_clear_asserted();
        test_clear_asserted_with_we();
        test_clear_asserted_with_re();
        test_write_when_not_full();
        test_write_to_first_slot();
        test_write_to_last_slot();
        test_write_when_empty();
        test_read_when_not_empty();
        test_read_from_first_slot();
        test_read_from_last_slot();
        test_read_when_full();
        test_fifo_is_full();
        test_fifo_full_with_write_attempt();
        test_fifo_is_empty();
        test_fifo_empty_with_read_attempt();
        test_gray_bit_cleared_on_read();
        test_gray_bit_cleared_on_reset();
        test_gray_bit_cleared_on_clear();
        test_wrap_around();
        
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
