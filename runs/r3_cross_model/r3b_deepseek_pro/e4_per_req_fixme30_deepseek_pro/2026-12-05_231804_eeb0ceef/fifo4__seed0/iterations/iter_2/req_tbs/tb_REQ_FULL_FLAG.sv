module tb_REQ_FULL_FLAG;
    // DUT parameters
    localparam DW = 8;

    // DUT signals
    logic clk;
    logic rst;
    logic clr;
    logic [DW:1] din;
    logic we;
    logic [DW:1] dout;
    logic re;
    logic full;
    logic empty;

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
    always #5 clk = ~clk;

    // Expected state tracking
    logic [DW:1] expected_mem [0:3];
    logic [1:0]  expected_wp;
    logic [1:0]  expected_rp;
    logic        expected_gb;
    logic        expected_full;
    logic        expected_empty;

    // Test data
    logic [DW:1] test_data [0:15];
    integer i;

    // Initialize test data
    initial begin
        for (i = 0; i < 16; i++) begin
            test_data[i] = i + 8'h10;
        end
    end

    // Task to reset the DUT and expected state
    task automatic reset_fifo();
        // Assert active-low reset for multiple cycles to ensure proper initialization
        rst = 1'b0;
        clr = 1'b0;
        we  = 1'b0;
        re  = 1'b0;
        din = '0;
        repeat (3) @(posedge clk);
        // Release reset
        rst = 1'b1;
        @(posedge clk);
        // Allow outputs to settle after reset release
        @(negedge clk);
        // Initialize expected state
        expected_wp   = 2'b00;
        expected_rp   = 2'b00;
        expected_gb   = 1'b0;
        expected_full = 1'b0;
        expected_empty = 1'b1;
        for (i = 0; i < 4; i++) begin
            expected_mem[i] = '0;
        end
    endtask

    // Task to clear the DUT and expected state
    task automatic clear_fifo();
        clr = 1'b1;
        @(posedge clk);
        clr = 1'b0;
        @(posedge clk);
        // Allow outputs to settle
        @(negedge clk);
        // Initialize expected state
        expected_wp   = 2'b00;
        expected_rp   = 2'b00;
        expected_gb   = 1'b0;
        expected_full = 1'b0;
        expected_empty = 1'b1;
        for (i = 0; i < 4; i++) begin
            expected_mem[i] = '0;
        end
    endtask

    // Task to perform a write operation and update expected state
    task automatic write_fifo(input logic [DW:1] data);
        // Check that FIFO is not full before writing
        if (expected_full) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] Attempted to write to a full FIFO in testbench");
        end
        // Drive write on negedge to avoid races, sample on next posedge
        @(negedge clk);
        din = data;
        we  = 1'b1;
        re  = 1'b0;
        @(posedge clk);
        we  = 1'b0;
        // Update expected state
        expected_mem[expected_wp] = data;
        expected_wp = expected_wp + 2'b01;
        // Check if this write makes the FIFO full
        if (expected_wp == expected_rp) begin
            expected_gb   = 1'b1;
            expected_full = 1'b1;
        end
        expected_empty = 1'b0;
    endtask

    // Task to perform a read operation and update expected state
    task automatic read_fifo();
        // Check that FIFO is not empty before reading
        if (expected_empty) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] Attempted to read from an empty FIFO in testbench");
        end
        // Drive read on negedge to avoid races, sample on next posedge
        @(negedge clk);
        re = 1'b1;
        we = 1'b0;
        @(posedge clk);
        re = 1'b0;
        // Update expected state
        expected_rp = expected_rp + 2'b01;
        // Check if this read makes the FIFO empty
        if (expected_wp == expected_rp) begin
            expected_gb    = 1'b0;
            expected_empty = 1'b1;
        end
        expected_full = 1'b0;
    endtask

    // Task to check full flag
    task automatic check_full_flag();
        // Add small delay to avoid delta-cycle races with DUT combinational outputs
        #1;
        if (full !== expected_full) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] Full flag mismatch. DUT full=%b, Expected full=%b", full, expected_full);
        end
    endtask

    // Task to check empty flag
    task automatic check_empty_flag();
        // Add small delay to avoid delta-cycle races with DUT combinational outputs
        #1;
        if (empty !== expected_empty) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] Empty flag mismatch. DUT empty=%b, Expected empty=%b", empty, expected_empty);
        end
    endtask

    // Task to check that write is ignored when full
    task automatic check_write_ignored_when_full(input logic [DW:1] data);
        logic [DW:1] prev_dout;
        logic        prev_full;
        logic        prev_empty;
        // Capture state before attempted write
        @(negedge clk);
        #1;
        prev_dout  = dout;
        prev_full  = full;
        prev_empty = empty;
        // Attempt write
        din = data;
        we  = 1'b1;
        re  = 1'b0;
        @(posedge clk);
        we  = 1'b0;
        @(negedge clk);
        #1;
        // Check that full remains asserted
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] Full flag deasserted after write attempt to full FIFO");
        end
        // Check that empty remains deasserted
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] Empty flag asserted after write attempt to full FIFO");
        end
        // Check that dout is unchanged (read pointer should not have moved)
        if (dout !== prev_dout) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] dout changed after write attempt to full FIFO");
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        rst = 1'b1; // Start with reset inactive to avoid x-propagation at time 0
        clr = 1'b0;
        we  = 1'b0;
        re  = 1'b0;
        din = '0;

        // Apply reset
        reset_fifo();
        check_full_flag();
        check_empty_flag();

        // Test 1: Fill FIFO and verify full flag assertion
        $display("Test 1: Fill FIFO and verify full flag assertion");
        for (i = 0; i < 4; i++) begin
            write_fifo(test_data[i]);
            check_full_flag();
            check_empty_flag();
        end
        // After 4 writes, FIFO should be full
        if (expected_full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] Expected full flag to be set after 4 writes");
        end
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] DUT full flag not set after 4 writes");
        end

        // Test 2: Attempt write to full FIFO (fifo_full_with_write_attempt)
        $display("Test 2: Attempt write to full FIFO");
        check_write_ignored_when_full(test_data[4]);

        // Test 3: Read one element, verify full deasserts
        $display("Test 3: Read one element, verify full deasserts");
        read_fifo();
        check_full_flag();
        check_empty_flag();
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] Full flag not deasserted after read from full FIFO");
        end

        // Test 4: Write one element, verify full asserts again
        $display("Test 4: Write one element, verify full asserts again");
        write_fifo(test_data[5]);
        check_full_flag();
        check_empty_flag();
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] Full flag not asserted after write to fill FIFO again");
        end

        // Test 5: Clear FIFO and verify full deasserts
        $display("Test 5: Clear FIFO and verify full deasserts");
        clear_fifo();
        check_full_flag();
        check_empty_flag();
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] Full flag not deasserted after clear");
        end
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] Empty flag not asserted after clear");
        end

        // Test 6: Reset and refill to verify full flag after reset
        $display("Test 6: Reset and refill to verify full flag after reset");
        reset_fifo();
        check_full_flag();
        check_empty_flag();
        for (i = 0; i < 4; i++) begin
            write_fifo(test_data[i+6]);
            check_full_flag();
            check_empty_flag();
        end
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] Full flag not asserted after refill post-reset");
        end

        // Test 7: Read all elements, verify full stays deasserted
        $display("Test 7: Read all elements, verify full stays deasserted");
        for (i = 0; i < 4; i++) begin
            read_fifo();
            check_full_flag();
            check_empty_flag();
            if (full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_FULL_FLAG] Full flag asserted during readout");
            end
        end
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] Empty flag not asserted after reading all elements");
        end

        // Test 8: Write-read-write sequence to verify full flag transitions
        $display("Test 8: Write-read-write sequence to verify full flag transitions");
        clear_fifo();
        // Write 2
        write_fifo(test_data[10]);
        write_fifo(test_data[11]);
        check_full_flag();
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] Full flag asserted prematurely after 2 writes");
        end
        // Read 1
        read_fifo();
        check_full_flag();
        // Write 2 more (should become full)
        write_fifo(test_data[12]);
        write_fifo(test_data[13]);
        check_full_flag();
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] Full flag not asserted after write sequence");
        end

        // Test 9: Multiple write attempts to full FIFO
        $display("Test 9: Multiple write attempts to full FIFO");
        for (i = 0; i < 3; i++) begin
            check_write_ignored_when_full(test_data[14+i]);
        end

        // Test 10: Verify full flag after clear during full state
        $display("Test 10: Verify full flag after clear during full state");
        clear_fifo();
        check_full_flag();
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAG] Full flag not deasserted after clear from full state");
        end

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
